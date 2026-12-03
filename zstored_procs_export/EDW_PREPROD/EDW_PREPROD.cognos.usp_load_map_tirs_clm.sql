-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_map_tirs_clm


CREATE PROCEDURE [cognos].[usp_load_map_tirs_clm]
AS
    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        
        BEGIN TRANSACTION; 

        INSERT  INTO EDW_PREPROD.cognos.map_tirs_clm
                ( claim_level ,
                  be_id ,
                  start_date ,
                  end_date ,
	                TIRS_LOB,
	                TIRS_LOB_NAME,
	                TIRS_LOB_CD,
	                ASSM_CEDED,
	                ASSM_CEDED_NAME,
	                ASSM_CEDED_FLG_CD,
	                CLM_CAT,
	                CLM_CAT_NAME,
	                CLM_CAT_CD,
	                CNTY,
	                CNTY_NAME,
	                CNTY_CD,
	                TIRS_CLM,
	                TIRS_CLM_NAME,
	                TIRS_CLM_CD,
	                DSP_TOT_AMT,
	                CEDNG_REF_NBR,
	                PLCY_LMT,
	                CRSS_REF_CLM_NBR,
	                CDNT_SHR_STLMT,
	                GRSS_STLMT_AMT,
	                BRKR_REF_NBR,
	                DSP_RES_AMT,
	                CITY,
	                OLD_CLM_NBR,
	                TRTY,
	                CLMT,
	                ZIP,
	                PTNL_REC_AMT,
	                TRIAL_YR,
	                REINSTMT_AMT,
	                INSRD,
	                PLNTF_AGE,
	                PAYEE,
	                LOC,
	                PARENT_CLM_NBR,
	                CLAIM_MASTER_ENTRY_DATE,
	                CLAIM_CREATE_ID,
	                LOSS_DESC_TEXT,
	                DIARY_FREQUENCY,
	                DIARY_EMPLOYEE_NAME,
	                DIARY_DUE_DATE_DT,
	                CLM_TXN,
	                CLM_TXN_NAME,
	                CLM_TXN_CD,
	                OFFST_TRANS_NBR,
	                SUN_EXPRT_FLG,
	                US_EXCH_RATE,
	                CRTD_ID,
	                CEDED_TRTY,
	                RECON_KEY,
	                LMT_EXCH_RATE,
	                TCH_ID,
	                SYS_SRC_TXT,
	                STT,
	                STT_NAME,
	                STT_CD,
	                CTRY,
	                CTRY_NAME,
	                CTRY_CODE,
	                RPRT_OFF,
	                RPRT_OFF_NAME,
	                RPRT_OFF_CD,
	                LIAB_ASSMNT,
	                LIAB_ASSMNT_NAME,
	                LIAB_ASSMNT_CD,
	                CLM_PLCY_TYP,
	                CLM_PLCY_TYP_NAME,
	                CLM_PLCY_TYP_CD,
	                TIRS_CLM_TYP,
	                TIRS_CLM_TYP_NAME,
	                TIRS_CLM_TYP_CD,
	                FNL_DSP,
	                FNL_DSP_NAME,
	                FNL_DSP_CD,
	                TIRS_CLM_STATUS,
	                TIRS_CLM_STATUS_CD_NAME,
	                TIRS_CLM_STATUS_CD,
	                CLM_NTR,
	                CLM_NTR_NAME,
	                CLM_NTR_CD,
	                INJR_TYP,
	                INJR_TYP_NAME,
	                INJR_TYP_CD,
	                LAST_MOD,
	                LAST_MOD_NAME,
	                LAST_MOD_CD,
	                RES_RSN,
	                RES_RSN_NAME,
	                RES_RSN_CD,
	                RES_STATUS,
	                RES_STATUS_NAME,
	                RES_STATUS_CD,
	                CLM_RES,
	                CLM_RES_NAME,
	                CLM_RES_CD,
	                RES_TYP,
	                RES_TYP_NAME,
	                RES_TYP_CD,
	                ALAE,
	                ALAE_NAME,
	                ALAE_CD,
	                EXMNR,
	                EXMNR_NAME,
	                EXMNR_CD
                  ,old_be_id ,
                  insert_datetime ,
                  source_key ,
                  hash_value
                )
                SELECT  claim_level ,
                        be_id ,
                        start_date ,
                        '9999-12-31' ,
	                      TIRS_LOB,
	                      TIRS_LOB_NAME,
	                      TIRS_LOB_CD,
	                      ASSM_CEDED,
	                      ASSM_CEDED_NAME,
	                      ASSM_CEDED_FLG_CD,
	                      CLM_CAT,
	                      CLM_CAT_NAME,
	                      CLM_CAT_CD,
	                      CNTY,
	                      CNTY_NAME,
	                      CNTY_CD,
	                      TIRS_CLM,
	                      TIRS_CLM_NAME,
	                      TIRS_CLM_CD,
	                      DSP_TOT_AMT,
	                      CEDNG_REF_NBR,
	                      PLCY_LMT,
	                      CRSS_REF_CLM_NBR,
	                      CDNT_SHR_STLMT,
	                      GRSS_STLMT_AMT,
	                      BRKR_REF_NBR,
	                      DSP_RES_AMT,
	                      CITY,
	                      OLD_CLM_NBR,
	                      TRTY,
	                      CLMT,
	                      ZIP,
	                      PTNL_REC_AMT,
	                      TRIAL_YR,
	                      REINSTMT_AMT,
	                      INSRD,
	                      PLNTF_AGE,
	                      PAYEE,
	                      LOC,
	                      PARENT_CLM_NBR,
	                      CLAIM_MASTER_ENTRY_DATE,
	                      CLAIM_CREATE_ID,
	                      LOSS_DESC_TEXT,
	                      DIARY_FREQUENCY,
	                      DIARY_EMPLOYEE_NAME,
	                      DIARY_DUE_DATE_DT,
	                      CLM_TXN,
	                      CLM_TXN_NAME,
	                      CLM_TXN_CD,
	                      OFFST_TRANS_NBR,
	                      SUN_EXPRT_FLG,
	                      US_EXCH_RATE,
	                      CRTD_ID,
	                      CEDED_TRTY,
	                      RECON_KEY,
	                      LMT_EXCH_RATE,
	                      TCH_ID,
	                      SYS_SRC_TXT,
	                      STT,
	                      STT_NAME,
	                      STT_CD,
	                      CTRY,
	                      CTRY_NAME,
	                      CTRY_CODE,
	                      RPRT_OFF,
	                      RPRT_OFF_NAME,
	                      RPRT_OFF_CD,
	                      LIAB_ASSMNT,
	                      LIAB_ASSMNT_NAME,
	                      LIAB_ASSMNT_CD,
	                      CLM_PLCY_TYP,
	                      CLM_PLCY_TYP_NAME,
	                      CLM_PLCY_TYP_CD,
	                      TIRS_CLM_TYP,
	                      TIRS_CLM_TYP_NAME,
	                      TIRS_CLM_TYP_CD,
	                      FNL_DSP,
	                      FNL_DSP_NAME,
	                      FNL_DSP_CD,
	                      TIRS_CLM_STATUS,
	                      TIRS_CLM_STATUS_CD_NAME,
	                      TIRS_CLM_STATUS_CD,
	                      CLM_NTR,
	                      CLM_NTR_NAME,
	                      CLM_NTR_CD,
	                      INJR_TYP,
	                      INJR_TYP_NAME,
	                      INJR_TYP_CD,
	                      LAST_MOD,
	                      LAST_MOD_NAME,
	                      LAST_MOD_CD,
	                      RES_RSN,
	                      RES_RSN_NAME,
	                      RES_RSN_CD,
	                      RES_STATUS,
	                      RES_STATUS_NAME,
	                      RES_STATUS_CD,
	                      CLM_RES,
	                      CLM_RES_NAME,
	                      CLM_RES_CD,
	                      RES_TYP,
	                      RES_TYP_NAME,
	                      RES_TYP_CD,
	                      ALAE,
	                      ALAE_NAME,
	                      ALAE_CD,
	                      EXMNR,
	                      EXMNR_NAME,
	                      EXMNR_CD
                        ,old_be_id ,
                        insert_datetime ,
                        source_key ,
                        hash_value
                FROM    (
        MERGE cognos.map_tirs_clm t
        USING
            ( SELECT    claim_level ,
                        BE_ID ,
                        START_DATE ,
                        END_DATE ,
	                      TIRS_LOB,
	                      TIRS_LOB_NAME,
	                      TIRS_LOB_CD,
	                      ASSM_CEDED,
	                      ASSM_CEDED_NAME,
	                      ASSM_CEDED_FLG_CD,
	                      CLM_CAT,
	                      CLM_CAT_NAME,
	                      CLM_CAT_CD,
	                      CNTY,
	                      CNTY_NAME,
	                      CNTY_CD,
	                      TIRS_CLM,
	                      TIRS_CLM_NAME,
	                      TIRS_CLM_CD,
	                      DSP_TOT_AMT,
	                      CEDNG_REF_NBR,
	                      PLCY_LMT,
	                      CRSS_REF_CLM_NBR,
	                      CDNT_SHR_STLMT,
	                      GRSS_STLMT_AMT,
	                      BRKR_REF_NBR,
	                      DSP_RES_AMT,
	                      CITY,
	                      OLD_CLM_NBR,
	                      TRTY,
	                      CLMT,
	                      ZIP,
	                      PTNL_REC_AMT,
	                      TRIAL_YR,
	                      REINSTMT_AMT,
	                      INSRD,
	                      PLNTF_AGE,
	                      PAYEE,
	                      LOC,
	                      PARENT_CLM_NBR,
	                      CLAIM_MASTER_ENTRY_DATE,
	                      CLAIM_CREATE_ID,
	                      LOSS_DESC_TEXT,
	                      DIARY_FREQUENCY,
	                      DIARY_EMPLOYEE_NAME,
	                      DIARY_DUE_DATE_DT,
	                      CLM_TXN,
	                      CLM_TXN_NAME,
	                      CLM_TXN_CD,
	                      OFFST_TRANS_NBR,
	                      SUN_EXPRT_FLG,
	                      US_EXCH_RATE,
	                      CRTD_ID,
	                      CEDED_TRTY,
	                      RECON_KEY,
	                      LMT_EXCH_RATE,
	                      TCH_ID,
	                      SYS_SRC_TXT,
	                      STT,
	                      STT_NAME,
	                      STT_CD,
	                      CTRY,
	                      CTRY_NAME,
	                      CTRY_CODE,
	                      RPRT_OFF,
	                      RPRT_OFF_NAME,
	                      RPRT_OFF_CD,
	                      LIAB_ASSMNT,
	                      LIAB_ASSMNT_NAME,
	                      LIAB_ASSMNT_CD,
	                      CLM_PLCY_TYP,
	                      CLM_PLCY_TYP_NAME,
	                      CLM_PLCY_TYP_CD,
	                      TIRS_CLM_TYP,
	                      TIRS_CLM_TYP_NAME,
	                      TIRS_CLM_TYP_CD,
	                      FNL_DSP,
	                      FNL_DSP_NAME,
	                      FNL_DSP_CD,
	                      TIRS_CLM_STATUS,
	                      TIRS_CLM_STATUS_CD_NAME,
	                      TIRS_CLM_STATUS_CD,
	                      CLM_NTR,
	                      CLM_NTR_NAME,
	                      CLM_NTR_CD,
	                      INJR_TYP,
	                      INJR_TYP_NAME,
	                      INJR_TYP_CD,
	                      LAST_MOD,
	                      LAST_MOD_NAME,
	                      LAST_MOD_CD,
	                      RES_RSN,
	                      RES_RSN_NAME,
	                      RES_RSN_CD,
	                      RES_STATUS,
	                      RES_STATUS_NAME,
	                      RES_STATUS_CD,
	                      CLM_RES,
	                      CLM_RES_NAME,
	                      CLM_RES_CD,
	                      RES_TYP,
	                      RES_TYP_NAME,
	                      RES_TYP_CD,
	                      ALAE,
	                      ALAE_NAME,
	                      ALAE_CD,
	                      EXMNR,
	                      EXMNR_NAME,
	                      EXMNR_CD
                        ,source_key ,
                        hash_value
              FROM      AW_STG.cognos.map_tirs_clm
            ) AS s
        ON	
			--t.source_key = @source_key
			--AND t.claim_level = @claim_level
            t.be_id COLLATE DATABASE_DEFAULT = s.be_id
            AND t.end_date = '9999-12-31'

        WHEN NOT MATCHED THEN
            INSERT ( claim_level ,
                     be_id ,
                     start_date ,
                     end_date ,
	                   TIRS_LOB,
	                   TIRS_LOB_NAME,
	                   TIRS_LOB_CD,
	                   ASSM_CEDED,
	                   ASSM_CEDED_NAME,
	                   ASSM_CEDED_FLG_CD,
	                   CLM_CAT,
	                   CLM_CAT_NAME,
	                   CLM_CAT_CD,
	                   CNTY,
	                   CNTY_NAME,
	                   CNTY_CD,
	                   TIRS_CLM,
	                   TIRS_CLM_NAME,
	                   TIRS_CLM_CD,
	                   DSP_TOT_AMT,
	                   CEDNG_REF_NBR,
	                   PLCY_LMT,
	                   CRSS_REF_CLM_NBR,
	                   CDNT_SHR_STLMT,
	                   GRSS_STLMT_AMT,
	                   BRKR_REF_NBR,
	                   DSP_RES_AMT,
	                   CITY,
	                   OLD_CLM_NBR,
	                   TRTY,
	                   CLMT,
	                   ZIP,
	                   PTNL_REC_AMT,
	                   TRIAL_YR,
	                   REINSTMT_AMT,
	                   INSRD,
	                   PLNTF_AGE,
	                   PAYEE,
	                   LOC,
	                   PARENT_CLM_NBR,
	                   CLAIM_MASTER_ENTRY_DATE,
	                   CLAIM_CREATE_ID,
	                   LOSS_DESC_TEXT,
	                   DIARY_FREQUENCY,
	                   DIARY_EMPLOYEE_NAME,
	                   DIARY_DUE_DATE_DT,
	                   CLM_TXN,
	                   CLM_TXN_NAME,
	                   CLM_TXN_CD,
	                   OFFST_TRANS_NBR,
	                   SUN_EXPRT_FLG,
	                   US_EXCH_RATE,
	                   CRTD_ID,
	                   CEDED_TRTY,
	                   RECON_KEY,
	                   LMT_EXCH_RATE,
	                   TCH_ID,
	                   SYS_SRC_TXT,
	                   STT,
	                   STT_NAME,
	                   STT_CD,
	                   CTRY,
	                   CTRY_NAME,
	                   CTRY_CODE,
	                   RPRT_OFF,
	                   RPRT_OFF_NAME,
	                   RPRT_OFF_CD,
	                   LIAB_ASSMNT,
	                   LIAB_ASSMNT_NAME,
	                   LIAB_ASSMNT_CD,
	                   CLM_PLCY_TYP,
	                   CLM_PLCY_TYP_NAME,
	                   CLM_PLCY_TYP_CD,
	                   TIRS_CLM_TYP,
	                   TIRS_CLM_TYP_NAME,
	                   TIRS_CLM_TYP_CD,
	                   FNL_DSP,
	                   FNL_DSP_NAME,
	                   FNL_DSP_CD,
	                   TIRS_CLM_STATUS,
	                   TIRS_CLM_STATUS_CD_NAME,
	                   TIRS_CLM_STATUS_CD,
	                   CLM_NTR,
	                   CLM_NTR_NAME,
	                   CLM_NTR_CD,
	                   INJR_TYP,
	                   INJR_TYP_NAME,
	                   INJR_TYP_CD,
	                   LAST_MOD,
	                   LAST_MOD_NAME,
	                   LAST_MOD_CD,
	                   RES_RSN,
	                   RES_RSN_NAME,
	                   RES_RSN_CD,
	                   RES_STATUS,
	                   RES_STATUS_NAME,
	                   RES_STATUS_CD,
	                   CLM_RES,
	                   CLM_RES_NAME,
	                   CLM_RES_CD,
	                   RES_TYP,
	                   RES_TYP_NAME,
	                   RES_TYP_CD,
	                   ALAE,
	                   ALAE_NAME,
	                   ALAE_CD,
	                   EXMNR,
	                   EXMNR_NAME,
	                   EXMNR_CD
                     ,old_be_id ,
                     source_key ,
                     hash_value
                   )
            VALUES ( s.claim_level ,
                     s.be_id ,
                     s.start_date ,
                     s.end_date ,
                     s.TIRS_LOB,
	                   s.TIRS_LOB_NAME,
	                   s.TIRS_LOB_CD,
	                   s.ASSM_CEDED,
	                   s.ASSM_CEDED_NAME,
	                   s.ASSM_CEDED_FLG_CD,
	                   s.CLM_CAT,
	                   s.CLM_CAT_NAME,
	                   s.CLM_CAT_CD,
	                   s.CNTY,
	                   s.CNTY_NAME,
	                   s.CNTY_CD,
	                   s.TIRS_CLM,
	                   s.TIRS_CLM_NAME,
	                   s.TIRS_CLM_CD,
	                   s.DSP_TOT_AMT,
	                   s.CEDNG_REF_NBR,
	                   s.PLCY_LMT,
	                   s.CRSS_REF_CLM_NBR,
	                   s.CDNT_SHR_STLMT,
	                   s.GRSS_STLMT_AMT,
	                   s.BRKR_REF_NBR,
	                   s.DSP_RES_AMT,
	                   s.CITY,
	                   s.OLD_CLM_NBR,
	                   s.TRTY,
	                   s.CLMT,
	                   s.ZIP,
	                   s.PTNL_REC_AMT,
	                   s.TRIAL_YR,
	                   s.REINSTMT_AMT,
	                   s.INSRD,
	                   s.PLNTF_AGE,
	                   s.PAYEE,
	                   s.LOC,
	                   s.PARENT_CLM_NBR,
	                   s.CLAIM_MASTER_ENTRY_DATE,
	                   s.CLAIM_CREATE_ID,
	                   s.LOSS_DESC_TEXT,
	                   s.DIARY_FREQUENCY,
	                   s.DIARY_EMPLOYEE_NAME,
	                   s.DIARY_DUE_DATE_DT,
	                   s.CLM_TXN,
	                   s.CLM_TXN_NAME,
	                   s.CLM_TXN_CD,
	                   s.OFFST_TRANS_NBR,
	                   s.SUN_EXPRT_FLG,
	                   s.US_EXCH_RATE,
	                   s.CRTD_ID,
	                   s.CEDED_TRTY,
	                   s.RECON_KEY,
	                   s.LMT_EXCH_RATE,
	                   s.TCH_ID,
	                   s.SYS_SRC_TXT,
	                   s.STT,
	                   s.STT_NAME,
	                   s.STT_CD,
	                   s.CTRY,
	                   s.CTRY_NAME,
	                   s.CTRY_CODE,
	                   s.RPRT_OFF,
	                   s.RPRT_OFF_NAME,
	                   s.RPRT_OFF_CD,
	                   s.LIAB_ASSMNT,
	                   s.LIAB_ASSMNT_NAME,
	                   s.LIAB_ASSMNT_CD,
	                   s.CLM_PLCY_TYP,
	                   s.CLM_PLCY_TYP_NAME,
	                   s.CLM_PLCY_TYP_CD,
	                   s.TIRS_CLM_TYP,
	                   s.TIRS_CLM_TYP_NAME,
	                   s.TIRS_CLM_TYP_CD,
	                   s.FNL_DSP,
	                   s.FNL_DSP_NAME,
	                   s.FNL_DSP_CD,
	                   s.TIRS_CLM_STATUS,
	                   s.TIRS_CLM_STATUS_CD_NAME,
	                   s.TIRS_CLM_STATUS_CD,
	                   s.CLM_NTR,
	                   s.CLM_NTR_NAME,
	                   s.CLM_NTR_CD,
	                   s.INJR_TYP,
	                   s.INJR_TYP_NAME,
	                   s.INJR_TYP_CD,
	                   s.LAST_MOD,
	                   s.LAST_MOD_NAME,
	                   s.LAST_MOD_CD,
	                   s.RES_RSN,
	                   s.RES_RSN_NAME,
	                   s.RES_RSN_CD,
	                   s.RES_STATUS,
	                   s.RES_STATUS_NAME,
	                   s.RES_STATUS_CD,
	                   s.CLM_RES,
	                   s.CLM_RES_NAME,
	                   s.CLM_RES_CD,
	                   s.RES_TYP,
	                   s.RES_TYP_NAME,
	                   s.RES_TYP_CD,
	                   s.ALAE,
	                   s.ALAE_NAME,
	                   s.ALAE_CD,
	                   s.EXMNR,
	                   s.EXMNR_NAME,
	                   s.EXMNR_CD
                     ,'P' + CAST(be_id AS varchar(10))  --  AS old_be_id,
                     ,s.source_key ,
                     s.hash_value
                   )
        WHEN MATCHED AND (t.hash_value != s.hash_value) THEN
            UPDATE SET
                    t.end_date = @vdt_process_start_datetime ,
                    t.modify_datetime = GETDATE() ,					
                    t.load_into_mtc = 0
        OUTPUT
            $Action Action_Out ,
            @vdt_process_start_datetime AS start_date ,
            Deleted.old_be_id ,
            GETDATE() AS insert_datetime ,
            s.claim_level ,
            s.be_id ,
            s.TIRS_LOB,
	          s.TIRS_LOB_NAME,
	          s.TIRS_LOB_CD,
	          s.ASSM_CEDED,
	          s.ASSM_CEDED_NAME,
	          s.ASSM_CEDED_FLG_CD,
	          s.CLM_CAT,
	          s.CLM_CAT_NAME,
	          s.CLM_CAT_CD,
	          s.CNTY,
	          s.CNTY_NAME,
	          s.CNTY_CD,
	          s.TIRS_CLM,
	          s.TIRS_CLM_NAME,
	          s.TIRS_CLM_CD,
	          s.DSP_TOT_AMT,
	          s.CEDNG_REF_NBR,
	          s.PLCY_LMT,
	          s.CRSS_REF_CLM_NBR,
	          s.CDNT_SHR_STLMT,
	          s.GRSS_STLMT_AMT,
	          s.BRKR_REF_NBR,
	          s.DSP_RES_AMT,
	          s.CITY,
	          s.OLD_CLM_NBR,
	          s.TRTY,
	          s.CLMT,
	          s.ZIP,
	          s.PTNL_REC_AMT,
	          s.TRIAL_YR,
	          s.REINSTMT_AMT,
	          s.INSRD,
	          s.PLNTF_AGE,
	          s.PAYEE,
	          s.LOC,
	          s.PARENT_CLM_NBR,
	          s.CLAIM_MASTER_ENTRY_DATE,
	          s.CLAIM_CREATE_ID,
	          s.LOSS_DESC_TEXT,
	          s.DIARY_FREQUENCY,
	          s.DIARY_EMPLOYEE_NAME,
	          s.DIARY_DUE_DATE_DT,
	          s.CLM_TXN,
	          s.CLM_TXN_NAME,
	          s.CLM_TXN_CD,
	          s.OFFST_TRANS_NBR,
	          s.SUN_EXPRT_FLG,
	          s.US_EXCH_RATE,
	          s.CRTD_ID,
	          s.CEDED_TRTY,
	          s.RECON_KEY,
	          s.LMT_EXCH_RATE,
	          s.TCH_ID,
	          s.SYS_SRC_TXT,
	          s.STT,
	          s.STT_NAME,
	          s.STT_CD,
	          s.CTRY,
	          s.CTRY_NAME,
	          s.CTRY_CODE,
	          s.RPRT_OFF,
	          s.RPRT_OFF_NAME,
	          s.RPRT_OFF_CD,
	          s.LIAB_ASSMNT,
	          s.LIAB_ASSMNT_NAME,
	          s.LIAB_ASSMNT_CD,
	          s.CLM_PLCY_TYP,
	          s.CLM_PLCY_TYP_NAME,
	          s.CLM_PLCY_TYP_CD,
	          s.TIRS_CLM_TYP,
	          s.TIRS_CLM_TYP_NAME,
	          s.TIRS_CLM_TYP_CD,
	          s.FNL_DSP,
	          s.FNL_DSP_NAME,
	          s.FNL_DSP_CD,
	          s.TIRS_CLM_STATUS,
	          s.TIRS_CLM_STATUS_CD_NAME,
	          s.TIRS_CLM_STATUS_CD,
	          s.CLM_NTR,
	          s.CLM_NTR_NAME,
	          s.CLM_NTR_CD,
	          s.INJR_TYP,
	          s.INJR_TYP_NAME,
	          s.INJR_TYP_CD,
	          s.LAST_MOD,
	          s.LAST_MOD_NAME,
	          s.LAST_MOD_CD,
	          s.RES_RSN,
	          s.RES_RSN_NAME,
	          s.RES_RSN_CD,
	          s.RES_STATUS,
	          s.RES_STATUS_NAME,
	          s.RES_STATUS_CD,
	          s.CLM_RES,
	          s.CLM_RES_NAME,
	          s.CLM_RES_CD,
	          s.RES_TYP,
	          s.RES_TYP_NAME,
	          s.RES_TYP_CD,
	          s.ALAE,
	          s.ALAE_NAME,
	          s.ALAE_CD,
	          s.EXMNR,
	          s.EXMNR_NAME,
	          s.EXMNR_CD
            ,s.source_key ,
            s.hash_value
			) AS MERGE_OUT
                WHERE   MERGE_OUT.Action_Out = 'UPDATE';

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 
		
    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

