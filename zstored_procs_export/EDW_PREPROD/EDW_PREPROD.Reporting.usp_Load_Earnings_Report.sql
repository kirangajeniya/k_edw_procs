-- Database: EDW_PREPROD
-- Schema: Reporting
-- Procedure: usp_Load_Earnings_Report


-- @loadType = 1 is default and loads once per month. @loadType = 2 re-load latest month  
CREATE PROCEDURE [Reporting].[usp_Load_Earnings_Report] @loadType INT
AS
--EXEC [Reporting].[usp_Load_Earnings_Report] @loadType = 2

/***************************************************************************************************************************************************
	**		Name:	[Reporting].[usp_Load_Earnings_Report]
	**		Desc:	This proc loads data into EDW_PREPROD.[Reporting].[Earnings_Report] so that it can be used in Power BI (FP&A Monthly UW Analytics).
	**				The proc is called by Agent job after month end and loads all data since '2020-01-01' to the end of the current calendar month.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2020-12-02	Colin Daley			Initial version
	**		2021-01-19  Colin Daley			EDW-6683 Updated processing logic so that previous years remain static. Only current year is processed, 
	**										unless proc is executed in Jan where current and previous years are processed.
	**		2021-02-11  Colin Daley			EDW-6755: Add scheduling control so it is only executed once per month - after ceded earnings complete 
	**		2021-04-28	Colin Daley			SD-149562: Add ceded policy number, Occurrence_Attachment, Occurrence_Part_Of, Occurrence_Limit
	**		2021-05-26	Colin Daley			SD-153510 removing limits as not useful for Durnferd
	**		2021-06-17	Colin Daley			ECU-34 Adding to ETL Controller
	**		2021-10-06  Stuart Steedman		SD-156516 Patch to back-populate 2020 periods
	****************************************************************************************************************************************************/

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SET NOCOUNT ON;

-- SET ANSI_WARNINGS OFF 
DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @AccPeriod VARCHAR(7),
            @PeriodID INT,
            @MaxPeriodID INT,
            @maxAccountingPeriodCeded DATE,
            @maxAccountingPeriodLoaded DATE

    IF @loadType = 1
    BEGIN
        -- Get the latest accounting period for ceded earnings
        SET @maxAccountingPeriodCeded =
        (
            SELECT CAST(MAX([accounting_period]) + '/01' AS DATE)
            FROM [AW_EDW].[legacy].[reins_summary_totals_acctg]
        )
        -- Get the latest accouting period from destination table
        SET @maxAccountingPeriodLoaded =
        (
            SELECT CAST(MAX([AccountingPeriod]) + '/01' AS DATE)
            FROM [EDW_PREPROD].[Reporting].[Earnings_Report]
        )

        --SELECT @maxAccountingPeriodCeded, @maxAccountingPeriodLoaded

        -- Check if there is ceded data for a new period which has not been loaded
        IF @maxAccountingPeriodCeded > @maxAccountingPeriodLoaded
        BEGIN
            IF OBJECT_ID('tempdb..#Periods') IS NOT NULL
                DROP TABLE #Periods;
            -- We only want data refresh from start of current year to latest accounting period from ceded earnings. 
            -- However, if it is run in January we need to do previous year as well
            SELECT PERIOD,
                   IDENTITY(INT, 1, 1) AS PERIOD_ID
            INTO #Periods
            FROM
            (
                SELECT DISTINCT
                       PERIOD COLLATE DATABASE_DEFAULT PERIOD
                FROM EDW_PREPROD.dbo.lookup_time_period
                WHERE K2PERIOD_OF_TIME
                BETWEEN CASE
                            WHEN MONTH(GETDATE()) = 1 THEN
                                DATEADD(yy, DATEDIFF(yy, 0, GETDATE()) - 1, 0) -- between start of last year and latest ceded accounting period
                            ELSE
                                DATEADD(yy, DATEDIFF(yy, 0, GETDATE()), 0)     -- between start of this year and latest ceded accounting period
                        END AND @maxAccountingPeriodCeded
                -- SD-156516 Patch to back-populate 2020 periods
                UNION
                SELECT DISTINCT
                       AccountingPeriod COLLATE DATABASE_DEFAULT PERIOD
                FROM EDW_PREPROD.Reporting.Earnings_Report
                WHERE Ceded_Policy_Number IS NULL
            ) AS src
            ORDER BY PERIOD

            -- use period temp table for delete. previous years will be left static
            DELETE FROM [Reporting].[Earnings_Report]
            WHERE AccountingPeriod IN
                  (
                      SELECT PERIOD COLLATE DATABASE_DEFAULT FROM #Periods
                  );

            SET @AccPeriod =
            (
                SELECT MIN(PERIOD)FROM #Periods
            )
            SET @PeriodID = 0
            SET @MaxPeriodID =
            (
                SELECT MAX(PERIOD_ID)FROM #Periods
            )

            -- Incremental load - month by month
            WHILE @PeriodID <= @MaxPeriodID
            BEGIN
                SET @PeriodID = @PeriodID + 1

                DECLARE @insertDate DATE = CAST(GETDATE() AS DATE)

                INSERT INTO [Reporting].[Earnings_Report]
                (
                    AdjAccountPeriod,
                    AccountingPeriod,
                    Segment,
                    Policy_Number,
                    Inception_Date,
                    Expiry_Date,
                    Policy_Status,
                    Product_Group_Name,
                    Product_Department_Name,
                    Broker_Group,
                    Broker_Legal_Name,
                    Assured_Legal_Name,
                    Underwriter_Name,
                    Inception_Date_Year,
                    Original_Currency_Code,
                    Policy_Source,
                    L01___Entity,
                    L02,
                    L03,
                    L06,
                    New_Renewal_Flag,
                    Premium__USD_,
                    Ceded_Premium__USD_,
                    Earned_Premium__USD_,
                    Earned_Ceded_Premium__USD_,
                    Earned_Acquisition_Cost__USD_,
                    Acquisition_Cost__USD_,
                    Ceded_Acquisition_Cost__USD_,
                    DAC,
                    UEPR__USD_,
                    Ceded_UEPR,
                    Ceded_DAC,
                    Earned_Ceded_Acquisition_Cost__USD_,
                    Premium__Original_,
                    Ceded_Premium__Original_,
                    Earned_Premium__Original_,
                    Earned_Ceded_Premium__Original_,
                    Earned_Acquisition_Cost__Original_,
                    Acquisition_Cost__Original_,
                    Ceded_Acquisition_Cost__Original_,
                    DAC__Original_,
                    UEPR__Original_,
                    Ceded_UEPR__Original_,
                    Ceded_DAC__Original_,
                    Earned_Ceded_Acquisition_Cost__Original_,
                    Insert_Date,
                    Ceded_Policy_Number
                )
                SELECT Earn.AdjAccountPeriod,
                       Earn.AccountingPeriod,
                       CASE
                           WHEN Earn.TransactionInsurerCode = 'AWTC' THEN
                               'Global Markets Insurance'
                           ELSE
                               Segment_Policy.Segment
                       END AS Segment,
                       Earn.[Policy Number] AS Policy_Number,
                       pol.INCEPT__1 AS Inception_Date,
                       pol.EXP__1 AS Expiry_Date,
                       Pol.[PLCY_STAT_NAME] AS Policy_Status,
                       Earn.[Product Group Name] AS Product_Group_Name,
                       Earn.[Product Department Name] AS Product_Department_Name,
                       --            Earn.BranchGroup AS BranchGroup,
                       pol.BRKRGRP_NAME AS Broker_Group,
                       Earn.[Broker Name] AS Broker_Legal_Name,
                       Earn.[Assured Name] AS Assured_Legal_Name,
                       Earn.[Underwriter Name] AS Underwriter_Name,
                       pol.UW__1 AS Inception_Date_Year,
                       Earn.OriginalCurrencyCode AS Original_Currency_Code,
                       Earn.PolicySource AS Policy_Source,
                       Earn.L01 AS L01___Entity,
                       Earn.L02 AS L02,
                       Earn.L03 AS L03,
                       Earn.L06 AS L06,
                       pol.NEW_RENEW_NAME AS New_Renewal_Flag,
                       SUM(Earn.[Premium (USD)]) AS Premium__USD_,
                       SUM(Earn.[Ceded Premium (USD)]) AS Ceded_Premium__USD_,
                       SUM(Earn.[Earned Premium (USD)]) AS Earned_Premium__USD_,
                       SUM(Earn.[Earned Ceded Premium (USD)]) AS Earned_Ceded_Premium__USD_,
                       SUM(Earn.[Earned Acquisition Cost (USD)]) AS Earned_Acquisition_Cost__USD_,
                       SUM(Earn.[Acquisition Cost (USD)]) AS Acquisition_Cost__USD_,
                       SUM(Earn.[Ceded Acquisition Cost (USD)]) AS Ceded_Acquisition_Cost__USD_,
                       SUM(Earn.[Acquisition Cost (USD)] - Earn.[Earned Acquisition Cost (USD)]) AS DAC,
                       SUM(Earn.[Premium (USD)] - Earn.[Earned Premium (USD)]) AS UEPR__USD_,
                       SUM(Earn.[Ceded Premium (USD)] - Earn.[Earned Ceded Premium (USD)]) AS Ceded_UEPR,
                       SUM(Earn.[Ceded Acquisition Cost (USD)] - Earn.[Earned Ceded Acquisition Cost (USD)]) AS Ceded_DAC,
                       SUM(Earn.[Earned Ceded Acquisition Cost (USD)]) AS Earned_Ceded_Acquisition_Cost__USD_,
                       SUM(Earn.[Premium (Original)]) AS Premium__Original_,
                       SUM(Earn.[Ceded Premium (Original)]) AS Ceded_Premium__Original_,
                       SUM(Earn.[Earned Premium (Original)]) AS Earned_Premium__Original_,
                       SUM(Earn.[Earned Ceded Premium (Original)]) AS Earned_Ceded_Premium__Original_,
                       SUM(Earn.[Earned Acquisition Cost (Original)]) AS Earned_Acquisition_Cost__Original_,
                       SUM(Earn.[Acquisition Cost (Original)]) AS Acquisition_Cost__Original_,
                       SUM(Earn.[Ceded Acquisition Cost (Original)]) AS Ceded_Acquisition_Cost__Original_,
                       SUM(Earn.[Acquisition Cost (Original)] - Earn.[Earned Acquisition Cost (Original)]) AS DAC__Original_,
                       SUM(Earn.[Premium (Original)] - Earn.[Earned Premium (Original)]) AS UEPR__Original_,
                       SUM(Earn.[Ceded Premium (Original)] - Earn.[Earned Ceded Premium (Original)]) AS Ceded_UEPR__Original_,
                       SUM(Earn.[Ceded Acquisition Cost (Original)] - Earn.[Earned Ceded Acquisition Cost (Original)]) AS Ceded_DAC__Original_,
                       SUM(Earn.[Earned Ceded Acquisition Cost (Original)]) AS Earned_Ceded_Acquisition_Cost__Original_,
                       @insertDate,
                       Earn.CededPolicyNumber AS Ceded_Policy_Number
                FROM Earnings.dbo.tbl_ep_gp Earn

                    -- Process one month at a time
                    INNER JOIN #Periods
                        ON #Periods.Period_ID = @PeriodID
                    LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT Pol
                        ON Earn.[Policy Number] = Pol.PLCY_NBR COLLATE DATABASE_DEFAULT
                           AND Earn.PolicySectionDetailCode = pol.MSTR_PLCY_CD_2 COLLATE DATABASE_DEFAULT
                           AND pol.MSTR_PLCY_CD_3 IN ( '1', 'Not Classified at this level' )
                    LEFT OUTER JOIN [Dashboard].map.EdwSegment Segment_Policy
                        ON Earn.Branch = Segment_Policy.EdwBranch COLLATE DATABASE_DEFAULT
                WHERE Earn.AccountingPeriod = #Periods.PERIOD COLLATE DATABASE_DEFAULT
                      AND Earn.TransactionREVCD <> 'FSL'
                GROUP BY CASE
                             WHEN Earn.TransactionInsurerCode = 'AWTC' THEN
                                 'Global Markets Insurance'
                             ELSE
                                 Segment_Policy.Segment
                         END,
                         Earn.AdjAccountPeriod,
                         Earn.AccountingPeriod,
                         Earn.[Policy Number],
                         pol.INCEPT__1,
                         pol.EXP__1,
                         pol.[PLCY_STAT_NAME],
                         Earn.[Product Group Name],
                         Earn.[Product Department Name],
                         Earn.BranchGroup,
                         pol.BRKRGRP_NAME,
                         Earn.[Broker Name],
                         Earn.[Assured Name],
                         Earn.[Underwriter Name],
                         pol.UW__1,
                         Earn.OriginalCurrencyCode,
                         Earn.PolicySource,
                         Earn.L01,
                         Earn.L02,
                         Earn.L03,
                         Earn.L06,
                         pol.NEW_RENEW_NAME,
                         Earn.CededPolicyNumber
            END
        END
    END

    IF @loadType = 2
    BEGIN
        IF OBJECT_ID('tempdb..#PeriodsLoadType2') IS NOT NULL
            DROP TABLE #PeriodsLoadType2;

        -- Get the latest accounting period for ceded earnings
        SET @maxAccountingPeriodCeded =
        (
            SELECT CAST(MAX([accounting_period]) + '/01' AS DATE)
            FROM [AW_EDW].[legacy].[reins_summary_totals_acctg]
        )

        -- We only want data refresh from start of current year to latest accounting period from ceded earnings. 
        -- However, if it is run in January we need to do previous year as well
        SELECT PERIOD,
               IDENTITY(INT, 1, 1) AS PERIOD_ID
        INTO #PeriodsLoadType2
        FROM
        (
            SELECT DISTINCT
                   PERIOD COLLATE DATABASE_DEFAULT PERIOD
            FROM EDW_PREPROD.dbo.lookup_time_period
            WHERE K2PERIOD_OF_TIME
            BETWEEN CASE
                        WHEN MONTH(GETDATE()) = 1 THEN
                            DATEADD(yy, DATEDIFF(yy, 0, GETDATE()) - 1, 0) -- between start of last year and latest ceded accounting period
                        ELSE
                            DATEADD(yy, DATEDIFF(yy, 0, GETDATE()), 0)     -- between start of this year and latest ceded accounting period
                    END AND @maxAccountingPeriodCeded
            -- SD-156516 Patch to back-populate 2020 periods
            UNION
            SELECT DISTINCT
                   Accountingperiod COLLATE DATABASE_DEFAULT PERIOD
            FROM EDW_PREPROD.Reporting.Earnings_Report
            WHERE Ceded_Policy_Number IS NULL
        ) AS src
        ORDER BY PERIOD

        -- use period temp table for delete. previous years will be left static
        DELETE FROM [Reporting].[Earnings_Report]
        WHERE AccountingPeriod IN
              (
                  SELECT PERIOD COLLATE DATABASE_DEFAULT FROM #PeriodsLoadType2
              );

        SET @AccPeriod =
        (
            SELECT MIN(PERIOD)FROM #PeriodsLoadType2
        )
        SET @PeriodID = 0
        SET @MaxPeriodID =
        (
            SELECT MAX(PERIOD_ID)FROM #PeriodsLoadType2
        )

        -- Incremental load - month by month
        WHILE @PeriodID <= @MaxPeriodID
        BEGIN
            SET @PeriodID = @PeriodID + 1

            SET @insertDate = CAST(GETDATE() AS DATE)

            INSERT INTO [Reporting].[Earnings_Report]
            (
                AdjAccountPeriod,
                AccountingPeriod,
                Segment,
                Policy_Number,
                Inception_Date,
                Expiry_Date,
                Policy_Status,
                Product_Group_Name,
                Product_Department_Name,
                Broker_Group,
                Broker_Legal_Name,
                Assured_Legal_Name,
                Underwriter_Name,
                Inception_Date_Year,
                Original_Currency_Code,
                Policy_Source,
                L01___Entity,
                L02,
                L03,
                L06,
                New_Renewal_Flag,
                Premium__USD_,
                Ceded_Premium__USD_,
                Earned_Premium__USD_,
                Earned_Ceded_Premium__USD_,
                Earned_Acquisition_Cost__USD_,
                Acquisition_Cost__USD_,
                Ceded_Acquisition_Cost__USD_,
                DAC,
                UEPR__USD_,
                Ceded_UEPR,
                Ceded_DAC,
                Earned_Ceded_Acquisition_Cost__USD_,
                Premium__Original_,
                Ceded_Premium__Original_,
                Earned_Premium__Original_,
                Earned_Ceded_Premium__Original_,
                Earned_Acquisition_Cost__Original_,
                Acquisition_Cost__Original_,
                Ceded_Acquisition_Cost__Original_,
                DAC__Original_,
                UEPR__Original_,
                Ceded_UEPR__Original_,
                Ceded_DAC__Original_,
                Earned_Ceded_Acquisition_Cost__Original_,
                Insert_Date,
                Ceded_Policy_Number
            )
            SELECT Earn.AdjAccountPeriod,
                   Earn.AccountingPeriod,
                   CASE
                       WHEN Earn.TransactionInsurerCode = 'AWTC' THEN
                           'Global Markets Insurance'
                       ELSE
                           Segment_Policy.Segment
                   END AS Segment,
                   Earn.[Policy Number] AS Policy_Number,
                   pol.INCEPT__1 AS Inception_Date,
                   pol.EXP__1 AS Expiry_Date,
                   Pol.[PLCY_STAT_NAME] AS Policy_Status,
                   Earn.[Product Group Name] AS Product_Group_Name,
                   Earn.[Product Department Name] AS Product_Department_Name,
                   --            Earn.BranchGroup AS BranchGroup,
                   pol.BRKRGRP_NAME AS Broker_Group,
                   Earn.[Broker Name] AS Broker_Legal_Name,
                   Earn.[Assured Name] AS Assured_Legal_Name,
                   Earn.[Underwriter Name] AS Underwriter_Name,
                   pol.UW__1 AS Inception_Date_Year,
                   Earn.OriginalCurrencyCode AS Original_Currency_Code,
                   Earn.PolicySource AS Policy_Source,
                   Earn.L01 AS L01___Entity,
                   Earn.L02 AS L02,
                   Earn.L03 AS L03,
                   Earn.L06 AS L06,
                   pol.NEW_RENEW_NAME AS New_Renewal_Flag,
                   SUM(Earn.[Premium (USD)]) AS Premium__USD_,
                   SUM(Earn.[Ceded Premium (USD)]) AS Ceded_Premium__USD_,
                   SUM(Earn.[Earned Premium (USD)]) AS Earned_Premium__USD_,
                   SUM(Earn.[Earned Ceded Premium (USD)]) AS Earned_Ceded_Premium__USD_,
                   SUM(Earn.[Earned Acquisition Cost (USD)]) AS Earned_Acquisition_Cost__USD_,
                   SUM(Earn.[Acquisition Cost (USD)]) AS Acquisition_Cost__USD_,
                   SUM(Earn.[Ceded Acquisition Cost (USD)]) AS Ceded_Acquisition_Cost__USD_,
                   SUM(Earn.[Acquisition Cost (USD)] - Earn.[Earned Acquisition Cost (USD)]) AS DAC,
                   SUM(Earn.[Premium (USD)] - Earn.[Earned Premium (USD)]) AS UEPR__USD_,
                   SUM(Earn.[Ceded Premium (USD)] - Earn.[Earned Ceded Premium (USD)]) AS Ceded_UEPR,
                   SUM(Earn.[Ceded Acquisition Cost (USD)] - Earn.[Earned Ceded Acquisition Cost (USD)]) AS Ceded_DAC,
                   SUM(Earn.[Earned Ceded Acquisition Cost (USD)]) AS Earned_Ceded_Acquisition_Cost__USD_,
                   SUM(Earn.[Premium (Original)]) AS Premium__Original_,
                   SUM(Earn.[Ceded Premium (Original)]) AS Ceded_Premium__Original_,
                   SUM(Earn.[Earned Premium (Original)]) AS Earned_Premium__Original_,
                   SUM(Earn.[Earned Ceded Premium (Original)]) AS Earned_Ceded_Premium__Original_,
                   SUM(Earn.[Earned Acquisition Cost (Original)]) AS Earned_Acquisition_Cost__Original_,
                   SUM(Earn.[Acquisition Cost (Original)]) AS Acquisition_Cost__Original_,
                   SUM(Earn.[Ceded Acquisition Cost (Original)]) AS Ceded_Acquisition_Cost__Original_,
                   SUM(Earn.[Acquisition Cost (Original)] - Earn.[Earned Acquisition Cost (Original)]) AS DAC__Original_,
                   SUM(Earn.[Premium (Original)] - Earn.[Earned Premium (Original)]) AS UEPR__Original_,
                   SUM(Earn.[Ceded Premium (Original)] - Earn.[Earned Ceded Premium (Original)]) AS Ceded_UEPR__Original_,
                   SUM(Earn.[Ceded Acquisition Cost (Original)] - Earn.[Earned Ceded Acquisition Cost (Original)]) AS Ceded_DAC__Original_,
                   SUM(Earn.[Earned Ceded Acquisition Cost (Original)]) AS Earned_Ceded_Acquisition_Cost__Original_,
                   @insertDate,
                   Earn.CededPolicyNumber AS Ceded_Policy_Number
            FROM Earnings.dbo.tbl_ep_gp Earn

                -- Process one month at a time
                INNER JOIN #PeriodsLoadType2
                    ON #PeriodsLoadType2.Period_ID = @PeriodID
                LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT Pol
                    ON Earn.[Policy Number] = Pol.PLCY_NBR COLLATE DATABASE_DEFAULT
                       AND Earn.PolicySectionDetailCode = pol.MSTR_PLCY_CD_2 COLLATE DATABASE_DEFAULT
                       AND pol.MSTR_PLCY_CD_3 IN ( '1', 'Not Classified at this level' )
                LEFT OUTER JOIN [Dashboard].map.EdwSegment Segment_Policy
                    ON Earn.Branch = Segment_Policy.EdwBranch COLLATE DATABASE_DEFAULT
            WHERE Earn.AccountingPeriod = #PeriodsLoadType2.PERIOD COLLATE DATABASE_DEFAULT
                  AND Earn.TransactionREVCD <> 'FSL'
            GROUP BY CASE
                         WHEN Earn.TransactionInsurerCode = 'AWTC' THEN
                             'Global Markets Insurance'
                         ELSE
                             Segment_Policy.Segment
                     END,
                     Earn.AdjAccountPeriod,
                     Earn.AccountingPeriod,
                     Earn.[Policy Number],
                     pol.INCEPT__1,
                     pol.EXP__1,
                     pol.[PLCY_STAT_NAME],
                     Earn.[Product Group Name],
                     Earn.[Product Department Name],
                     Earn.BranchGroup,
                     pol.BRKRGRP_NAME,
                     Earn.[Broker Name],
                     Earn.[Assured Name],
                     Earn.[Underwriter Name],
                     pol.UW__1,
                     Earn.OriginalCurrencyCode,
                     Earn.PolicySource,
                     Earn.L01,
                     Earn.L02,
                     Earn.L03,
                     Earn.L06,
                     pol.NEW_RENEW_NAME,
                     Earn.CededPolicyNumber
        END
    END

    /*Gather info for etl_controller*/
    SET @vn_rows_processed = ROWCOUNT_BIG();
    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/
    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SET @vs_user_message
        = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/
    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */
    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/
    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);
END CATCH;
