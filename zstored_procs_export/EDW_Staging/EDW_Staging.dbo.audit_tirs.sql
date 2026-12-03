-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_tirs



/*
--exec edw_staging.dbo.audit_tirs_source_values

SELECT am.measure_name, ISNULL(ar.edw_value, 0) AS edw_value, ISNULL(ar.src_value, 0) AS src_value
, ISNULL(ar.known_variance, 0) AS known_variance, ISNULL(ar.diff_between_edw_and_src, 0) AS diff_between_edw_and_src
FROM edw_staging.dbo.audit_measure am
LEFT JOIN edw_staging.dbo.audit_result ar
ON am.measure_key = ar.measure_key
AND ar.is_current = 1
WHERE am.is_active = 1
AND GetDate() BETWEEN start_datetime AND end_datetime
AND am.measure_name LIKE 'tirs%'
ORDER BY am.measure_order

--TIRS Premium EDW yesterday / EDW today	436304331131.17	0.00	0.00	98441777.60

--exec edw_staging.dbo.audit_tirs

*/


CREATE PROCEDURE dbo.audit_tirs
AS 

	/*****************************************************************************
	**		Name:	dbo.audit_tirs
	**		Desc:	Writes the edw premium values to
	**          edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
	**
	**		Date:	   	Author:			    Description:
	**		----------	------------	    ---------------------------------------
	**		09/21/2023  Robert Mc Gonigle	Initial creation for TIRS EDW2 integration.
	**                                      Used EDW_Staging.dbo.audit_tirs_premium as a guide.
	******************************************************************************/

    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GetDate() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
        	  
	    --Audit values        
        DECLARE @EDW_tirsPremium MONEY = 0
	    DECLARE @EDW_tirscommission MONEY = 0
        DECLARE @EDW_tirsbrokerage MONEY = 0
    
        DECLARE @EDW_TIRS_GrossLossALAEPaid MONEY = 0
        DECLARE @EDW_TIRS_GrossLossALAEReserves MONEY = 0

		DECLARE @EDW_TIRSTodayPremium MONEY = 0
		DECLARE @EDW_TIRSYesterdayPremium MONEY = 0
    
    --Get the name of this proc
	  SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
	    
    BEGIN TRY   
    
    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error getting measure details.'

    IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#MeasureResults'))  
     DROP TABLE #MeasureResults  
    
    CREATE TABLE #MeasureResults (
	  audit_key INT NOT NULL ,
      measure_key int not null,
      measure_name nvarchar(100) not null,
      known_variance money null,
      edw_value money null,
      src_value money null,
      diff_between_edw_and_src money null
    )

--	DROP TABLE #MeasureResults
    -- Look up the measure key.
    -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
    --test this for duplicate measures
    INSERT INTO #MeasureResults
    SELECT DISTINCT 
	        0 AS audit_key,
			am.measure_key AS measure_key, am.measure_name AS measure_name
    , ISNULL(akv.known_variance, 0) AS known_variance
    , 0 AS edw_value, 0 AS src_value, 0 AS diff_between_edw_and_src
    FROM dbo.audit_measure am
    LEFT JOIN dbo.audit_known_variance akv
    ON am.measure_key = akv.measure_key
    AND GetDate() BETWEEN akv.start_datetime AND akv.end_datetime
    AND akv.is_active = 1
    WHERE GetDate() BETWEEN am.start_datetime AND am.end_datetime
    AND am.is_active = 1
    AND am.measure_name IN ('TIRS Premium', 'TIRS Premium EDW yesterday / EDW today', 'TIRS Commission', 'TIRS Brokerage'
	    , 'TIRS Gross Loss ALAE Paid', 'TIRS Gross Loss ALAE Reserves')
    
    UPDATE mr 
    SET audit_key = ar.audit_key, src_value = ar.src_value
    FROM #MeasureResults mr
    JOIN (
    SELECT TOP 6 ar.audit_key, ar.measure_key, ar.src_value, ar.audit_datetime FROM EDW_Staging.dbo.audit_result ar
    LEFT JOIN EDW_Staging.dbo.audit_measure am ON ar.measure_key = am.measure_key
                    WHERE   GETDATE() BETWEEN am.start_datetime
                        AND     am.end_datetime
            AND am.is_active = 1
           AND am.measure_name IN ('TIRS Premium', 'TIRS Premium EDW yesterday / EDW today', 'TIRS Commission', 'TIRS Brokerage'
                                 , 'TIRS Gross Loss ALAE Paid', 'TIRS Gross Loss ALAE Reserves')
          AND ar.is_current = 1 ORDER BY ar.audit_datetime DESC) ar
          ON mr.measure_key = ar.measure_key

    --SELECT * FROM #MeasureResults

	  -- Set the error message to describe the next step
    SET @vs_user_message = 'Error calculating audit values.'
    
	  --
	  --  Audit values
	  --
	  --EDW RS_RI_ACCT
    SELECT @EDW_tirsPremium = ISNULL(SUM(R.WRTN_PREM), 0)
    , @EDW_tirscommission = ISNULL(SUM(R.COMM), 0)
    , @EDW_tirsbrokerage = ISNULL(SUM(R.TIRS_ACCT_BRKRG), 0)
    FROM EDW_PREPROD.WHSUSR.RS_RI_ACCT R
    LEFT JOIN EDW_PREPROD.dbo.MAP_CONTRACT_edw M  ON  R.CONTRACT_OID = M.BE_ID 
    --LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT ON MAP_REGT_DT.BE_ID = R.TIRS_ACCT_RGTN_DAY__OID AND MAP_REGT_DT.END_DATE='9999-12-31'
    --LEFT JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR MCA ON MCA.BE_ID= R.TIRS_ORIG_TIRS_ORIG_CURR_ AND MCA.END_DATE='9999-12-31'
    WHERE M.CONTRACT_NBR NOT LIKE 'p%'
    AND M.CONTRACT_NBR NOT LIKE 'AWAVS%'
    AND M.TIRS_UW_ASSM_CEDED_CD != 'C'  
    
    --EDW RS_RI_CLAIMS
    SELECT --CLM_CD, 
      @EDW_TIRS_GrossLossALAEPaid = SUM(IDMNT_A_1)
    , @EDW_TIRS_GrossLossALAEReserves = SUM(CHNG_R_1)
    FROM EDW_PREPROD.WHSUSR.RS_RI_CLAIMS
    WHERE CLM_CD NOT LIKE 'L%'
	AND CLM_CD != '100094'
		
  	--'TIRS Premium EDW yesterday / EDW today' -- EDW value will be today's EDW value, Source will be yesterday's EDW value
  	SET @EDW_TIRSTodayPremium = @EDW_tirsPremium
  	
    DECLARE @YesterdayMidnight DATETIME
          , @MostRecentAuditKey INT
          
    SELECT @YesterdayMidnight = DATEADD(ss, -1, (CAST(dbo.getFormattedDateNoTime(GETDATE()) AS DATETIME)))
    
    --Now get the audit result we want closest (earlier) to that time
    SELECT @MostRecentAuditKey = MAX(ar.audit_key)
    FROM dbo.audit_result ar
    JOIN dbo.audit_measure mr
    ON ar.measure_key = mr.measure_key
    WHERE mr.measure_name = 'TIRS Premium'
    AND ar.audit_datetime <= @YesterdayMidnight
	AND ar.edw_value != 0
       
	--print casT(@MostRecentAuditKey as varchar)

  	SELECT @EDW_TIRSYesterdayPremium = edw_value
    FROM dbo.audit_result
    WHERE audit_key = @MostRecentAuditKey

	--print casT(@EDW_TIRSYesterdayPremium as varchar)  -- 436205889353.57
	--print casT(@EDW_TIRSTodayPremium as varchar)  -- 436304331131.17

    UPDATE #MeasureResults
    SET src_value = @EDW_TIRSYesterdayPremium, edw_value = @EDW_TIRSTodayPremium
    WHERE measure_name = 'TIRS Premium EDW yesterday / EDW today'

	--SELECT * FROM #MeasureResults
	--SELECT * FROM dbo.audit_measure am
	--SELECT TOp 10 * FROM dbo.audit_result am WHERE measure_key = 19 ORDER BY audit_datetime DESC  -- 479806

	-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
    UPDATE #MeasureResults
    SET edw_value = @EDW_tirsPremium
    WHERE measure_name = 'TIRS Premium'

    UPDATE #MeasureResults
    SET edw_value = @EDW_tirscommission
    WHERE measure_name = 'TIRS Commission'
    
    UPDATE #MeasureResults
    SET edw_value = @EDW_tirsbrokerage
    WHERE measure_name = 'TIRS Brokerage'
    
	UPDATE #MeasureResults
    SET edw_value = @EDW_TIRS_GrossLossALAEPaid
    WHERE measure_name = 'TIRS Gross Loss ALAE Paid'

	UPDATE #MeasureResults
    SET edw_value = @EDW_TIRS_GrossLossALAEReserves
    WHERE measure_name = 'TIRS Gross Loss ALAE Reserves'

    -- Calculate the difference between the sources
    UPDATE #MeasureResults
    SET diff_between_edw_and_src = ((edw_value - src_value) - known_variance)
    
    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.'
    
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		-- and the new values inserted as part of the same task.
	  BEGIN TRANSACTION 
	  
      --SELECT * FROM #MeasureResults
    	
      --mark any old results for these measures as expired
      UPDATE  ar
      SET     ar.audit_datetime  = @vdt_process_start_datetime,
        ar.edw_value = mr.edw_value
	  , ar.src_value = CASE WHEN measure_name = 'TIRS Premium EDW yesterday / EDW today' THEN mr.src_value ELSE ar.src_value END -- special case for yesterday/today
      , ar.known_variance = mr.known_variance
      , ar.diff_between_edw_and_src = mr.diff_between_edw_and_src
    --SELECT ar.is_current
      FROM    dbo.audit_result ar
              JOIN #MeasureResults mr ON ar.audit_key = mr.audit_key
      WHERE   ar.is_current = 1;

      /*Gather info for etl_controller*/

      SET @vn_rows_processed = ROWCOUNT_BIG()
      SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

      /*Update etl_controller:*/
                   
     EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_process_start_datetime,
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

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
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
                      