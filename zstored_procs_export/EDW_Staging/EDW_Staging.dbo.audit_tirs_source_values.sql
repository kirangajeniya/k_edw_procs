-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_tirs_source_values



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

--exec edw_staging.dbo.audit_tirs

*/

CREATE PROCEDURE dbo.audit_tirs_source_values
AS 

	/*****************************************************************************
	**		Name:	dbo.audit_tirs_source_values
	**		Desc:	Writes the tirs source premium values to
	**          edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
    **
	**
	**		Date:	    Author:			     Description:
	**		----------	------------	     ---------------------------------------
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
		DECLARE @DRW_tirsPremium MONEY = 0
        DECLARE @DRW_tirscommission MONEY = 0
        DECLARE @DRW_tirsbrokerage MONEY = 0
    
        DECLARE @TIRS_GrossLossALAEPaid MONEY = 0
        DECLARE @TIRS_GrossLossALAEReserves MONEY = 0

		DECLARE @EDW_TIRSTodayPremium MONEY = 0
    
    --Get the name of this proc
	  SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
	  
    IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#MeasureResults'))  
     DROP TABLE #MeasureResults  
    
    CREATE TABLE #MeasureResults (  
      measure_key int not null,
      measure_name nvarchar(100) not null,
      known_variance money null,
      edw_value money null,
      src_value money null,
      diff_between_edw_and_src money null
    )
  
    BEGIN TRY   
    
    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error getting measure details.'

    -- Look up the measure key.
    -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
    --test this for duplicate measures
    INSERT INTO #MeasureResults
    SELECT DISTINCT am.measure_key AS measure_key, am.measure_name AS measure_name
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

	  -- Set the error message to describe the next step
    SET @vs_user_message = 'Error calculating audit values.'
    
	  --
	  --  Audit values
	  --
	  --TIRS SRC premium etc.
	  
    IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#FirstStepTable'))  
     DROP TABLE #FirstStepTable  

    SELECT ad.assumed_ceded_flg COLLATE Latin1_General_CI_AI as assumed_ceded_flg, ad.trty_key, ab.pr_cls_cd
    , ab.prem_wr, ab.Brokerage, ab.Comm
    INTO #FirstStepTable
    FROM src_tirs_db.dbo.acct_byline ab
    inner join SRC_TIRS_DB.dbo.acct_doc ad on ab.doc_key = ad.doc_key
    where ad.status_flg  = 'P'
    AND ad.assumed_ceded_flg != 'C'
    
    SELECT @DRW_tirsPremium = ISNULL(SUM(SUMMABLE_WRTN_PREM), 0)
    , @DRW_tirscommission = ISNULL(SUM(SUMMABLE_Commission), 0)
    , @DRW_tirsbrokerage = ISNULL(SUM(SUMMABLE_Brokerage), 0)
    FROM (
    SELECT ad.assumed_ceded_flg COLLATE Latin1_General_CI_AI as assumed_ceded_flg
    , RTRIM(LTRIM(lob.desc_txt)) COLLATE Latin1_General_CI_AI as LOB_NAME
    , SUM(isnull(ad.prem_wr,0)) as SUMMABLE_WRTN_PREM
    , SUM(isnull(ad.Brokerage,0)) as SUMMABLE_Brokerage
    , SUM(isnull(ad.Comm,0)) as SUMMABLE_Commission
    FROM #FirstStepTable ad
    LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ad.pr_cls_cd
    INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON ad.trty_key = tm.trty_key
    where tm.assumed_ceded_flg != 'C'
    group by RTRIM(LTRIM(lob.desc_txt)), ad.assumed_ceded_flg
    )l

	--claims
	
	--not ideal to use a view here...
	SELECT @TIRS_GrossLossALAEPaid = SUM(IDMNT_AMT)/* AS IDMNT_AMT*/, @TIRS_GrossLossALAEReserves = SUM(CHNG_RESRV)/* AS CHNG_RESRV*/
	FROM src_tirs_db.[SSIS].[vw_TIRS_Claim_TDS]
	-- 100094 is a known issue, it is included in edw but excluded from our source query. It looks like it SHOULD be excluded from EDW as it is an 'I' (informational)
	WHERE CLM_CD != '100094'
	
	/*
	--TIRS - raw - this will not always match src_tirs_db.[SSIS].[vw_TIRS_Claim_TDS] - as depending on when the prod backup was taken, the table which the view
	--relies on may not have been populated.
	SELECT @TIRS_GrossLossALAEPaid = SUM(indmnty_amt) /*AS IDMNT_AMT*/, @TIRS_GrossLossALAEReserves = SUM(delta_rsrvs)/* AS CHNG_RESRV*/
	FROM src_tirs_db.dbo.claim c
	JOIN src_tirs_db.dbo.claim_trans ct 
	ON c.clm_key = ct.clm_key
	JOIN SRC_TIRS_DB.dbo.trty_master tm
	ON c.trty_key = tm.trty_key
	WHERE 1 = 1
	-- 100094 is a known issue, it is included in edw but excluded from our source query. It looks like it SHOULD be excluded from EDW as it is an 'I' (informational)
	AND c.clm_key != 100094
	--AND c.clm_key = 4302
	*/
      
	-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
    UPDATE #MeasureResults
    SET src_value = @DRW_tirsPremium
    WHERE measure_name = 'TIRS Premium'
    
    UPDATE #MeasureResults
    SET src_value = @DRW_tirscommission
    WHERE measure_name = 'TIRS Commission'
    
    UPDATE #MeasureResults
    SET src_value = @DRW_tirsbrokerage
    WHERE measure_name = 'TIRS Brokerage'
  
	UPDATE #MeasureResults
    SET src_value = @TIRS_GrossLossALAEPaid
    WHERE measure_name = 'TIRS Gross Loss ALAE Paid'

	UPDATE #MeasureResults
    SET src_value = @TIRS_GrossLossALAEReserves
    WHERE measure_name = 'TIRS Gross Loss ALAE Reserves'
    
    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.'
    
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		-- and the new values inserted as part of the same task.
	  BEGIN TRANSACTION 
	  
   --SELECT * FROM #MeasureResults
    	
	  UPDATE ar
      SET ar.is_current = 0
      --SELECT ar.is_current
      FROM dbo.audit_result ar
      JOIN #MeasureResults mr
      ON ar.measure_key = mr.measure_key
      WHERE ar.is_current = 1

      INSERT INTO dbo.audit_result (measure_key, audit_datetime, edw_value, src_value
      , known_variance, diff_between_edw_and_src, is_current)
      SELECT DISTINCT measure_key, @vdt_process_start_datetime AS audit_datetime, edw_value, src_value
      , known_variance, diff_between_edw_and_src, 1 AS is_current
      FROM #MeasureResults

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
                      