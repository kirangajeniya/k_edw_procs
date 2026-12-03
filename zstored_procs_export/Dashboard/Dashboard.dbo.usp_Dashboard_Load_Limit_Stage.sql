-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_Limit_Stage


CREATE PROCEDURE dbo.usp_Dashboard_Load_Limit_Stage (@Verbose CHAR = NULL)
AS

       /*********************************************************************************************
        **     Name:    usp_Dashboard_Load_Limit_Stage
        **     Desc:    Loads all data needed for the Limits dashboard
        **     Tables:
        ** 		dbo.StageLimit - The stage table occurrence limit data
        **
        **
        **     Date:         Author:              Description:
        **     ----------    ------------         -------------------------------------
        **     08/29/2010    Brent Dej            Initial Version
        **     10/21/2010    Brent Dej            Add attachment measure
        **     11/09/2010    Brent Dej            Implement configurable starting cutoff
        **     10/07/2011    Brent Dej            Incl inforce policies that expire last day of month
        **                                        Incl pre-cutoff GWP in premium ITD calc
        **     03/15/2012    Brent Dej            Incoporate stored proc template
        **     12/29/2015    Brent Dej            Move PL split from master Dashboard load
        **     12/05/2016    Brent Dej            Include current month in reporting dataset
        **     03/09/2017    Brent Dej            Add broker city & broker state dimensions
        **     05/29/2017    Brent Dej            Add broker county dimension
        **     06/30/2017    Brent Dej            Changes for Premium System data
        **     03/01/2018    Brent Dej            Add Primary/Excess flag
        **     01/30/2019    Brent Dej            Add Broker Code
        **     04/02/2019    Brent Dej            Filter out WebSure quotes flagged as Policy, and duplicate policies
        **     08/12/2019    Brent Dej            Exclude policies without associated GWP
        **     02/16/2021    Brent Dej            Use LOB from source, rather than EDW map; Optimization
        **     03/15/2021    Brent Dej            Use aggregated ITD version of stage.earnings
        **     06/02/2021    Brent Dej            Get limit & attachment from new stage.map_limits table
	**     08/24/2021    Brent Dej            Decouple from etl.dbo.DAY
        *********************************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF

    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY

        BEGIN TRANSACTION

   /*
    *
    * Step 0 - Determine build starting point for the Dashboard
    *
    */
        DECLARE @StartYear DATE
        SELECT  @StartYear = CAST(CAST (ParameterValue as varchar(4)) + '-01-01' as DATE)
        FROM    admin.BuildParameters
        WHERE   ParameterName = 'BuildStart'

   /*
    *
    * Step 1 - Clear out the staging table
    *
    */

        IF @Verbose IS NOT NULL
            BEGIN
                PRINT 'Beginning Limits load:'
                PRINT ' - Truncating table dbo.StageLimit'
            END

        TRUNCATE TABLE dbo.StageLimit


   /*
    *
    * Step 2 - Create temp tables for summary limit information
    *
    */

        IF @Verbose IS NOT NULL
            BEGIN
                PRINT 'Creating table #tmpLimitSummary'
            END

        CREATE TABLE #tmpLimitSummary
            (
              LimitSummaryID INT IDENTITY(1, 1)
                                 NOT NULL ,
              Segment VARCHAR(25) NULL ,
              Region VARCHAR(25) NULL ,
              Office VARCHAR(25) NULL ,
              BusinessType VARCHAR(50) NULL ,
              LineOfBusiness VARCHAR(50) NULL ,
              PolicyNumber VARCHAR(50) NULL ,
              Limit_Base DECIMAL(20, 0) NULL ,
              Limit_USD DECIMAL(20, 0) NULL ,
              Attach_Base DECIMAL(20, 0) NULL ,
              Attach_USD DECIMAL(20, 0) NULL ,
              PremiumITD DECIMAL(15, 2) NULL ,
              PolicyRecordType VARCHAR(50) NULL ,
              PolicyStatus VARCHAR(50) NULL ,
              Reason VARCHAR(50) NULL ,
              SubLineOfBusiness VARCHAR(50) NULL ,
              BrokerRegion VARCHAR(50) NULL ,
              BrokerGroup VARCHAR(75) NULL ,
              Renewal VARCHAR(15) NULL ,
              Industry VARCHAR(125) NULL ,
              State VARCHAR(15) NULL ,
              InceptionDate DATETIME NULL ,
              ExpiryDate DATETIME NULL ,
              AssumedDirect VARCHAR(20) NULL ,
              ProductGroup VARCHAR(50) NULL ,
              ProductDepartment VARCHAR(50) NULL ,
              SectionName VARCHAR(50) NULL ,
              PolicyCoverage VARCHAR(50) NULL ,
              Broker VARCHAR(100) NULL ,
              Assured VARCHAR(100) NULL ,
              AssuredDBNumber VARCHAR(30) NULL ,
              AssuredCountry VARCHAR(50) NULL ,
              AssuredState VARCHAR(50) NULL ,
              Underwriter VARCHAR(50) NULL ,
              Reassured VARCHAR(50) NULL ,
              Program VARCHAR(100) NULL ,
              PolicySource VARCHAR(15) NULL,
              BrokerState varchar(15) NULL,
              BrokerCity varchar(50) NULL,
              BrokerCounty varchar(100) NULL,
              PrimaryExcess varchar(100) NULL,
              BrokerCode varchar(30) NULL)
        ON  [PRIMARY]


   -- eliminate duplicates in State lookup table
   SELECT Description, MIN(CodeValue) as CodeValue
   INTO #State
   FROM DM_DataStandard.dbo.State
   GROUP BY Description

   CREATE TABLE #tmpCounty
   (ZIP_CODE varchar(25) collate Latin1_General_CI_AI, COUNTY varchar(50))

   INSERT INTO #tmpCounty
   SELECT ZIP_CODE, MAX(UPPER(COUNTY)) as COUNTY
   FROM EDW_PREPROD.dbo.DRG_MVD_DW_CITY_STATE_ZIP_COUNTY GROUP BY ZIP_CODE

   CREATE NONCLUSTERED INDEX [tmp_cty] ON [dbo].[#tmpCounty] ([ZIP_CODE])

   /*
    *
    * Step 3 - Load policy level Genius/Dragon limit data ** use staging table instead **
    *
    */



   /*
    *
    * Step 4 - Load all Genius/Dragon limit summary data
    *
    */

        IF @Verbose IS NOT NULL
            BEGIN
                PRINT ' - Load Genius/Dragon limit summary data into #tmpLimitSummary'
            END

        INSERT  #tmpLimitSummary
   --
                SELECT  ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded')  as Segment,
                        SUBSTRING(ISNULL(REPLACE(mpd.BRCH_GRP_NAME, 'USA',
                                                 'US'), 'Not Coded'), 1, 25) AS Region ,
                        SUBSTRING(ISNULL(bran.Branch, 'Not Coded'), 1, 25) AS Office ,
                        ISNULL(bt.BusinessType,'Not Coded')  AS BusinessType ,
		        ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded')  as LineOfBusiness,
                        SUBSTRING(mpd.PLCY_NBR, 1, 50) AS Policy_Number ,
                        ISNULL(lim.Limit_Base, 0) AS Limit_Base ,
                        ISNULL(lim.Limit_USD, 0) AS Limit_USD ,
                        ISNULL(lim.Attach_Base, 0) AS Attach_Base ,
                        ISNULL(lim.Attach_USD, 0) AS Attach_USD ,
                        0 AS PremiumITD ,
                        SUBSTRING(mpd.PLCY_REC_TYPE_NAME, 1, 50) AS Policy_Record_Type ,
                        SUBSTRING(mpd.PLCY_STAT_NAME, 1, 50) AS Policy_Status ,
                        SUBSTRING(mpd.REASON_NAME, 1, 50) AS Reason ,
                        SUBSTRING(REPLACE(ISNULL(mpd.PLCY_LOB_NAME,
                                                 'Not Coded'), 'Uncoded',
                                          'Not Coded'), 1, 50) AS SubLineOfBusiness ,
                        SUBSTRING(REPLACE(ISNULL(brkr.BROKER_ZONE, 'Not Coded'),
                                          'Uncoded', 'Not Coded'), 1, 50) AS Broker_Production_Region ,
                        REPLACE(SUBSTRING(ISNULL(mpd.BRKRGRP_NAME, 'Not Coded'), 1, 75),'Not classified at this level','Not Coded') AS Broker_Group ,
                        CASE mpd.RENEW_BUS_NAME
                          WHEN 'Yes' THEN 'Renewal'
                          WHEN 'Uncoded' THEN 'Not Coded'
                          ELSE SUBSTRING(mpd.RENEW_BUS_NAME, 1, 15)
                        END AS Renewal_Business ,
                        CASE naic.Sector
                          WHEN 'Uncoded' THEN 'Not Coded'
                          ELSE SUBSTRING(ISNULL(naic.Sector, 'Not Coded'), 1,
                                         125)
                        END AS Assured_NAIC_Industry ,
                        CASE WHEN SUBSTRING(mpd.RISK_LOC_ST_CD, 1, 15) = '-9999'
                             THEN 'Not Coded'
                             ELSE SUBSTRING(mpd.RISK_LOC_ST_CD, 1, 15)
                        END AS State ,
                        mpd.INCEPT__1 AS Inception_Date ,
                        mpd.EXP__1 AS Expiry_Date ,
                        CASE mpd.ASSMD_DIRECT_NAME
                          WHEN 'Uncoded' THEN 'Not Coded'
                          ELSE SUBSTRING(mpd.ASSMD_DIRECT_NAME, 1, 20)
                        END AS AssumedDirect ,
                        CASE mpd.PROD_GRP_NAME
                          WHEN 'Not classified at this level' THEN 'Not Coded'
                          ELSE SUBSTRING(ISNULL(mpd.PROD_GRP_NAME, 'Not Coded'),
                                         1, 50)
                        END AS Product_Group ,
                        SUBSTRING(mpd.PLCY_PROD_DEPT_NAME, 1, 50) AS Product_Department_Name ,
                        SUBSTRING(mpd.SECT_NAME, 1, 50) AS SectionName ,
                        SUBSTRING(REPLACE(ISNULL(mpd.PLCY_COV_TYPE_NAME,
                                                 'Not Coded'), 'Uncoded',
                                          'Not Coded'), 1, 50) AS PolicyCoverage ,
                        SUBSTRING(mpd.BRKR_LEGAL_NM, 1, 100) AS Broker ,
                        SUBSTRING(mpd.ASSRD_LEGAL_NM, 1, 100) AS Assured_Legal_Name ,
                        SUBSTRING(ISNULL(mpd.ASSRD_D_AND_B, ''), 1, 30) AS AssuredDBNumber ,
                        SUBSTRING(mpd.ASSRD_CTRY, 1, 50) AS AssuredCountry ,
                        SUBSTRING(mpd.ASSRD_ST, 1, 50) AS AssuredState ,
                        SUBSTRING(mpd.UW_NAME, 1, 50) AS Underwriter ,
                        SUBSTRING(mpd.REASSRD_LEGAL_NM, 1, 50) AS Reassured ,
                        SUBSTRING(ISNULL(pgm.Program, 'Not Coded'), 1, 100) AS Program ,
                        SUBSTRING(plcy.POLICY_SOURCE, 1, 15) AS Policy_Source,
                        SUBSTRING(ISNULL(REPLACE(st.CodeValue,'-9999','Not Coded'), 'Not Coded'),1,15) as BrokerState,
                        SUBSTRING(CASE plcy.POLICY_SOURCE WHEN 'DRAGON' THEN IsNull(mpd.BRKR_ADDR_LN_3, 'Not Coded') ELSE 'Not Coded' END,1,50) as BrokerCity,
                        SUBSTRING(ISNULL(cnty.COUNTY, 'Not Coded'),1,100) AS BrokerCounty,
                        CASE plcy.DR WHEN 'Umbrella' THEN plcy.DR WHEN 'Excess' THEN plcy.DR WHEN 'Primary' THEN plcy.DR ELSE 'Not Coded' END as PrimaryExcess,
                        CASE mpd.BRKR_CD WHEN '-9999' THEN 'Not Coded' WHEN 'NOOID' THEN 'Not Coded' ELSE SUBSTRING(mpd.BRKR_CD,1,30) END as BrokerCode
                FROM    stage.policies plcy -- join to all policies on/after BuildStart year
                        INNER JOIN stage.map_policies mpd ON plcy.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                                                             AND mpd.EXP__1 >= @StartYear
                                                             AND mpd.MSTR_PLCY_CD_1 IN ('Not classified at this level','1')

        -- join (calculated) summary limit data
                        INNER JOIN stage.map_limits lim ON plcy.MSTR_PLCY_CD = lim.MSTR_PLCY_CD 

        -- join broker production region
                        LEFT OUTER JOIN stage.brokers brkr ON brkr.BRKR_CD = mpd.BRKR_CD
                                                              AND brkr.start_date <= GETDATE()
                                                              AND brkr.end_date > GETDATE()

        -- join industry code
                        LEFT OUTER JOIN stage.naics naic ON mpd.ASSRD_NAIC = naic.NAIC_Code

        -- join common dimensions mapped from EDW
                        LEFT OUTER JOIN map.EdwSegment segm ON mpd.BRANCH_NAME = segm.EdwBranch COLLATE DATABASE_DEFAULT

        -- join segment overrides
        LEFT OUTER JOIN Dashboard.map.SegmentOverride so
           ON  mpd.BRANCH_NAME = so.Branch COLLATE DATABASE_DEFAULT
           AND mpd.PLCY_PROD_DEPT_NAME = so.LineOfBusiness COLLATE DATABASE_DEFAULT

        -- join common dimensions mapped from EDW
                        LEFT OUTER JOIN map.EdwBranch bran ON mpd.BRANCH_NAME = bran.EdwBranch COLLATE DATABASE_DEFAULT

        -- join business type maps
        LEFT OUTER JOIN Dashboard.map.EdwBUsinessType bt
           ON ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded') = bt.Segment
           AND plcy.US_BUSINESS_TYPE = bt.EDWBusinessType  COLLATE DATABASE_DEFAULT
           AND ISNULL(plcy.AwwFlag,'N') = bt.AwwFlag COLLATE DATABASE_DEFAULT
           AND bt.Active = 1

        -- join common dimensions mapped from EDW
                        LEFT OUTER JOIN map.EdwLineOfBusiness lob ON mpd.PLCY_PROD_DEPT_NAME = lob.EDWLineOfBusiness COLLATE DATABASE_DEFAULT
                                                              AND mpd.PLCY_LOB_NAME = lob.EDWSubLineOfBusiness COLLATE DATABASE_DEFAULT
                LEFT JOIN Dashboard.map.LineOfBusinessOverride lo
                        ON mpd.PLCY_PROD_DEPT_NAME = lo.LineOfBusiness COLLATE DATABASE_DEFAULT
                        AND plcy.US_BUSINESS_TYPE = lo.BusinessType COLLATE DATABASE_DEFAULT
                        AND ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded') = lo.Segment
        -- join program, renewal indicators
                        LEFT JOIN ( SELECT  code.PLCY_NBR ,
                                            CASE PLCY_RENEW_OF
                                              WHEN 'NewPolicy' THEN 'New'
                                              ELSE 'Renewal'
                                            END AS Renewal ,
                                            LEFT(ISNULL(PGM_PROGRAM_MANAGER, ISNULL(DR_SUBPROGRAM,'Not Coded')),100) as Program

                                    FROM    stage.policies code
                                            INNER JOIN ( SELECT
                                                              MAX(LAST_UPDT_DT) AS MaxDt ,
                                                              PLCY_NBR
                                                         FROM stage.policies
                                                         WHERE
                                                              PLCY_NBR NOT LIKE '%Not classified%'
                                                         GROUP BY PLCY_NBR
                                                       ) sub ON sub.PLCY_NBR = code.PLCY_NBR
                                                              AND sub.MaxDt = code.LAST_UPDT_DT
                                    WHERE   code.PLCY_NBR NOT LIKE '%Not classified%'
                                    GROUP BY code.PLCY_NBR ,
                                            PLCY_RENEW_OF ,
                                            PGM_PROGRAM_MANAGER ,
                                            DR_SUBPROGRAM
                                  ) pgm ON pgm.PLCY_NBR = mpd.PLCY_NBR COLLATE DATABASE_DEFAULT


        LEFT JOIN #State st
            ON mpd.BRKR_ST = st.Description COLLATE DATABASE_DEFAULT

        LEFT JOIN #tmpCounty cnty
            ON LEFT(mpd.BRKR_POSTAL_CD,5) = cnty.ZIP_CODE COLLATE DATABASE_DEFAULT


   -- all policies (inner join on MAP_POLICY_DIRECT already restricts to BuildStart year and on
                WHERE   plcy.ICP IS NOT NULL
                        AND plcy.POLICY_SOURCE != 'Not classified at this level'
                        AND mpd.PLCY_PROD_DEPT_NAME != '-9999'
                        AND mpd.PLCY_REC_TYPE_NAME = 'Policy'



       -- remove WebSure quotes flagged as Policy, and duplicate (renamed) policies
       DELETE FROM #tmpLimitSummary
             WHERE PolicySource = 'WEBSURE' AND (PolicyNumber like '-9999%' or CHARINDEX('/',PolicyNumber) = 0)

       CREATE INDEX  tmp_PolLims ON [#tmpLimitSummary] (InceptionDate,ExpiryDate)

   /*
    *
    * Step 5 - Load all TIRS limit summary data
    *
    */

        IF @Verbose IS NOT NULL
            BEGIN
                PRINT ' - Load TIRS retention data into #tmpRetention - Future Use'
            END

   -- TIRS data has not been incoprorated at this point in time


   /*
    *
    * Step 6 - Update any blank state entries to uncoded
    *
    */

   --IF @Verbose IS NOT NULL
   --   BEGIN
   --      PRINT ' - Updating blank state entries'
   --   END

   --UPDATE #tmpLimitSummary SET [State] = 'Not Coded' WHERE [State] = '-9999'


   /*
    *
    * Step 7 - Update additional measure values
    *
    */


        IF @Verbose IS NOT NULL
            BEGIN
                PRINT ' - Populating table #tmpPremiumITD'
            END ;


   UPDATE   #tmpLimitSummary
   SET      PremiumITD = b.PremiumITD
   FROM     #tmpLimitSummary a
            INNER JOIN stage.earnings b ON a.PolicyNumber = b.PolicyNumber ;

   -- Aug 12 2019: remove entries without associated GWP, to eliminate cancelled policies, etc
   DELETE FROM #tmpLimitSummary
      WHERE PremiumITD = 0

   /*
    *
    * Step 8 - Create missing Dimension members (not created via the GL staging load)
    *
    */

        INSERT  INTO dbo.StageDimension
                ( Period ,
                  Date ,
                  Segment ,
                  Region ,
                  Office ,
                  BusinessType ,
                  LineOfBusiness
                )
   --
                SELECT DISTINCT
                        dt.Period ,
                        dt.StartDate ,
                        lim.Segment ,
                        lim.Region ,
                        lim.Office ,
                        lim.BusinessType ,
                        lim.LineOfBusiness
                FROM    ( SELECT DISTINCT
                                    Period ,
                                    Date AS StartDate ,
                                    DATEADD(MONTH, 1, Date) AS EndDate
                          FROM      dbo.StageDimension
                          WHERE     Date <= GETDATE()
                        ) dt
                        INNER JOIN #tmpLimitSummary lim ON lim.InceptionDate < dt.EndDate
                                                           AND lim.ExpiryDate >= DATEADD(DAY,
                                                              -1, dt.EndDate)

       -- missing dimensions flag in the outer join
                        LEFT OUTER JOIN dbo.StageDimension dim ON dt.Period = dim.Period
                                                              AND lim.Segment = dim.Segment
                                                              AND lim.Region = dim.Region
                                                              AND lim.Office = dim.Office
                                                              AND lim.BusinessType = dim.BusinessType
                                                              AND lim.LineOfBusiness = dim.LineOfBusiness
                WHERE   dim.Segment IS NULL


   /*
    *
    * Step 9 - Determine Dimension IDs and store data into dbo.StageLimit
    *
    */

        IF @Verbose IS NOT NULL
            BEGIN
                PRINT ' - Load policy limit data into dbo.StageLimit'
            END

create statistics tmpmissing on #tmpLimitSummary (Segment, Region, Office, BusinessType, LineOfBusiness, InceptionDate, ExpiryDate)




        INSERT  INTO dbo.StageLimit
   --
                SELECT  dim.DimensionID ,
                        lim.PolicyNumber ,
                        lim.Limit_Base ,
                        lim.Limit_USD ,
                        lim.Attach_Base ,
                        lim.Attach_USD ,
                        lim.PremiumITD ,
                        lim.PolicyRecordType ,
                        lim.PolicyStatus ,
                        lim.Reason ,
                        lim.SubLineOfBusiness ,
                        lim.BrokerRegion ,
                        lim.BrokerGroup ,
                        lim.Renewal ,
                        lim.Industry ,
                        lim.State ,
                        lim.InceptionDate ,
                        lim.ExpiryDate ,
                        lim.AssumedDirect ,
                        lim.ProductGroup ,
                        lim.ProductDepartment ,
                        lim.SectionName ,
                        lim.PolicyCoverage ,
                        lim.Broker ,
                        lim.Assured ,
                        lim.AssuredDBNumber ,
                        lim.AssuredCountry ,
                        lim.AssuredState ,
                        lim.Underwriter ,
                        lim.Reassured ,
                        lim.Program ,
                        lim.PolicySource,
                        lim.BrokerState,
                        lim.BrokerCity,
                        lim.BrokerCounty,
                        lim.PrimaryExcess,
                        lim.BrokerCode
                FROM    -- generate in-force limits for each policy
                        ( SELECT DISTINCT
                                    Period ,
                                    Date AS StartDate ,
                                    DATEADD(MONTH, 1, Date) AS EndDate
                          FROM      dbo.StageDimension
                          WHERE     Date <= GETDATE()
                        ) dt
                        INNER JOIN #tmpLimitSummary lim ON lim.InceptionDate < dt.EndDate
                                                           AND lim.ExpiryDate >= DATEADD(DAY,
                                                              -1, dt.EndDate)

       -- join to common dimension table and get ID
                        INNER JOIN dbo.StageDimension dim ON dt.Period = dim.Period
                                                             AND lim.Segment = dim.Segment
                                                             AND lim.Region = dim.Region
                                                             AND lim.Office = dim.Office
                                                             AND lim.BusinessType = dim.BusinessType
                                                             AND lim.LineOfBusiness = dim.LineOfBusiness


   /*
    *
    * Step 9 - Clean up our temp tables
    *
    */

        IF @Verbose IS NOT NULL
            BEGIN
                PRINT ' - Drop temp table(s) '
            END

        DROP TABLE #tmpLimitSummary

       SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)

		SELECT @vdt_data_datetime = @vdt_process_start_datetime

		/*Update etl_controller:*/

		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id

        COMMIT TRANSACTION

    END TRY

    BEGIN CATCH

        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id

		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH

