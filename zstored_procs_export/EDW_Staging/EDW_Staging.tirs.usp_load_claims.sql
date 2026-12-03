-- Database: EDW_Staging
-- Schema: tirs
-- Procedure: usp_load_claims


-- exec etl.dbo.load_edw_2 'tirs_non_ref_staging_load'
-- exec EDW_Staging.[tirs].[usp_load_claims]
-- select top 1000 * from tirs.claims

CREATE  PROCEDURE [tirs].[usp_load_claims]
AS

SET NOCOUNT ON;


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

	DECLARE @cdc_date DATETIME = (SELECT DATEADD(DAY, -2, CAST(etlData AS DATETIME)) FROM EDW_Staging.dbo._ETLControl WHERE etlKey = 'TIRS_CDC_Date' )
	
	IF OBJECT_ID('tempdb..#MAP_TIRS_Claims_CDC') IS NOT NULL DROP TABLE #MAP_TIRS_Claims_CDC

	-- logic from src_tirs_db.SSIS.usp_TIRS_Claim_Drop_Create_MAP_TIRS_Claims_CDC
	SELECT DISTINCT	   clm_key
	INTO #MAP_TIRS_Claims_CDC
	FROM
	(	SELECT clm_key
		FROM SRC_TIRS_DB.dbo.EDW_CLM_Master
		WHERE (lastmod_dt >= @cdc_date OR touch_dt >= @cdc_date)		

	UNION ALL
	 SELECT DISTINCT TIRS_CLM_CD
	 FROM EDW_PREPROD.dbo.ATT_TIRS_CLM_STATUS_CD CLM_STATUS	 
		 INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_CLM TIRS_CLM
			 ON CLM_STATUS.BE_ID = TIRS_CLM.TIRS_CLM_STATUS
		 INNER JOIN SRC_TIRS_DB.dbo.EDW_CLM_Master cm
			 ON TIRS_CLM.TIRS_CLM_CD = CONVERT(VARCHAR, cm.clm_key)
	 WHERE TIRS_CLM.END_DATE = '9999-12-31'
			AND CLM_STATUS.END_DATE = '9999-12-31'
			AND TIRS_CLM.TIRS_CLM_CD <> 'Not classified at this level'
			AND CLM_STATUS.TIRS_CLM_STATUS_CD <> cm.status_flg COLLATE Latin1_General_CI_AI
	UNION ALL
	SELECT tm.clm_key AS TIRS_CLM_CD
	 FROM SRC_TIRS_DB.dbo.claim_cat tm
		 LEFT OUTER JOIN
		 (
			 SELECT DISTINCT
					clm.CLM_CAT_CD AS Claim_Cat_Code,
					clm.TIRS_CLM_CD AS Claim_Code
			 FROM EDW_PREPROD.dbo.MAP_TIRS_CLM clm
			 WHERE clm.END_DATE = '12/31/9999'
				   AND clm.CLM_CAT_CD NOT IN ( '-9999' )
				   AND TIRS_CLM_CD <> 'Not classified at this level'
				   AND clm.source_key = 4
		 ) et
			 ON et.Claim_Cat_Code = CAST(tm.cat_key AS VARCHAR(30))
				AND et.Claim_Code = CAST(tm.clm_key AS VARCHAR(30))
	 WHERE et.Claim_Cat_Code IS NULL

	UNION ALL
	SELECT clm_key
	 FROM SRC_TIRS_DB.dbo.claim_diary cd
		 INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_CLM mtc
			 ON mtc.TIRS_CLM_CD = CONVERT(VARCHAR(20), cd.clm_key)
				AND mtc.END_DATE = '12/31/9999'
	 WHERE 1 = 1
		   AND diary_due_dt <> mtc.DIARY_DUE_DATE_DT

	UNION ALL 
	-- include claims with new txns or changes to txn attributes
	SELECT TIRS_CLM_CD
	FROM SRC_TIRS_DB.SSIS.vw_TIRS_Claim_CBE_ClaimTransaction 
	WHERE (lastmod_dt >= @cdc_date OR touch_dt >= @cdc_date)

	UNION ALL 
	SELECT CLM_CD 
	FROM SRC_TIRS_DB.[SSIS].[vw_TIRS_Claim_TDS] 
	WHERE touch_dt > @cdc_date OR lastmod_dt > @cdc_date 
	) src;
	
	TRUNCATE TABLE [tirs].[claims] ;

    INSERT INTO [tirs].[claims]
               ([TIRS_CLM_CD]
               ,[TIRS_CLM_NAME]
               ,[TRTY]
               ,[TIRS_CLM_TYP_CD]
               ,[CLMT]
               ,[EXMNR_CD]
               ,[CEDNG_REF_NBR]
               ,[TIRS_LOB_CD]
               ,[BRKR_REF_NBR]
               ,[CLM_PLCY_TYP_CD]
               ,[CLM_NTR_CD]
               ,[INJR_TYP_CD]
               ,[ALAE_CD]
               ,[PLCY_LMT]
               ,[LOC]
               ,[CITY]
               ,STT_CD
               ,[ZIP]
               ,[LIAB_ASSMNT_CD]
               ,[FNL_DSP_CD]
               ,[GRSS_STLMT_AMT]
               ,[CDNT_SHR_STLMT]
               ,[PLNTF_AGE]
               ,[TRIAL_YR]
               ,[PTNL_REC_AMT]
               ,[OLD_CLM_NBR]
               ,[RPRT_OFF_CD]
               ,[LAST_MOD_CD]
               ,[DSP_TOT_AMT]
               ,[DSP_RES_AMT]
               ,[RES_TYP_CD]
               ,[RES_STATUS_CD]
               ,[RES_RSN_CD]
               ,[CLM_RES_CD]
               ,[LOSS_DESC]
               ,[REINSTMT_AMT]
               ,[PARENT_CLM_NBR]
               ,CTRY_CD
               ,[CNTY_CD]
               ,[TIRS_CLM_STATUS_CD]
               ,[CRSS_REF_CLM_NBR]
               ,[CLM_CAT_CD]
               ,[INSRD]
               ,[CLM_CREATE_DT]
               ,[CLM_CREATE_ID]
               ,[PAYEE]
               ,DIARY_DUE_DATE
               ,DIARY_FREQUENCY
               ,DIARY_EMPLOYEE_NAME
			   ,ASSM_CEDED_FLG_CD   -- PTE-483
  )

		SELECT ISNULL([TIRS_CLM_CD], '-9999')  [TIRS_CLM_CD]
               ,[TIRS_CLM_NAME]
               ,[TRTY]
               ,ISNULL([TIRS_CLM_TYP_CD], '-9999')  [TIRS_CLM_TYP_CD]
               ,[CLMT]
               ,ISNULL([EXMNR_CD], '-9999')  [EXMNR_CD]
               ,[CEDNG_REF_NBR]
               ,ISNULL([TIRS_LOB_CD], '-9999')  [TIRS_LOB_CD]
               ,[BRKR_REF_NBR]
               ,ISNULL([CLM_PLCY_TYP_CD], '-9999')  [CLM_PLCY_TYP_CD]
               ,ISNULL([CLM_NTR_CD], '-9999')  [CLM_NTR_CD]
               ,ISNULL([INJR_TYP_CD], '-9999')  [INJR_TYP_CD]
               ,ISNULL([ALAE_CD], '-9999')  [ALAE_CD]
               ,[PLCY_LMT]
               ,NULLIF([LOC],'') [LOC]
               ,[CITY]
               ,ISNULL([STT_CD], '-9999')  [STT_CD]
               ,[ZIP]
               ,ISNULL([LIAB_ASSMNT_CD], '-9999') [LIAB_ASSMNT_CD]
               ,ISNULL([FNL_DSP_CD], '-9999') [FNL_DSP_CD]
               ,[GRSS_STLMT_AMT]
               ,[CDNT_SHR_STLMT]
               ,[PLNTF_AGE]
               ,[TRIAL_YR]
               ,[PTNL_REC_AMT]
               ,[OLD_CLM_NBR]
               ,ISNULL([RPRT_OFF_CD], '-9999') [RPRT_OFF_CD]
               ,ISNULL([LAST_MOD_CD], '-9999') 
               ,[DSP_TOT_AMT]
               ,[DSP_RES_AMT]
               ,ISNULL([RES_TYP_CD], '-9999') [RES_TYP_CD]
               ,ISNULL([RES_STATUS_CD], '-9999') [RES_STATUS_CD]
               ,ISNULL([RES_RSN_CD], '-9999') [RES_RSN_CD]
               ,ISNULL([CLM_RES_CD], '-9999') [CLM_RES_CD]
               ,REPLACE(REPLACE(REPLACE(REPLACE(LOSS_DESC,char(13),''),char(10),''),',',''),'''','') AS [LOSS_DESC]
               ,[REINSTMT_AMT]
               ,[PARENT_CLM_NBR]
               ,CTRY_CD
               ,ISNULL([CNTY_CD], '-9999') [CNTY_CD]
               ,ISNULL([TIRS_CLM_STATUS_CD], '-9999') [TIRS_CLM_STATUS_CD]
               ,[CRSS_REF_CLM_NBR]
               ,ISNULL([CLM_CAT_CD], '-9999') [CLM_CAT_CD]
               ,[INSRD]
               ,[CLM_CREATE_DT]
               ,[CLM_CREATE_ID]
               ,[PAYEE]
               ,DIARY_DUE_DATE
               ,DIARY_FREQUENCY
               ,DIARY_EMPLOYEE_NAME
			   ,ISNULL([ASSM_CEDED_FLG_CD], '-9999')  [ASSM_CEDED_FLG_CD] 
		FROM SRC_TIRS_DB.SSIS.vw_TIRS_Claim_CBE_Claim
		JOIN #MAP_TIRS_Claims_CDC ON [TIRS_CLM_CD] = #MAP_TIRS_Claims_CDC.clm_key    

   /*
    IF EXISTS ( SELECT  *
                  FROM    tempdb.dbo.sysobjects
                  WHERE   id = OBJECT_ID('tempdb.dbo.#claims_reinstmt_amts') )
      DROP TABLE #claims_reinstmt_amts;

    SELECT claim_id, SUM(premium_cents) AS REINSTMT_AMT
    INTO #claims_reinstmt_amts
    from aw_src.tirs.claim_transactions
    WHERE claim_id IN (SELECT TIRS_CLM_CD FROM EDW_STAGING.tirs.claims)
    GROUP BY claim_id

    UPDATE c
    SET REINSTMT_AMT = cra.REINSTMT_AMT
    FROM EDW_STAGING.tirs.claims c
    JOIN #claims_reinstmt_amts cra
    ON c.TIRS_CLM_CD = cra.claim_id
	*/

    --rowcount for etl_controller record
    SELECT @vn_rows_processed = COUNT(*) FROM EDW_STAGING.tirs.claims
	
    /*Gather info for etl_controller*/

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
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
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

