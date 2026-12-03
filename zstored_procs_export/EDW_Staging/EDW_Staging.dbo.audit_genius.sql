-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_genius


CREATE PROCEDURE dbo.audit_genius
AS /*****************************************************************************
	**		Name:	dbo.audit_genius
	**		Desc:	Rewrite for edw 2 Genius integration.
	**          Writes the source genius premium values to
	**          edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
	**          Based on edw_staging.dbo.audit_genius_premium and edw_staging.dbo.audit_genius_claims
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  04/29/2015  Robert Mc Gonigle  Making the daily audit process more
  **                                   conducive to change by breaking out
  **                                   the audit measure queries into
  **                                   individual stored procs.
	**                                   AccuRev #1377. INC0200984, CCB #5020.
  **	  06/24/2015  Robert Mc Gonigle  Adding in yesterdays premium measure.
	**                                   AccuRev #1513. INC0214985, CCB #5240.
  **	  07/13/2015  Robert Mc Gonigle  Changed order of today/yesterday values.
  **	  09/30/2015  Robert Mc Gonigle  Updated code to better handle NULLs, i.e.
  **                                   absence of data.
	**                                   AccuRev #1707. INC0236288, CCB #5670.
  **	  05/17/2016  Robert Mc Gonigle  Updated code to ignore missing transactions.
	**                                   AccuRev #2283. INC0285179, CCB #6880.
  **	  06/27/2016  Robert Mc Gonigle  Add source_key filter to ensure only Genius
  **                                   data is included.
	**                                   AccuRev #2470. INC0294322, CCB #7123.
  **	  07/26/2016  Robert Mc Gonigle  Updated code to ignore missing transactions.
	**                                   AccuRev #2607. INC0285179, CCB #6880.	
	**	2016-12-22	Gray Eastaugh		Update Genius premium logic to include FSL and TRR revenue codes
  **	  05/02/2017  Robert Mc Gonigle  Another attempt to ignore missing transactions.
	**                                   AccuRev #3505. INC0368875, CCB #8559.
  **	  06/17/2020  Robert Mc Gonigle  EDW 2 Genius integration rewrite.			
	******************************************************************************/
    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100),
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME = GETDATE(),
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vs_user_message VARCHAR(8000),
        @vs_user_message2 VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

	  --Audit values        
    DECLARE @EDW_Premium MONEY = 0;
    DECLARE @EDW_CededPremium MONEY = 0;
    DECLARE @EDW_Brokerage MONEY = 0;
    DECLARE @EDW_CededBrokerage MONEY = 0;
    DECLARE @EDW_Commission MONEY = 0;
    DECLARE @EDW_CededCommission MONEY = 0;
    DECLARE @EDW_CedingCommission MONEY = 0;

    DECLARE @EDW_GrossLossALAEPaid MONEY = 0
    DECLARE @EDW_CededLossALAEPaid MONEY = 0
    DECLARE @EDW_GeniusTodayPremium MONEY = 0;
    DECLARE @EDW_GeniusYesterdayPremium MONEY = 0; 
		
    DECLARE @EDW_CededLossALAEReserves MONEY = 0
    DECLARE @EDW_GrossLossALAEReserves MONEY = 0

    --Get the name of this proc
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);

    IF EXISTS
    (
        SELECT *
        FROM tempdb.dbo.sysobjects
        WHERE id = OBJECT_ID('tempdb.dbo.#MeasureResults')
    )
        DROP TABLE #MeasureResults;

    CREATE TABLE #MeasureResults
    (
          audit_key INT NOT NULL ,
        measure_key INT NOT NULL,
        measure_name NVARCHAR(100) NOT NULL,
        known_variance MONEY NULL,
        edw_value MONEY NULL,
        src_value MONEY NULL,
        diff_between_edw_and_src MONEY NULL
    );

    BEGIN TRY

        -- Set the error message to describe the next step
        SET @vs_user_message = 'Error getting measure details.';

--SELECT * FROM EDW_Staging.dbo.audit_measure ORDER BY measure_order

        -- Look up the measure key.
        -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
        --test this for duplicate measures
        INSERT INTO #MeasureResults
        SELECT DISTINCT
                        0 AS audit_key ,
            am.measure_key AS measure_key,
            am.measure_name AS measure_name,
            ISNULL(akv.known_variance, 0) AS known_variance,
            0.00 AS edw_value,
            0.00 AS src_value,
            0.00 AS diff_between_edw_and_src
        FROM dbo.audit_measure am
            LEFT JOIN dbo.audit_known_variance akv
                ON am.measure_key = akv.measure_key
                   AND GETDATE()
                   BETWEEN akv.start_datetime AND akv.end_datetime
                   AND akv.is_active = 1
        WHERE GETDATE()
              BETWEEN am.start_datetime AND am.end_datetime
              AND am.is_active = 1
              AND am.measure_name IN ( 
          'Genius Premium', 'Genius Brokerage', 'Genius Commission'
        , 'Genius Ceded Premium', 'Genius Ceded Brokerage', 'Genius Ceded Commission'
	      , 'Genius Gross Loss ALAE Paid', 'Genius Gross Loss ALAE Reserves'
	      , 'Genius Ceded Loss ALAE Paid', 'Genius Ceded Loss ALAE Reserves'
              , 'Genius Premium EDW yesterday / EDW today' );


             UPDATE mr 
             SET audit_key = ar.audit_key, src_value = ar.src_value
             FROM #MeasureResults mr
             JOIN (
             SELECT TOP 11 ar.audit_key, ar.measure_key, ar.src_value, ar.audit_datetime FROM EDW_Staging.dbo.audit_result ar
             LEFT JOIN EDW_Staging.dbo.audit_measure am ON ar.measure_key = am.measure_key
                             WHERE   GETDATE() BETWEEN am.start_datetime
                                  AND     am.end_datetime
                        AND am.is_active = 1
              AND am.measure_name IN ( 
          'Genius Premium', 'Genius Brokerage', 'Genius Commission'
        , 'Genius Ceded Premium', 'Genius Ceded Brokerage', 'Genius Ceded Commission'
	      , 'Genius Gross Loss ALAE Paid', 'Genius Gross Loss ALAE Reserves'
	      , 'Genius Ceded Loss ALAE Paid', 'Genius Ceded Loss ALAE Reserves'
              , 'Genius Premium EDW yesterday / EDW today'
               )
                                                 
                                                   AND ar.is_current = 1 ORDER BY ar.audit_datetime DESC) ar
             ON mr.measure_key = ar.measure_key

             --SELECT * FROM #MeasureResults
        -- Set the error message to describe the next step
        SET @vs_user_message = 'Error calculating audit values.';

        --
        --  Audit values

        -- Direct Underwriting Amounts
        SELECT  @EDW_Premium = ISNULL(SUM(PREMIUMUSD), 0) ,
                @EDW_CededPremium = ISNULL(SUM(CEDEDPREMIUMUSD), 0) ,
                @EDW_Brokerage = ISNULL(SUM(BROKERAGEUSD), 0) ,
                @EDW_CededBrokerage = ISNULL(SUM(CEDED_BROKERAGE_USD), 0) ,
                @EDW_Commission = ISNULL(SUM(COMMISSIONUSD), 0) ,
		--	@EDW_CededCommission=SUM(CEDED_COMMISSION_USD),
                @EDW_CededCommission = ISNULL(SUM(CEDING_COMMISSION_USD), 0)
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON RS.DIRECT_MSTR_PLCY_OID = MP.BE_ID
        WHERE   ISNULL(rs.source_key, 0) = 2  -- Genius
                --AND LEFT(DIRECT_MSTR_PLCY_OID, 1) NOT IN ( 'D', 'L' ,'P')
                AND RS.DIRECT_MSTR_PLCY_OID IS NOT NULL;	
		-- added 27oct-2008 tq to exclude drw amounts


		-- Begin Claims section

		SELECT
			@EDW_GrossLossALAEPaid=ISNULL(SUM(clm.CLM_PD_USD), 0),
			@EDW_GrossLossALAEReserves=ISNULL(SUM(clm.CLM_RES_USD), 0)
		FROM 
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm
			INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map
				ON clm.CLM_SECT_OID=map.BE_ID
			JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL 
				ON clm.DIRECT_MSTR_PLCY_OID=pol.BE_ID
			JOIN EDW_PREPROD.dbo.MAP_AUTH_STATUS MapAuth
				ON clm.AUTH_STATUS_OID=MapAuth.BE_ID AND mapauth.END_DATE='9999-12-31'
			JOIN EDW_PREPROD.dbo.MAP_OS_STATUS MapOS
				ON clm.OS_STATUS_OID=MapOS.BE_ID AND mapOS.END_DATE='9999-12-31'
		where clm.source_key=2 /* Genius */
		AND [CLM_TXN_HDR]  NOT LIKE   'WO-PROCEDE%' --Exclude Procede Cash Write-Off 
		AND ISNULL(clm.is_procede, 0) != 1
		AND 
			(
			(MapOS.OS_STATUS_NAME IN ('O/S Confirmed','Unapplicable'))
			OR
			(MapAuth.AUTH_STATUS_NAME IN ('Authorised','Not Applicable'))
			)

		SELECT
			@EDW_CededLossALAEPaid=ISNULL(SUM(clm.CLM_PD_RI_USD), 0),
			@EDW_CededLossALAEReserves=ISNULL(SUM(clm.CLM_RES_RI_USD), 0)
		FROM 
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm
			INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map
			ON clm.CLM_SECT_OID=map.BE_ID
		where left(DIRECT_MSTR_PLCY_OID,1) not in ('D','L')
		AND [CLM_TXN_HDR]  NOT LIKE   'WO-PROCEDE%' --Exclude Procede Cash Write-Off
		AND ISNULL(clm.source_key, 0) = 2  -- Genius

				-- End Claims Section

	  --'Genius Premium EDW yesterday / EDW today' -- EDW value will be today's EDW value, Source will be yesterday's EDW value
        SET @EDW_GeniusTodayPremium = @EDW_Premium;
  	
        DECLARE @YesterdayMidnight DATETIME ,
            @MostRecentAuditKey INT;
          
        SELECT  @YesterdayMidnight = DATEADD(ss, -1,
                                             ( CAST(dbo.getFormattedDateNoTime(GETDATE()) AS DATETIME) ));
    
    --Now get the audit result we want closest (earlier) to that time
        SELECT  @MostRecentAuditKey = MAX(ar.audit_key)
        FROM    dbo.audit_result ar
                JOIN #MeasureResults mr ON ar.measure_key = mr.measure_key
        WHERE   mr.measure_name = 'Genius Premium'
                AND ar.audit_datetime <= @YesterdayMidnight;
       
        SELECT  @EDW_GeniusYesterdayPremium = edw_value
        FROM    dbo.audit_result
        WHERE   audit_key = @MostRecentAuditKey;

        -- Write the values stored in variables to our temporary table in preparation to write to the audit results table
        UPDATE  #MeasureResults
        SET     edw_value = @EDW_Premium 
                --src_value = @GNS_Premium
        WHERE   measure_name = 'Genius Premium';

        UPDATE #MeasureResults
        SET     edw_value = @EDW_GeniusTodayPremium
               --src_value = @EDW_GeniusYesterdayPremium
        WHERE   measure_name = 'Genius Premium EDW yesterday / EDW today'; 

        UPDATE  #MeasureResults
        SET     edw_value = @EDW_CededPremium 
                --src_value = @GNS_CededPremium
        WHERE   measure_name = 'Genius Ceded Premium';

        UPDATE #MeasureResults
        SET     edw_value = @EDW_Brokerage 
                --src_value = @GNS_Brokerage
        WHERE   measure_name = 'Genius Brokerage';

        UPDATE #MeasureResults
        SET     edw_value = @EDW_CededBrokerage 
                --src_value = @GNS_CededBrokerage
        WHERE   measure_name = 'Genius Ceded Brokerage';
        UPDATE  #MeasureResults
        SET     edw_value = @EDW_Commission 
                --src_value = @GNS_Commission
        WHERE   measure_name = 'Genius Commission';

        -- Claims
        UPDATE #MeasureResults
        SET     edw_value = @EDW_CededCommission 
                --src_value = @GNS_CededCommission
        WHERE   measure_name = 'Genius Ceded Commission';

    UPDATE #MeasureResults
    SET edw_value = @EDW_GrossLossALAEPaid
       --src_value = (@GNS_GrossLossALAEPaid * -1)
    WHERE measure_name = 'Genius Gross Loss ALAE Paid'

    UPDATE #MeasureResults
    SET edw_value = @EDW_CededLossALAEPaid
       --src_value = (@GNS_CededLossALAEPaid * -1)
    WHERE measure_name = 'Genius Ceded Loss ALAE Paid'

    UPDATE #MeasureResults
    SET edw_value = @EDW_GrossLossALAEReserves
       --src_value = (@GNS_GrossLossALAEReserves * -1)
    WHERE measure_name = 'Genius Gross Loss ALAE Reserves'

    UPDATE #MeasureResults
    SET edw_value = @EDW_CededLossALAEReserves 
       --src_value = (@GNS_CededLossALAEReserves * -1)
    WHERE measure_name = 'Genius Ceded Loss ALAE Reserves'
    
        UPDATE #MeasureResults
        SET     diff_between_edw_and_src = ( ( edw_value - src_value )
                                             - known_variance );

        -- Set the error message to describe the next step
        SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.';

        --Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
        -- and the new values inserted as part of the same task.
        BEGIN TRANSACTION;

        --SELECT * FROM #MeasureResults

        --mark any old results for these measures as expired
        UPDATE  ar
        SET     ar.audit_datetime  = @vdt_process_start_datetime,
         ar.edw_value = mr.edw_value
        , ar.known_variance = mr.known_variance
        , ar.diff_between_edw_and_src = mr.diff_between_edw_and_src
      --SELECT ar.is_current
        FROM    dbo.audit_result ar
                JOIN #MeasureResults mr ON ar.audit_key = mr.audit_key
        WHERE   ar.is_current = 1;


        /*	UPDATE 
		EDW_PREPROD.edw2.build_control 
	SET 
		control_value_date=GETDATE() 
	WHERE 
		control_name='premium_last_source_extract_date' */

        /*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message2,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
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
