-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_tirs_premium



/*
SELECT * FROM EDW_Staging.dbo.audit_result
WHERE is_current = 1
AND measure_key IN (19, 20, 21, 28)

SELECT * FROM EDW_Staging.dbo.audit_measure
WHERE is_active = 1
ORDER BY measure_order

*/

--exec edw_staging.dbo.audit_tirs_premium

CREATE PROCEDURE dbo.audit_tirs_premium
AS 

	/*****************************************************************************
	**		Name:	dbo.audit_tirs_premium
	**		Desc:	Writes the edw and tirs premium values to
	**          edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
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
  **	  09/10/2015  Robert Mc Gonigle  Performance enhancement. This proc was very slow on production.
  **	  09/30/2015  Robert Mc Gonigle  Updated code to better handle NULLs, i.e.
  **                                   absence of data.
	**                                   AccuRev #1707. INC0236288, CCB #5670.  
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
		DECLARE @DRW_tirsPremium MONEY = 0
		DECLARE @EDW_tirscommission MONEY = 0
    DECLARE @DRW_tirscommission MONEY = 0
    DECLARE @EDW_tirsbrokerage MONEY = 0
    DECLARE @DRW_tirsbrokerage MONEY = 0
    
		DECLARE @EDW_TIRSTodayPremium MONEY = 0
		DECLARE @EDW_TIRSYesterdayPremium MONEY = 0
    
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
    AND am.measure_name IN ('TIRS Premium', 'TIRS Premium EDW yesterday / EDW today', 'TIRS Commission', 'TIRS Brokerage')
    
	  -- Set the error message to describe the next step
    SET @vs_user_message = 'Error calculating audit values.'
    
	  --
	  --  Audit values
	  --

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
		
  	--'TIRS Premium EDW yesterday / EDW today' -- EDW value will be today's EDW value, Source will be yesterday's EDW value
  	SET @EDW_TIRSTodayPremium = @EDW_tirsPremium
  	
    DECLARE @YesterdayMidnight DATETIME
          , @MostRecentAuditKey INT
          
    SELECT @YesterdayMidnight = DATEADD(ss, -1, (CAST(dbo.getFormattedDateNoTime(GETDATE()) AS DATETIME)))
    
    --Now get the audit result we want closest (earlier) to that time
    SELECT @MostRecentAuditKey = MAX(ar.audit_key)
    FROM dbo.audit_result ar
    JOIN #MeasureResults mr
    ON ar.measure_key = mr.measure_key
    WHERE mr.measure_name = 'TIRS Premium'
    AND ar.audit_datetime <= @YesterdayMidnight
       
  	SELECT @EDW_TIRSYesterdayPremium = edw_value
    FROM dbo.audit_result
    WHERE audit_key = @MostRecentAuditKey
      
		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
    UPDATE #MeasureResults
    SET edw_value = @EDW_tirsPremium
      , src_value = @DRW_tirsPremium
    WHERE measure_name = 'TIRS Premium'

    UPDATE #MeasureResults
    SET edw_value = @EDW_TIRSTodayPremium
      , src_value = @EDW_TIRSYesterdayPremium
    WHERE measure_name = 'TIRS Premium EDW yesterday / EDW today'
    
    UPDATE #MeasureResults
    SET edw_value = @EDW_tirscommission
      , src_value = @DRW_tirscommission
    WHERE measure_name = 'TIRS Commission'
    
    UPDATE #MeasureResults
    SET edw_value = @EDW_tirsbrokerage
      , src_value = @DRW_tirsbrokerage
    WHERE measure_name = 'TIRS Brokerage'
    
    -- Calculate the difference between the sources
    UPDATE #MeasureResults
    SET diff_between_edw_and_src = ((edw_value - src_value) - known_variance)
    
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
                      