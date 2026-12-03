-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_cntrct_sec


--SELECT * FROM EDW_PREPROD.cognos.att_cntrct_sec WHERE CNTRCT_SEC_NBR = 'P00025N201026'
--SELECT CNTRCT_SEC_NBR, BE_NAME, start_date, end_date, hash_value FROM EDW_PREPROD.cognos.att_cntrct_sec WHERE CNTRCT_SEC_NBR = 'P00025N201026'

--SELECT CNTRCT_SEC_NBR, CNTRCT_SEC_NAME, * FROM edw_staging.[dbo].TIRS_STG_CBE_ContractSection_LLYDS WHERE CNTRCT_SEC_NBR = 'P00025N201026'
/*
UPDATE edw_staging.[dbo].TIRS_STG_CBE_ContractSection_LLYDS
--SET CNTRCT_SEC_NAME = 'TEST2'  -- change name to test SCD2
SET CNTRCT_SEC_NAME = 'Unknown'  -- revert
WHERE CNTRCT_SEC_NBR = 'P00025N201026'
*/

CREATE PROCEDURE cognos.usp_load_att_cntrct_sec
AS
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

    DECLARE @v_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_data_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @v_object_name VARCHAR(50);

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY

            BEGIN TRANSACTION;

            DECLARE @vn_max_key INT,
                @v_batch_key INT = 0;

            SELECT @vn_max_key = ISNULL(MAX(be_id), 0)
            FROM cognos.att_cntrct_sec;

            INSERT INTO cognos.att_cntrct_sec
            (
                be_id,
                BE_NAME, 
                CNTRCT_SEC_NBR, 
                SECTION_REFERENCE, 
                CMN_PLCY_EXPR_MAX, 
                MAX_PLCY_LMT_CLM, 
                APP_LMT, 
                ACTL_SGN_LN_PCT, 
                STD_DEV, 
                RELCT_FCT, 
                REINSTMT_NBR_ALLWD, 
                REINSTMT_TIME_SUB_MIN_PCT, 
                REINSTMT_BRKR_PCT, 
                RPRT_FREQ_CD, 
                PREM_ADJ_DT, 
                SEC_PC_ADJ_FREQ, 
                NBR_SLIDES, 
                REINSTMT_PYBL_AS, 
                REINSTMT_PYBL_AMT, 
                SEC_LP_LOSS_RATIO_BGN_PCT, 
                SEC_LP_LOSS_RATIO_END, 
                SEC_LP_CC_TKBK_BGN_PCT, 
                SEC_XPL_DESC, 
                NBR_INSTL, 
                MIN_PREM, 
                GRSS_UP_PREM_PCT, 
                SEC_AGG_LMT_DESC, 
                SEC_AGG_LMT_AMT, 
                MIN_COMM_AT, 
                PREM_BASIS_SLDNG_COMM, 
                PREM_BASIS_SLDNG_EVERY, 
                PROVISIONAL_COMM_, 
                EXT_RPT_PRD_MONTH_MAX, 
                CMN_PLCY_INCEPT_MAX, 
                PREM_BASIS, 
                SLDG_SCLE_MAX_COMM, 
                DEFCT_ATTACH_PT, 
                PAYBACK, 
                RT_LN, 
                CEDNG_COMM_OVRRD_ORIG_PLS, 
                SEC_OCC_LMT_PCT_PREM, 
                FXD_RT_EXCH, 
                CO_INSR_FCT, 
                APPLY_LMT, 
                RT, 
                CAT_MOD_TYPE, 
                INIT_BASE_CURR, 
                CEDNG_COMM_OVRRD_OF, 
                CEDNG_COMM_SURVEY_FEE_PCT, 
                BRKRG_OF, 
                BRKRG_CURR, 
                NO_CLM_BONUS_PCT, 
                SEC_AGG_LMT_AMT_CENT_PCT, 
                SEC_OCC_LMT_DESC, 
                SEC_ANN_AGG_LMT_AMT, 
                SEC_ANN_AGG_AMT_CENT_PCT, 
                SEC_ANN_AGG_AWAC_AMT, 
                SEC_CUR_LOSS_CAP_LMT_DESC, 
                SEC_CUR_LOSS_CAP_LMT_PCT, 
                SEC_FRNCHS_MIN_AMT, 
                SEC_FRNCHS_MAX_AMT, 
                SEC_FRNCHS_EST_AMT, 
                SEC_WRRNT_RSK_PRG, 
                SEC_WRRNT_INDSTR_LOSS, 
                SEC_ANN_AGG_LMT_DESC, 
                SECTION_STATUS, 
                PLCY_RETRO_DT_AVG, 
                PREM_CLMS_PCT, 
                PREM_OCC_PCT, 
                MAX_PLCY_LMT_OCC, 
                EST_LOSS, 
                SEC_NAME, 
                SEC_INDXN_CLSE_TYP, 
                REINSTMT_FREE, 
                REINSTMT_PRO_RATA_TIME, 
                REINSTMT_PRO_RATA_AMT, 
                REINSTMT_PREM_PCT, 
                REINSTMT_ADDN_PREM_ID, 
                RPRT_FREQ_TXT, 
                ANN_RPTD_LOSS_RES, 
                RPRT_DAYS, 
                PREM_CURR, 
                SEC_PC_ADJ_FNL_DT, 
                REINSTMT_PYBL_PCT, 
                REINSTMT_EXTRA_COND, 
                SEC_LC_LOSS_RATIO_END_PCT, 
                SEC_COMM_PCT, 
                SEC_LC_EXCSS_RT_END_PCT, 
                SEC_LC_CC_TKBK_BEG_PCT, 
                SEC_XPL_OCC_LMT, 
                REM_DAYS, 
                PREM_WRRNT_DAYS, 
                CRDT_ATTACH_PT, 
                CEDNG_COMM_FLAT_PCT, 
                SEC_OCC_LMT_AMT_CENT_PCT, 
                ACCM_LMT, 
                TRTY_LMT_AMT, 
                ADJ_DT_FROM, 
                EXPCT_LOSS_RATIO, 
                CAT_MOD_VER, 
                CEDNG_COMM_OVRRD_PCT_OF, 
                CEDNG_COMM_PREM_TAX, 
                BRKRG_PCT, 
                SEC_AGG_LMT_PCT, 
                SEC_AGG_LMT_AWAC_AMT, 
                SEC_OCC_LMT_AMT, 
                SEC_OCC_LMT_PCT, 
                SEC_CUR_LOSS_CAP_LMT_PCTP, 
                SEC_CUR_LOSS_AMT_CENT_PCT, 
                SEC_CUR_LOSS_AWAC_AMT, 
                SEC_XPL_PCT, 
                SEC_XPL_ANN_AGG, 
                SEC_ECO_DESC, 
                SEC_ECO_PCT, 
                SEC_ECO_ANN_AGG, 
                SEC_INDXN_CLSE_INDX, 
                SEC_INDXN_CLSE_DT, 
                SEC_INDXN_CLSE_INDX_NM, 
                SEC_INDXN_CLSE_CURR, 
                CNTRCT_SEC_TYPE, 
                SUNST, 
                SUNST_MO, 
                SUBJECT_PREMIUM__, 
                MAX_PLCY_LMT_AMT, 
                PLCY_LEN_MAX, 
                PLCY_LEN_AVG, 
                LIMIT_CURR_CD, 
                LIMIT_CURR_NM, 
                SEC_PC_ADJ_FRST_DT, 
                MIN_COMM, 
                SEC_PROFIT_COMM_TYPE, 
                SEC_LC_LOSS_RATIO_BGN_PCT, 
                SEC_LC_EXCSS_RT_BGN_PCT, 
                SEC_MGMT_EXPNS_AFTR, 
                SEC_MGMT_BASE, 
                DEPOSIT_PREMIUM, 
                CNFRM_DAYS, 
                SUB_PREM_TYPE, 
                EXT_RPT_PRD_MONTH_AVG, 
                RTN_AMT, 
                AWAC_LMT_AMT, 
                ADJ_DT_TO, 
                EXPCT_MRGN, 
                SEC_OCC_LMT_AWAC_AMT, 
                CEDNG_COMM_OVRRD_NOT_EXCD, 
                NO_CLAIM_BONUS_DATE, 
                SEC_AGG_LMT_PCT_PREM, 
                SEC_ANN_AGG_LMT_PCT, 
                SEC_ANN_AGG_LMT_PCT_PREM, 
                SEC_CUR_LOSS_CAP_LMT_AMT, 
                SEC_ECO_OCC_LMT, 
                SEC_INDXN_CLSE_MRGN, 
                TRTY_TYP, 
                PLCY_RETRO_DT_MAX, 
                source_key, 
                start_date, 
                insert_batch_key, 
                --update_mc, 
                hash_value, 
                old_be_id
            )
            SELECT be_id,
                BE_NAME, 
                CNTRCT_SEC_NBR, 
                SECTION_REFERENCE, 
                CMN_PLCY_EXPR_MAX, 
                MAX_PLCY_LMT_CLM, 
                APP_LMT, 
                ACTL_SGN_LN_PCT, 
                STD_DEV, 
                RELCT_FCT, 
                REINSTMT_NBR_ALLWD, 
                REINSTMT_TIME_SUB_MIN_PCT, 
                REINSTMT_BRKR_PCT, 
                RPRT_FREQ_CD, 
                PREM_ADJ_DT, 
                SEC_PC_ADJ_FREQ, 
                NBR_SLIDES, 
                REINSTMT_PYBL_AS, 
                REINSTMT_PYBL_AMT, 
                SEC_LP_LOSS_RATIO_BGN_PCT, 
                SEC_LP_LOSS_RATIO_END, 
                SEC_LP_CC_TKBK_BGN_PCT, 
                SEC_XPL_DESC, 
                NBR_INSTL, 
                MIN_PREM, 
                GRSS_UP_PREM_PCT, 
                SEC_AGG_LMT_DESC, 
                SEC_AGG_LMT_AMT, 
                MIN_COMM_AT, 
                PREM_BASIS_SLDNG_COMM, 
                PREM_BASIS_SLDNG_EVERY, 
                PROVISIONAL_COMM_, 
                EXT_RPT_PRD_MONTH_MAX, 
                CMN_PLCY_INCEPT_MAX, 
                PREM_BASIS, 
                SLDG_SCLE_MAX_COMM, 
                DEFCT_ATTACH_PT, 
                PAYBACK, 
                RT_LN, 
                CEDNG_COMM_OVRRD_ORIG_PLS, 
                SEC_OCC_LMT_PCT_PREM, 
                FXD_RT_EXCH, 
                CO_INSR_FCT, 
                APPLY_LMT, 
                RT, 
                CAT_MOD_TYPE, 
                INIT_BASE_CURR, 
                CEDNG_COMM_OVRRD_OF, 
                CEDNG_COMM_SURVEY_FEE_PCT, 
                BRKRG_OF, 
                BRKRG_CURR, 
                NO_CLM_BONUS_PCT, 
                SEC_AGG_LMT_AMT_CENT_PCT, 
                SEC_OCC_LMT_DESC, 
                SEC_ANN_AGG_LMT_AMT, 
                SEC_ANN_AGG_AMT_CENT_PCT, 
                SEC_ANN_AGG_AWAC_AMT, 
                SEC_CUR_LOSS_CAP_LMT_DESC, 
                SEC_CUR_LOSS_CAP_LMT_PCT, 
                SEC_FRNCHS_MIN_AMT, 
                SEC_FRNCHS_MAX_AMT, 
                SEC_FRNCHS_EST_AMT, 
                SEC_WRRNT_RSK_PRG, 
                SEC_WRRNT_INDSTR_LOSS, 
                SEC_ANN_AGG_LMT_DESC, 
                SECTION_STATUS, 
                PLCY_RETRO_DT_AVG, 
                PREM_CLMS_PCT, 
                PREM_OCC_PCT, 
                MAX_PLCY_LMT_OCC, 
                EST_LOSS, 
                SEC_NAME, 
                SEC_INDXN_CLSE_TYP, 
                REINSTMT_FREE, 
                REINSTMT_PRO_RATA_TIME, 
                REINSTMT_PRO_RATA_AMT, 
                REINSTMT_PREM_PCT, 
                REINSTMT_ADDN_PREM_ID, 
                RPRT_FREQ_TXT, 
                ANN_RPTD_LOSS_RES, 
                RPRT_DAYS, 
                PREM_CURR, 
                SEC_PC_ADJ_FNL_DT, 
                REINSTMT_PYBL_PCT, 
                REINSTMT_EXTRA_COND, 
                SEC_LC_LOSS_RATIO_END_PCT, 
                SEC_COMM_PCT, 
                SEC_LC_EXCSS_RT_END_PCT, 
                SEC_LC_CC_TKBK_BEG_PCT, 
                SEC_XPL_OCC_LMT, 
                REM_DAYS, 
                PREM_WRRNT_DAYS, 
                CRDT_ATTACH_PT, 
                CEDNG_COMM_FLAT_PCT, 
                SEC_OCC_LMT_AMT_CENT_PCT, 
                ACCM_LMT, 
                TRTY_LMT_AMT, 
                ADJ_DT_FROM, 
                EXPCT_LOSS_RATIO, 
                CAT_MOD_VER, 
                CEDNG_COMM_OVRRD_PCT_OF, 
                CEDNG_COMM_PREM_TAX, 
                BRKRG_PCT, 
                SEC_AGG_LMT_PCT, 
                SEC_AGG_LMT_AWAC_AMT, 
                SEC_OCC_LMT_AMT, 
                SEC_OCC_LMT_PCT, 
                SEC_CUR_LOSS_CAP_LMT_PCTP, 
                SEC_CUR_LOSS_AMT_CENT_PCT, 
                SEC_CUR_LOSS_AWAC_AMT, 
                SEC_XPL_PCT, 
                SEC_XPL_ANN_AGG, 
                SEC_ECO_DESC, 
                SEC_ECO_PCT, 
                SEC_ECO_ANN_AGG, 
                SEC_INDXN_CLSE_INDX, 
                SEC_INDXN_CLSE_DT, 
                SEC_INDXN_CLSE_INDX_NM, 
                SEC_INDXN_CLSE_CURR, 
                CNTRCT_SEC_TYPE, 
                SUNST, 
                SUNST_MO, 
                SUBJECT_PREMIUM__, 
                MAX_PLCY_LMT_AMT, 
                PLCY_LEN_MAX, 
                PLCY_LEN_AVG, 
                LIMIT_CURR_CD, 
                LIMIT_CURR_NM, 
                SEC_PC_ADJ_FRST_DT, 
                MIN_COMM, 
                SEC_PROFIT_COMM_TYPE, 
                SEC_LC_LOSS_RATIO_BGN_PCT, 
                SEC_LC_EXCSS_RT_BGN_PCT, 
                SEC_MGMT_EXPNS_AFTR, 
                SEC_MGMT_BASE, 
                DEPOSIT_PREMIUM, 
                CNFRM_DAYS, 
                SUB_PREM_TYPE, 
                EXT_RPT_PRD_MONTH_AVG, 
                RTN_AMT, 
                AWAC_LMT_AMT, 
                ADJ_DT_TO, 
                EXPCT_MRGN, 
                SEC_OCC_LMT_AWAC_AMT, 
                CEDNG_COMM_OVRRD_NOT_EXCD, 
                NO_CLAIM_BONUS_DATE, 
                SEC_AGG_LMT_PCT_PREM, 
                SEC_ANN_AGG_LMT_PCT, 
                SEC_ANN_AGG_LMT_PCT_PREM, 
                SEC_CUR_LOSS_CAP_LMT_AMT, 
                SEC_ECO_OCC_LMT, 
                SEC_INDXN_CLSE_MRGN, 
                TRTY_TYP, 
                PLCY_RETRO_DT_MAX, 
                source_key, 
                end_date, 
                modify_batch_key, 
                --update_mc, 
                hash_value, 
                old_be_id
            FROM(MERGE cognos.att_cntrct_sec CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    BE_NAME, 
                    CNTRCT_SEC_NBR, 
                    SECTION_REFERENCE, 
                    CMN_PLCY_EXPR_MAX, 
                    MAX_PLCY_LMT_CLM, 
                    APP_LMT, 
                    ACTL_SGN_LN_PCT, 
                    STD_DEV, 
                    RELCT_FCT, 
                    REINSTMT_NBR_ALLWD, 
                    REINSTMT_TIME_SUB_MIN_PCT, 
                    REINSTMT_BRKR_PCT, 
                    RPRT_FREQ_CD, 
                    PREM_ADJ_DT, 
                    SEC_PC_ADJ_FREQ, 
                    NBR_SLIDES, 
                    REINSTMT_PYBL_AS, 
                    REINSTMT_PYBL_AMT, 
                    SEC_LP_LOSS_RATIO_BGN_PCT, 
                    SEC_LP_LOSS_RATIO_END, 
                    SEC_LP_CC_TKBK_BGN_PCT, 
                    SEC_XPL_DESC, 
                    NBR_INSTL, 
                    MIN_PREM, 
                    GRSS_UP_PREM_PCT, 
                    SEC_AGG_LMT_DESC, 
                    SEC_AGG_LMT_AMT, 
                    MIN_COMM_AT, 
                    PREM_BASIS_SLDNG_COMM, 
                    PREM_BASIS_SLDNG_EVERY, 
                    PROVISIONAL_COMM_, 
                    EXT_RPT_PRD_MONTH_MAX, 
                    CMN_PLCY_INCEPT_MAX, 
                    PREM_BASIS, 
                    SLDG_SCLE_MAX_COMM, 
                    DEFCT_ATTACH_PT, 
                    PAYBACK, 
                    RT_LN, 
                    CEDNG_COMM_OVRRD_ORIG_PLS, 
                    SEC_OCC_LMT_PCT_PREM, 
                    FXD_RT_EXCH, 
                    CO_INSR_FCT, 
                    APPLY_LMT, 
                    RT, 
                    CAT_MOD_TYPE, 
                    INIT_BASE_CURR, 
                    CEDNG_COMM_OVRRD_OF, 
                    CEDNG_COMM_SURVEY_FEE_PCT, 
                    BRKRG_OF, 
                    BRKRG_CURR, 
                    NO_CLM_BONUS_PCT, 
                    SEC_AGG_LMT_AMT_CENT_PCT, 
                    SEC_OCC_LMT_DESC, 
                    SEC_ANN_AGG_LMT_AMT, 
                    SEC_ANN_AGG_AMT_CENT_PCT, 
                    SEC_ANN_AGG_AWAC_AMT, 
                    SEC_CUR_LOSS_CAP_LMT_DESC, 
                    SEC_CUR_LOSS_CAP_LMT_PCT, 
                    SEC_FRNCHS_MIN_AMT, 
                    SEC_FRNCHS_MAX_AMT, 
                    SEC_FRNCHS_EST_AMT, 
                    SEC_WRRNT_RSK_PRG, 
                    SEC_WRRNT_INDSTR_LOSS, 
                    SEC_ANN_AGG_LMT_DESC, 
                    SECTION_STATUS, 
                    PLCY_RETRO_DT_AVG, 
                    PREM_CLMS_PCT, 
                    PREM_OCC_PCT, 
                    MAX_PLCY_LMT_OCC, 
                    EST_LOSS, 
                    SEC_NAME, 
                    SEC_INDXN_CLSE_TYP, 
                    REINSTMT_FREE, 
                    REINSTMT_PRO_RATA_TIME, 
                    REINSTMT_PRO_RATA_AMT, 
                    REINSTMT_PREM_PCT, 
                    REINSTMT_ADDN_PREM_ID, 
                    RPRT_FREQ_TXT, 
                    ANN_RPTD_LOSS_RES, 
                    RPRT_DAYS, 
                    PREM_CURR, 
                    SEC_PC_ADJ_FNL_DT, 
                    REINSTMT_PYBL_PCT, 
                    REINSTMT_EXTRA_COND, 
                    SEC_LC_LOSS_RATIO_END_PCT, 
                    SEC_COMM_PCT, 
                    SEC_LC_EXCSS_RT_END_PCT, 
                    SEC_LC_CC_TKBK_BEG_PCT, 
                    SEC_XPL_OCC_LMT, 
                    REM_DAYS, 
                    PREM_WRRNT_DAYS, 
                    CRDT_ATTACH_PT, 
                    CEDNG_COMM_FLAT_PCT, 
                    SEC_OCC_LMT_AMT_CENT_PCT, 
                    ACCM_LMT, 
                    TRTY_LMT_AMT, 
                    ADJ_DT_FROM, 
                    EXPCT_LOSS_RATIO, 
                    CAT_MOD_VER, 
                    CEDNG_COMM_OVRRD_PCT_OF, 
                    CEDNG_COMM_PREM_TAX, 
                    BRKRG_PCT, 
                    SEC_AGG_LMT_PCT, 
                    SEC_AGG_LMT_AWAC_AMT, 
                    SEC_OCC_LMT_AMT, 
                    SEC_OCC_LMT_PCT, 
                    SEC_CUR_LOSS_CAP_LMT_PCTP, 
                    SEC_CUR_LOSS_AMT_CENT_PCT, 
                    SEC_CUR_LOSS_AWAC_AMT, 
                    SEC_XPL_PCT, 
                    SEC_XPL_ANN_AGG, 
                    SEC_ECO_DESC, 
                    SEC_ECO_PCT, 
                    SEC_ECO_ANN_AGG, 
                    SEC_INDXN_CLSE_INDX, 
                    SEC_INDXN_CLSE_DT, 
                    SEC_INDXN_CLSE_INDX_NM, 
                    SEC_INDXN_CLSE_CURR, 
                    CNTRCT_SEC_TYPE, 
                    SUNST, 
                    SUNST_MO, 
                    SUBJECT_PREMIUM__, 
                    MAX_PLCY_LMT_AMT, 
                    PLCY_LEN_MAX, 
                    PLCY_LEN_AVG, 
                    LIMIT_CURR_CD, 
                    LIMIT_CURR_NM, 
                    SEC_PC_ADJ_FRST_DT, 
                    MIN_COMM, 
                    SEC_PROFIT_COMM_TYPE, 
                    SEC_LC_LOSS_RATIO_BGN_PCT, 
                    SEC_LC_EXCSS_RT_BGN_PCT, 
                    SEC_MGMT_EXPNS_AFTR, 
                    SEC_MGMT_BASE, 
                    DEPOSIT_PREMIUM, 
                    CNFRM_DAYS, 
                    SUB_PREM_TYPE, 
                    EXT_RPT_PRD_MONTH_AVG, 
                    RTN_AMT, 
                    AWAC_LMT_AMT, 
                    ADJ_DT_TO, 
                    EXPCT_MRGN, 
                    SEC_OCC_LMT_AWAC_AMT, 
                    CEDNG_COMM_OVRRD_NOT_EXCD, 
                    NO_CLAIM_BONUS_DATE, 
                    SEC_AGG_LMT_PCT_PREM, 
                    SEC_ANN_AGG_LMT_PCT, 
                    SEC_ANN_AGG_LMT_PCT_PREM, 
                    SEC_CUR_LOSS_CAP_LMT_AMT, 
                    SEC_ECO_OCC_LMT, 
                    SEC_INDXN_CLSE_MRGN, 
                    TRTY_TYP, 
                    PLCY_RETRO_DT_MAX, 
                    hash_value,
                    source_key
                FROM AW_STG.cognos.stage_att_cntrct_sec
				WHERE be_cd IS NOT null
            ) CS
                ON
                (
                    CM.CNTRCT_SEC_NBR = CS.be_cd
                    AND CM.source_key = CS.source_key
                )
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        --be_cd,
                        be_name,
                        CNTRCT_SEC_NBR, 
                        SECTION_REFERENCE, 
                        CMN_PLCY_EXPR_MAX, 
                        MAX_PLCY_LMT_CLM, 
                        APP_LMT, 
                        ACTL_SGN_LN_PCT, 
                        STD_DEV, 
                        RELCT_FCT, 
                        REINSTMT_NBR_ALLWD, 
                        REINSTMT_TIME_SUB_MIN_PCT, 
                        REINSTMT_BRKR_PCT, 
                        RPRT_FREQ_CD, 
                        PREM_ADJ_DT, 
                        SEC_PC_ADJ_FREQ, 
                        NBR_SLIDES, 
                        REINSTMT_PYBL_AS, 
                        REINSTMT_PYBL_AMT, 
                        SEC_LP_LOSS_RATIO_BGN_PCT, 
                        SEC_LP_LOSS_RATIO_END, 
                        SEC_LP_CC_TKBK_BGN_PCT, 
                        SEC_XPL_DESC, 
                        NBR_INSTL, 
                        MIN_PREM, 
                        GRSS_UP_PREM_PCT, 
                        SEC_AGG_LMT_DESC, 
                        SEC_AGG_LMT_AMT, 
                        MIN_COMM_AT, 
                        PREM_BASIS_SLDNG_COMM, 
                        PREM_BASIS_SLDNG_EVERY, 
                        PROVISIONAL_COMM_, 
                        EXT_RPT_PRD_MONTH_MAX, 
                        CMN_PLCY_INCEPT_MAX, 
                        PREM_BASIS, 
                        SLDG_SCLE_MAX_COMM, 
                        DEFCT_ATTACH_PT, 
                        PAYBACK, 
                        RT_LN, 
                        CEDNG_COMM_OVRRD_ORIG_PLS, 
                        SEC_OCC_LMT_PCT_PREM, 
                        FXD_RT_EXCH, 
                        CO_INSR_FCT, 
                        APPLY_LMT, 
                        RT, 
                        CAT_MOD_TYPE, 
                        INIT_BASE_CURR, 
                        CEDNG_COMM_OVRRD_OF, 
                        CEDNG_COMM_SURVEY_FEE_PCT, 
                        BRKRG_OF, 
                        BRKRG_CURR, 
                        NO_CLM_BONUS_PCT, 
                        SEC_AGG_LMT_AMT_CENT_PCT, 
                        SEC_OCC_LMT_DESC, 
                        SEC_ANN_AGG_LMT_AMT, 
                        SEC_ANN_AGG_AMT_CENT_PCT, 
                        SEC_ANN_AGG_AWAC_AMT, 
                        SEC_CUR_LOSS_CAP_LMT_DESC, 
                        SEC_CUR_LOSS_CAP_LMT_PCT, 
                        SEC_FRNCHS_MIN_AMT, 
                        SEC_FRNCHS_MAX_AMT, 
                        SEC_FRNCHS_EST_AMT, 
                        SEC_WRRNT_RSK_PRG, 
                        SEC_WRRNT_INDSTR_LOSS, 
                        SEC_ANN_AGG_LMT_DESC, 
                        SECTION_STATUS, 
                        PLCY_RETRO_DT_AVG, 
                        PREM_CLMS_PCT, 
                        PREM_OCC_PCT, 
                        MAX_PLCY_LMT_OCC, 
                        EST_LOSS, 
                        SEC_NAME, 
                        SEC_INDXN_CLSE_TYP, 
                        REINSTMT_FREE, 
                        REINSTMT_PRO_RATA_TIME, 
                        REINSTMT_PRO_RATA_AMT, 
                        REINSTMT_PREM_PCT, 
                        REINSTMT_ADDN_PREM_ID, 
                        RPRT_FREQ_TXT, 
                        ANN_RPTD_LOSS_RES, 
                        RPRT_DAYS, 
                        PREM_CURR, 
                        SEC_PC_ADJ_FNL_DT, 
                        REINSTMT_PYBL_PCT, 
                        REINSTMT_EXTRA_COND, 
                        SEC_LC_LOSS_RATIO_END_PCT, 
                        SEC_COMM_PCT, 
                        SEC_LC_EXCSS_RT_END_PCT, 
                        SEC_LC_CC_TKBK_BEG_PCT, 
                        SEC_XPL_OCC_LMT, 
                        REM_DAYS, 
                        PREM_WRRNT_DAYS, 
                        CRDT_ATTACH_PT, 
                        CEDNG_COMM_FLAT_PCT, 
                        SEC_OCC_LMT_AMT_CENT_PCT, 
                        ACCM_LMT, 
                        TRTY_LMT_AMT, 
                        ADJ_DT_FROM, 
                        EXPCT_LOSS_RATIO, 
                        CAT_MOD_VER, 
                        CEDNG_COMM_OVRRD_PCT_OF, 
                        CEDNG_COMM_PREM_TAX, 
                        BRKRG_PCT, 
                        SEC_AGG_LMT_PCT, 
                        SEC_AGG_LMT_AWAC_AMT, 
                        SEC_OCC_LMT_AMT, 
                        SEC_OCC_LMT_PCT, 
                        SEC_CUR_LOSS_CAP_LMT_PCTP, 
                        SEC_CUR_LOSS_AMT_CENT_PCT, 
                        SEC_CUR_LOSS_AWAC_AMT, 
                        SEC_XPL_PCT, 
                        SEC_XPL_ANN_AGG, 
                        SEC_ECO_DESC, 
                        SEC_ECO_PCT, 
                        SEC_ECO_ANN_AGG, 
                        SEC_INDXN_CLSE_INDX, 
                        SEC_INDXN_CLSE_DT, 
                        SEC_INDXN_CLSE_INDX_NM, 
                        SEC_INDXN_CLSE_CURR, 
                        CNTRCT_SEC_TYPE, 
                        SUNST, 
                        SUNST_MO, 
                        SUBJECT_PREMIUM__, 
                        MAX_PLCY_LMT_AMT, 
                        PLCY_LEN_MAX, 
                        PLCY_LEN_AVG, 
                        LIMIT_CURR_CD, 
                        LIMIT_CURR_NM, 
                        SEC_PC_ADJ_FRST_DT, 
                        MIN_COMM, 
                        SEC_PROFIT_COMM_TYPE, 
                        SEC_LC_LOSS_RATIO_BGN_PCT, 
                        SEC_LC_EXCSS_RT_BGN_PCT, 
                        SEC_MGMT_EXPNS_AFTR, 
                        SEC_MGMT_BASE, 
                        DEPOSIT_PREMIUM, 
                        CNFRM_DAYS, 
                        SUB_PREM_TYPE, 
                        EXT_RPT_PRD_MONTH_AVG, 
                        RTN_AMT, 
                        AWAC_LMT_AMT, 
                        ADJ_DT_TO, 
                        EXPCT_MRGN, 
                        SEC_OCC_LMT_AWAC_AMT, 
                        CEDNG_COMM_OVRRD_NOT_EXCD, 
                        NO_CLAIM_BONUS_DATE, 
                        SEC_AGG_LMT_PCT_PREM, 
                        SEC_ANN_AGG_LMT_PCT, 
                        SEC_ANN_AGG_LMT_PCT_PREM, 
                        SEC_CUR_LOSS_CAP_LMT_AMT, 
                        SEC_ECO_OCC_LMT, 
                        SEC_INDXN_CLSE_MRGN, 
                        TRTY_TYP, 
                        PLCY_RETRO_DT_MAX, 
                        insert_batch_key,
                        hash_value,
                        source_key
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        --CS.be_cd,
                        CS.BE_NAME,
                        CS.CNTRCT_SEC_NBR, 
                        CS.SECTION_REFERENCE, 
                        CS.CMN_PLCY_EXPR_MAX, 
                        CS.MAX_PLCY_LMT_CLM, 
                        CS.APP_LMT, 
                        CS.ACTL_SGN_LN_PCT, 
                        CS.STD_DEV, 
                        CS.RELCT_FCT, 
                        CS.REINSTMT_NBR_ALLWD, 
                        CS.REINSTMT_TIME_SUB_MIN_PCT, 
                        CS.REINSTMT_BRKR_PCT, 
                        CS.RPRT_FREQ_CD, 
                        CS.PREM_ADJ_DT, 
                        CS.SEC_PC_ADJ_FREQ, 
                        CS.NBR_SLIDES, 
                        CS.REINSTMT_PYBL_AS, 
                        CS.REINSTMT_PYBL_AMT, 
                        CS.SEC_LP_LOSS_RATIO_BGN_PCT, 
                        CS.SEC_LP_LOSS_RATIO_END, 
                        CS.SEC_LP_CC_TKBK_BGN_PCT, 
                        CS.SEC_XPL_DESC, 
                        CS.NBR_INSTL, 
                        CS.MIN_PREM, 
                        CS.GRSS_UP_PREM_PCT, 
                        CS.SEC_AGG_LMT_DESC, 
                        CS.SEC_AGG_LMT_AMT, 
                        CS.MIN_COMM_AT, 
                        CS.PREM_BASIS_SLDNG_COMM, 
                        CS.PREM_BASIS_SLDNG_EVERY, 
                        CS.PROVISIONAL_COMM_, 
                        CS.EXT_RPT_PRD_MONTH_MAX, 
                        CS.CMN_PLCY_INCEPT_MAX, 
                        CS.PREM_BASIS, 
                        CS.SLDG_SCLE_MAX_COMM, 
                        CS.DEFCT_ATTACH_PT, 
                        CS.PAYBACK, 
                        CS.RT_LN, 
                        CS.CEDNG_COMM_OVRRD_ORIG_PLS, 
                        CS.SEC_OCC_LMT_PCT_PREM, 
                        CS.FXD_RT_EXCH, 
                        CS.CO_INSR_FCT, 
                        CS.APPLY_LMT, 
                        CS.RT, 
                        CS.CAT_MOD_TYPE, 
                        CS.INIT_BASE_CURR, 
                        CS.CEDNG_COMM_OVRRD_OF, 
                        CS.CEDNG_COMM_SURVEY_FEE_PCT, 
                        CS.BRKRG_OF, 
                        CS.BRKRG_CURR, 
                        CS.NO_CLM_BONUS_PCT, 
                        CS.SEC_AGG_LMT_AMT_CENT_PCT, 
                        CS.SEC_OCC_LMT_DESC, 
                        CS.SEC_ANN_AGG_LMT_AMT, 
                        CS.SEC_ANN_AGG_AMT_CENT_PCT, 
                        CS.SEC_ANN_AGG_AWAC_AMT, 
                        CS.SEC_CUR_LOSS_CAP_LMT_DESC, 
                        CS.SEC_CUR_LOSS_CAP_LMT_PCT, 
                        CS.SEC_FRNCHS_MIN_AMT, 
                        CS.SEC_FRNCHS_MAX_AMT, 
                        CS.SEC_FRNCHS_EST_AMT, 
                        CS.SEC_WRRNT_RSK_PRG, 
                        CS.SEC_WRRNT_INDSTR_LOSS, 
                        CS.SEC_ANN_AGG_LMT_DESC, 
                        CS.SECTION_STATUS, 
                        CS.PLCY_RETRO_DT_AVG, 
                        CS.PREM_CLMS_PCT, 
                        CS.PREM_OCC_PCT, 
                        CS.MAX_PLCY_LMT_OCC, 
                        CS.EST_LOSS, 
                        CS.SEC_NAME, 
                        CS.SEC_INDXN_CLSE_TYP, 
                        CS.REINSTMT_FREE, 
                        CS.REINSTMT_PRO_RATA_TIME, 
                        CS.REINSTMT_PRO_RATA_AMT, 
                        CS.REINSTMT_PREM_PCT, 
                        CS.REINSTMT_ADDN_PREM_ID, 
                        CS.RPRT_FREQ_TXT, 
                        CS.ANN_RPTD_LOSS_RES, 
                        CS.RPRT_DAYS, 
                        CS.PREM_CURR, 
                        CS.SEC_PC_ADJ_FNL_DT, 
                        CS.REINSTMT_PYBL_PCT, 
                        CS.REINSTMT_EXTRA_COND, 
                        CS.SEC_LC_LOSS_RATIO_END_PCT, 
                        CS.SEC_COMM_PCT, 
                        CS.SEC_LC_EXCSS_RT_END_PCT, 
                        CS.SEC_LC_CC_TKBK_BEG_PCT, 
                        CS.SEC_XPL_OCC_LMT, 
                        CS.REM_DAYS, 
                        CS.PREM_WRRNT_DAYS, 
                        CS.CRDT_ATTACH_PT, 
                        CS.CEDNG_COMM_FLAT_PCT, 
                        CS.SEC_OCC_LMT_AMT_CENT_PCT, 
                        CS.ACCM_LMT, 
                        CS.TRTY_LMT_AMT, 
                        CS.ADJ_DT_FROM, 
                        CS.EXPCT_LOSS_RATIO, 
                        CS.CAT_MOD_VER, 
                        CS.CEDNG_COMM_OVRRD_PCT_OF, 
                        CS.CEDNG_COMM_PREM_TAX, 
                        CS.BRKRG_PCT, 
                        CS.SEC_AGG_LMT_PCT, 
                        CS.SEC_AGG_LMT_AWAC_AMT, 
                        CS.SEC_OCC_LMT_AMT, 
                        CS.SEC_OCC_LMT_PCT, 
                        CS.SEC_CUR_LOSS_CAP_LMT_PCTP, 
                        CS.SEC_CUR_LOSS_AMT_CENT_PCT, 
                        CS.SEC_CUR_LOSS_AWAC_AMT, 
                        CS.SEC_XPL_PCT, 
                        CS.SEC_XPL_ANN_AGG, 
                        CS.SEC_ECO_DESC, 
                        CS.SEC_ECO_PCT, 
                        CS.SEC_ECO_ANN_AGG, 
                        CS.SEC_INDXN_CLSE_INDX, 
                        CS.SEC_INDXN_CLSE_DT, 
                        CS.SEC_INDXN_CLSE_INDX_NM, 
                        CS.SEC_INDXN_CLSE_CURR, 
                        CS.CNTRCT_SEC_TYPE, 
                        CS.SUNST, 
                        CS.SUNST_MO, 
                        CS.SUBJECT_PREMIUM__, 
                        CS.MAX_PLCY_LMT_AMT, 
                        CS.PLCY_LEN_MAX, 
                        CS.PLCY_LEN_AVG, 
                        CS.LIMIT_CURR_CD, 
                        CS.LIMIT_CURR_NM, 
                        CS.SEC_PC_ADJ_FRST_DT, 
                        CS.MIN_COMM, 
                        CS.SEC_PROFIT_COMM_TYPE, 
                        CS.SEC_LC_LOSS_RATIO_BGN_PCT, 
                        CS.SEC_LC_EXCSS_RT_BGN_PCT, 
                        CS.SEC_MGMT_EXPNS_AFTR, 
                        CS.SEC_MGMT_BASE, 
                        CS.DEPOSIT_PREMIUM, 
                        CS.CNFRM_DAYS, 
                        CS.SUB_PREM_TYPE, 
                        CS.EXT_RPT_PRD_MONTH_AVG, 
                        CS.RTN_AMT, 
                        CS.AWAC_LMT_AMT, 
                        CS.ADJ_DT_TO, 
                        CS.EXPCT_MRGN, 
                        CS.SEC_OCC_LMT_AWAC_AMT, 
                        CS.CEDNG_COMM_OVRRD_NOT_EXCD, 
                        CS.NO_CLAIM_BONUS_DATE, 
                        CS.SEC_AGG_LMT_PCT_PREM, 
                        CS.SEC_ANN_AGG_LMT_PCT, 
                        CS.SEC_ANN_AGG_LMT_PCT_PREM, 
                        CS.SEC_CUR_LOSS_CAP_LMT_AMT, 
                        CS.SEC_ECO_OCC_LMT, 
                        CS.SEC_INDXN_CLSE_MRGN, 
                        CS.TRTY_TYP, 
                        CS.PLCY_RETRO_DT_MAX,
                        @v_batch_key,
                        CS.hash_value,
                        CS.source_key
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.CNTRCT_SEC_NBR,
                     CS.BE_NAME,
                     --CS.CNTRCT_SEC_NBR, 
                     CS.SECTION_REFERENCE, 
                     CS.CMN_PLCY_EXPR_MAX, 
                     CS.MAX_PLCY_LMT_CLM, 
                     CS.APP_LMT, 
                     CS.ACTL_SGN_LN_PCT, 
                     CS.STD_DEV, 
                     CS.RELCT_FCT, 
                     CS.REINSTMT_NBR_ALLWD, 
                     CS.REINSTMT_TIME_SUB_MIN_PCT, 
                     CS.REINSTMT_BRKR_PCT, 
                     CS.RPRT_FREQ_CD, 
                     CS.PREM_ADJ_DT, 
                     CS.SEC_PC_ADJ_FREQ, 
                     CS.NBR_SLIDES, 
                     CS.REINSTMT_PYBL_AS, 
                     CS.REINSTMT_PYBL_AMT, 
                     CS.SEC_LP_LOSS_RATIO_BGN_PCT, 
                     CS.SEC_LP_LOSS_RATIO_END, 
                     CS.SEC_LP_CC_TKBK_BGN_PCT, 
                     CS.SEC_XPL_DESC, 
                     CS.NBR_INSTL, 
                     CS.MIN_PREM, 
                     CS.GRSS_UP_PREM_PCT, 
                     CS.SEC_AGG_LMT_DESC, 
                     CS.SEC_AGG_LMT_AMT, 
                     CS.MIN_COMM_AT, 
                     CS.PREM_BASIS_SLDNG_COMM, 
                     CS.PREM_BASIS_SLDNG_EVERY, 
                     CS.PROVISIONAL_COMM_, 
                     CS.EXT_RPT_PRD_MONTH_MAX, 
                     CS.CMN_PLCY_INCEPT_MAX, 
                     CS.PREM_BASIS, 
                     CS.SLDG_SCLE_MAX_COMM, 
                     CS.DEFCT_ATTACH_PT, 
                     CS.PAYBACK, 
                     CS.RT_LN, 
                     CS.CEDNG_COMM_OVRRD_ORIG_PLS, 
                     CS.SEC_OCC_LMT_PCT_PREM, 
                     CS.FXD_RT_EXCH, 
                     CS.CO_INSR_FCT, 
                     CS.APPLY_LMT, 
                     CS.RT, 
                     CS.CAT_MOD_TYPE, 
                     CS.INIT_BASE_CURR, 
                     CS.CEDNG_COMM_OVRRD_OF, 
                     CS.CEDNG_COMM_SURVEY_FEE_PCT, 
                     CS.BRKRG_OF, 
                     CS.BRKRG_CURR, 
                     CS.NO_CLM_BONUS_PCT, 
                     CS.SEC_AGG_LMT_AMT_CENT_PCT, 
                     CS.SEC_OCC_LMT_DESC, 
                     CS.SEC_ANN_AGG_LMT_AMT, 
                     CS.SEC_ANN_AGG_AMT_CENT_PCT, 
                     CS.SEC_ANN_AGG_AWAC_AMT, 
                     CS.SEC_CUR_LOSS_CAP_LMT_DESC, 
                     CS.SEC_CUR_LOSS_CAP_LMT_PCT, 
                     CS.SEC_FRNCHS_MIN_AMT, 
                     CS.SEC_FRNCHS_MAX_AMT, 
                     CS.SEC_FRNCHS_EST_AMT, 
                     CS.SEC_WRRNT_RSK_PRG, 
                     CS.SEC_WRRNT_INDSTR_LOSS, 
                     CS.SEC_ANN_AGG_LMT_DESC, 
                     CS.SECTION_STATUS, 
                     CS.PLCY_RETRO_DT_AVG, 
                     CS.PREM_CLMS_PCT, 
                     CS.PREM_OCC_PCT, 
                     CS.MAX_PLCY_LMT_OCC, 
                     CS.EST_LOSS, 
                     CS.SEC_NAME, 
                     CS.SEC_INDXN_CLSE_TYP, 
                     CS.REINSTMT_FREE, 
                     CS.REINSTMT_PRO_RATA_TIME, 
                     CS.REINSTMT_PRO_RATA_AMT, 
                     CS.REINSTMT_PREM_PCT, 
                     CS.REINSTMT_ADDN_PREM_ID, 
                     CS.RPRT_FREQ_TXT, 
                     CS.ANN_RPTD_LOSS_RES, 
                     CS.RPRT_DAYS, 
                     CS.PREM_CURR, 
                     CS.SEC_PC_ADJ_FNL_DT, 
                     CS.REINSTMT_PYBL_PCT, 
                     CS.REINSTMT_EXTRA_COND, 
                     CS.SEC_LC_LOSS_RATIO_END_PCT, 
                     CS.SEC_COMM_PCT, 
                     CS.SEC_LC_EXCSS_RT_END_PCT, 
                     CS.SEC_LC_CC_TKBK_BEG_PCT, 
                     CS.SEC_XPL_OCC_LMT, 
                     CS.REM_DAYS, 
                     CS.PREM_WRRNT_DAYS, 
                     CS.CRDT_ATTACH_PT, 
                     CS.CEDNG_COMM_FLAT_PCT, 
                     CS.SEC_OCC_LMT_AMT_CENT_PCT, 
                     CS.ACCM_LMT, 
                     CS.TRTY_LMT_AMT, 
                     CS.ADJ_DT_FROM, 
                     CS.EXPCT_LOSS_RATIO, 
                     CS.CAT_MOD_VER, 
                     CS.CEDNG_COMM_OVRRD_PCT_OF, 
                     CS.CEDNG_COMM_PREM_TAX, 
                     CS.BRKRG_PCT, 
                     CS.SEC_AGG_LMT_PCT, 
                     CS.SEC_AGG_LMT_AWAC_AMT, 
                     CS.SEC_OCC_LMT_AMT, 
                     CS.SEC_OCC_LMT_PCT, 
                     CS.SEC_CUR_LOSS_CAP_LMT_PCTP, 
                     CS.SEC_CUR_LOSS_AMT_CENT_PCT, 
                     CS.SEC_CUR_LOSS_AWAC_AMT, 
                     CS.SEC_XPL_PCT, 
                     CS.SEC_XPL_ANN_AGG, 
                     CS.SEC_ECO_DESC, 
                     CS.SEC_ECO_PCT, 
                     CS.SEC_ECO_ANN_AGG, 
                     CS.SEC_INDXN_CLSE_INDX, 
                     CS.SEC_INDXN_CLSE_DT, 
                     CS.SEC_INDXN_CLSE_INDX_NM, 
                     CS.SEC_INDXN_CLSE_CURR, 
                     CS.CNTRCT_SEC_TYPE, 
                     CS.SUNST, 
                     CS.SUNST_MO, 
                     CS.SUBJECT_PREMIUM__, 
                     CS.MAX_PLCY_LMT_AMT, 
                     CS.PLCY_LEN_MAX, 
                     CS.PLCY_LEN_AVG, 
                     CS.LIMIT_CURR_CD, 
                     CS.LIMIT_CURR_NM, 
                     CS.SEC_PC_ADJ_FRST_DT, 
                     CS.MIN_COMM, 
                     CS.SEC_PROFIT_COMM_TYPE, 
                     CS.SEC_LC_LOSS_RATIO_BGN_PCT, 
                     CS.SEC_LC_EXCSS_RT_BGN_PCT, 
                     CS.SEC_MGMT_EXPNS_AFTR, 
                     CS.SEC_MGMT_BASE, 
                     CS.DEPOSIT_PREMIUM, 
                     CS.CNFRM_DAYS, 
                     CS.SUB_PREM_TYPE, 
                     CS.EXT_RPT_PRD_MONTH_AVG, 
                     CS.RTN_AMT, 
                     CS.AWAC_LMT_AMT, 
                     CS.ADJ_DT_TO, 
                     CS.EXPCT_MRGN, 
                     CS.SEC_OCC_LMT_AWAC_AMT, 
                     CS.CEDNG_COMM_OVRRD_NOT_EXCD, 
                     CS.NO_CLAIM_BONUS_DATE, 
                     CS.SEC_AGG_LMT_PCT_PREM, 
                     CS.SEC_ANN_AGG_LMT_PCT, 
                     CS.SEC_ANN_AGG_LMT_PCT_PREM, 
                     CS.SEC_CUR_LOSS_CAP_LMT_AMT, 
                     CS.SEC_ECO_OCC_LMT, 
                     CS.SEC_INDXN_CLSE_MRGN, 
                     CS.TRTY_TYP, 
                     CS.PLCY_RETRO_DT_MAX,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date,
                     CS.source_key) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE'
        OPTION  ( MAXDOP 8 );

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_cntrct_sec (NOLOCK)
            WHERE start_date >= @v_process_start_datetime
                  OR end_date >= @v_process_start_datetime;

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                               @v_max_event_id
                                           );

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;


            COMMIT TRANSACTION;

        END TRY
        BEGIN CATCH

            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading cognos.att_cntrct_sec between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                  + CAST(@v_max_event_id AS VARCHAR) + '.';

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;

            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name,
                @user_message = @v_user_message,
                @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

        END CATCH;

    END;

