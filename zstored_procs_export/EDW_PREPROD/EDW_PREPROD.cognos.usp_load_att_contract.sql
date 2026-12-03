-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_contract


--TRUNCATE TABLE EDW_PREPROD.cognos.att_contract

--SELECT * FROM EDW_PREPROD.cognos.att_contract WHERE CNTRCT_SEC_NBR = 'P00025N201026'
--SELECT CNTRCT_SEC_NBR, BE_NAME, start_date, end_date, hash_value FROM EDW_PREPROD.cognos.att_contract WHERE CNTRCT_SEC_NBR = 'P00025N201026'

--SELECT CNTRCT_SEC_NBR, CNTRCT_SEC_NAME, * FROM edw_staging.[dbo].TIRS_STG_CBE_ContractSection_LLYDS WHERE CNTRCT_SEC_NBR = 'P00025N201026'
/*
UPDATE edw_staging.[dbo].TIRS_STG_CBE_ContractSection_LLYDS
--SET CNTRCT_SEC_NAME = 'TEST2'  -- change name to test SCD2
SET CNTRCT_SEC_NAME = 'Unknown'  -- revert
WHERE CNTRCT_SEC_NBR = 'P00025N201026'
*/

CREATE PROCEDURE cognos.usp_load_att_contract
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
            FROM cognos.att_contract;

            INSERT INTO cognos.att_contract
            (
                be_id,
                BE_NAME
               ,CONTRACT_NBR
               ,PLCY_SRC
               ,FINANCIAL_LOB
               ,LMT_EXCHANGE_RATE
               ,AGG_LMT_AMT
               ,AGG_LMT_PCT_PREM
               ,AGG_LMT_AMT_CENT_PCT
               ,AGG_LMT_AWAC_AMT
               ,OCC_LMT_PCT_PREM
               ,OCC_LMT_AMT_CENT_PCT
               ,ANN_AGG_DED_LMT_PCT
               ,CUR_LR_CAP_LMT_DESC
               ,CUR_LR_CAP_LMT_PCT
               ,CUR_LR_CAP_LMT_PCT_PREM
               ,CUR_LR_AMT_CENT_PCT
               ,CUR_LR_AWAC_AMT
               ,WRRNT_RSK_PRG
               ,LC_LOSS_RATIO_BGN_PCT
               ,LC_EXCSS_RT_END_PCT
               ,LC_CDNG_CMP_TKBK_BEG
               ,LP_LOSS_RATIO_BEG_PCT
               ,LP_LOSS_RATIO_END
               ,INDXN_CLSE_INDX_NM
               ,INDXN_CLSE_CURR
               ,PROFIT_COMM_TYP
               ,COMM_PCT
               ,PROFIT_COMM_ADJ_FNL_DT
               ,PROFIT_COMM_ADJ_FREQ
               ,MGMT_BASE
               ,LAST_UPDT
               ,CLMS_PROCSS_CLM_DEPT
               ,INRNG_RI
               ,ASSM_LIAB_CUT
               ,REV_QUAL_CNTRL
               ,ACCMD_BUS
               ,UNUSL_LOSS_LMTNS
               ,AWAC_LEAD
               ,SOB_RETRO_FAC_PCT
               ,AWAC_LND_REFR
               ,PSAC_NBR
               ,LLOYDS_BOX
               ,SGND_LN_SLIP_ORD_PCT
               ,SLIP_ORDR_PCT
               ,TIME_PRD
               ,BRKR_CONT
               ,BILL_COMPANY_REF
               ,EFF_DT
               ,LP_CDNG_CMP_TKBK_BEG_PCT
               ,XPL_OCC_LMT
               ,XPL_ANN_AGG
               ,ECO_OCC_LMT
               ,TERMS_TRD_DT
               ,MULTI_YR_FROM
               ,STOP_PYMNT_FLG
               ,STOP_PYMNT_DT
               ,CANCELED_DT
               ,CANCELED_BY
               ,CANCELED_RSN
               ,REACTIVE_DT
               ,TERM_CONTNS
               ,CANCELBLE_DAYS
               ,CANCELBLE_FREQ
               ,CONTRACT_REFERENCE
               ,GRP_NAME
               ,AGG_LMT_PCT
               ,OCC_LMT_DESC
               ,OCC_LMT_AMT
               ,OCC_LMT_PCT
               ,OCC_LMT_AWAC_AMT
               ,ANN_AGG_DED_LMT_DESC
               ,ANN_AGG_DED_LMT_AMT
               ,ANN_AGG_DED_LMT_PCT_PREM
               ,ANN_AGG_DED_AMT_CENT_PCT
               ,ANN_AGG_DED_AWAC_AMT
               ,CUR_LR_CAP_LMT_AMT
               ,FRNCHS_MIN_AMT
               ,FRNCHS_MAX_AMT
               ,FRNCHS_EST_AMT
               ,WRRNT_INDSTR_LOSS
               ,LC_LOSS_RATIO_END_PCT
               ,LC_EXCSS_RT_BGN_PCT
               ,INDXN_CLSE_MRGN
               ,INDXN_CLSE_TYPE
               ,PROFIT_COMM_ADJ_FRST_DT
               ,MGMT_EXP_AFTR
               ,UNDERWRITING_YEAR
               ,TIRS_UW_VER_NBR
               ,RENEW_SUBMSS
               ,CRTD
               ,AUTHRZD_LN_PCT
               ,EST_SGND_LN_PCT
               ,ACTL_SGND_LN
               ,ASSTD_TRTY_NBR
               ,US_COAST
               ,INCL_WORKERS_COMP
               ,ACTL_REV
               ,AUTO_CALC_UNERND_PREM
               ,SOB_RETRO_PCT
               ,SOB_TRTY_PCT
               ,SOB_DIRECT_PRM_PCT
               ,SOB_TOTAL_PCT
               ,LIRMA_BUS
               ,DWNGRD_CLSE
               ,RTNG_AGNCY_TRIG
               ,TWO_WAY_TRIG
               ,THRSH
               ,CDNG_COMPANY_REF
               ,CDNG_COMPANY_CONT
               ,BRKR_REF
               ,BILL_COMPANY_CONT
               ,INCEPT_DT
               ,EXP_DT
               ,XPL_DESC
               ,XPL_PCT
               ,ECO_DESC
               ,ECO_PCT
               ,ECO_ANN_AGG
               ,INDXN_CLSE_INDX
               ,INDXN_CLSE_DT
               ,MULTI_YR_TO
               ,STOP_PYMNT_TXT
               ,PNOC_BY
               ,AGG_LMT_DESC
               ,LMT_CURR_CD
               ,LMT_CURR_NAME
               ,LAST_UW_AUDIT_DT
               ,ACTIVE_DT,

                source_key, 
                start_date, 
                insert_batch_key, 
                --update_mc, 
                hash_value, 
                old_be_id
            )
            SELECT be_id,
                BE_NAME
               ,CONTRACT_NBR
               ,PLCY_SRC
               ,FINANCIAL_LOB
               ,LMT_EXCHANGE_RATE
               ,AGG_LMT_AMT
               ,AGG_LMT_PCT_PREM
               ,AGG_LMT_AMT_CENT_PCT
               ,AGG_LMT_AWAC_AMT
               ,OCC_LMT_PCT_PREM
               ,OCC_LMT_AMT_CENT_PCT
               ,ANN_AGG_DED_LMT_PCT
               ,CUR_LR_CAP_LMT_DESC
               ,CUR_LR_CAP_LMT_PCT
               ,CUR_LR_CAP_LMT_PCT_PREM
               ,CUR_LR_AMT_CENT_PCT
               ,CUR_LR_AWAC_AMT
               ,WRRNT_RSK_PRG
               ,LC_LOSS_RATIO_BGN_PCT
               ,LC_EXCSS_RT_END_PCT
               ,LC_CDNG_CMP_TKBK_BEG
               ,LP_LOSS_RATIO_BEG_PCT
               ,LP_LOSS_RATIO_END
               ,INDXN_CLSE_INDX_NM
               ,INDXN_CLSE_CURR
               ,PROFIT_COMM_TYP
               ,COMM_PCT
               ,PROFIT_COMM_ADJ_FNL_DT
               ,PROFIT_COMM_ADJ_FREQ
               ,MGMT_BASE
               ,LAST_UPDT
               ,CLMS_PROCSS_CLM_DEPT
               ,INRNG_RI
               ,ASSM_LIAB_CUT
               ,REV_QUAL_CNTRL
               ,ACCMD_BUS
               ,UNUSL_LOSS_LMTNS
               ,AWAC_LEAD
               ,SOB_RETRO_FAC_PCT
               ,AWAC_LND_REFR
               ,PSAC_NBR
               ,LLOYDS_BOX
               ,SGND_LN_SLIP_ORD_PCT
               ,SLIP_ORDR_PCT
               ,TIME_PRD
               ,BRKR_CONT
               ,BILL_COMPANY_REF
               ,EFF_DT
               ,LP_CDNG_CMP_TKBK_BEG_PCT
               ,XPL_OCC_LMT
               ,XPL_ANN_AGG
               ,ECO_OCC_LMT
               ,TERMS_TRD_DT
               ,MULTI_YR_FROM
               ,STOP_PYMNT_FLG
               ,STOP_PYMNT_DT
               ,CANCELED_DT
               ,CANCELED_BY
               ,CANCELED_RSN
               ,REACTIVE_DT
               ,TERM_CONTNS
               ,CANCELBLE_DAYS
               ,CANCELBLE_FREQ
               ,CONTRACT_REFERENCE
               ,GRP_NAME
               ,AGG_LMT_PCT
               ,OCC_LMT_DESC
               ,OCC_LMT_AMT
               ,OCC_LMT_PCT
               ,OCC_LMT_AWAC_AMT
               ,ANN_AGG_DED_LMT_DESC
               ,ANN_AGG_DED_LMT_AMT
               ,ANN_AGG_DED_LMT_PCT_PREM
               ,ANN_AGG_DED_AMT_CENT_PCT
               ,ANN_AGG_DED_AWAC_AMT
               ,CUR_LR_CAP_LMT_AMT
               ,FRNCHS_MIN_AMT
               ,FRNCHS_MAX_AMT
               ,FRNCHS_EST_AMT
               ,WRRNT_INDSTR_LOSS
               ,LC_LOSS_RATIO_END_PCT
               ,LC_EXCSS_RT_BGN_PCT
               ,INDXN_CLSE_MRGN
               ,INDXN_CLSE_TYPE
               ,PROFIT_COMM_ADJ_FRST_DT
               ,MGMT_EXP_AFTR
               ,UNDERWRITING_YEAR
               ,TIRS_UW_VER_NBR
               ,RENEW_SUBMSS
               ,CRTD
               ,AUTHRZD_LN_PCT
               ,EST_SGND_LN_PCT
               ,ACTL_SGND_LN
               ,ASSTD_TRTY_NBR
               ,US_COAST
               ,INCL_WORKERS_COMP
               ,ACTL_REV
               ,AUTO_CALC_UNERND_PREM
               ,SOB_RETRO_PCT
               ,SOB_TRTY_PCT
               ,SOB_DIRECT_PRM_PCT
               ,SOB_TOTAL_PCT
               ,LIRMA_BUS
               ,DWNGRD_CLSE
               ,RTNG_AGNCY_TRIG
               ,TWO_WAY_TRIG
               ,THRSH
               ,CDNG_COMPANY_REF
               ,CDNG_COMPANY_CONT
               ,BRKR_REF
               ,BILL_COMPANY_CONT
               ,INCEPT_DT
               ,EXP_DT
               ,XPL_DESC
               ,XPL_PCT
               ,ECO_DESC
               ,ECO_PCT
               ,ECO_ANN_AGG
               ,INDXN_CLSE_INDX
               ,INDXN_CLSE_DT
               ,MULTI_YR_TO
               ,STOP_PYMNT_TXT
               ,PNOC_BY
               ,AGG_LMT_DESC
               ,LMT_CURR_CD
               ,LMT_CURR_NAME
               ,LAST_UW_AUDIT_DT
               ,ACTIVE_DT,
                source_key, 
                end_date, 
                modify_batch_key, 
                --update_mc, 
                hash_value, 
                old_be_id
            FROM(MERGE cognos.att_contract CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    BE_NAME
                   ,CONTRACT_NBR
                   ,PLCY_SRC
                   ,FINANCIAL_LOB
                   ,LMT_EXCHANGE_RATE
                   ,AGG_LMT_AMT
                   ,AGG_LMT_PCT_PREM
                   ,AGG_LMT_AMT_CENT_PCT
                   ,AGG_LMT_AWAC_AMT
                   ,OCC_LMT_PCT_PREM
                   ,OCC_LMT_AMT_CENT_PCT
                   ,ANN_AGG_DED_LMT_PCT
                   ,CUR_LR_CAP_LMT_DESC
                   ,CUR_LR_CAP_LMT_PCT
                   ,CUR_LR_CAP_LMT_PCT_PREM
                   ,CUR_LR_AMT_CENT_PCT
                   ,CUR_LR_AWAC_AMT
                   ,WRRNT_RSK_PRG
                   ,LC_LOSS_RATIO_BGN_PCT
                   ,LC_EXCSS_RT_END_PCT
                   ,LC_CDNG_CMP_TKBK_BEG
                   ,LP_LOSS_RATIO_BEG_PCT
                   ,LP_LOSS_RATIO_END
                   ,INDXN_CLSE_INDX_NM
                   ,INDXN_CLSE_CURR
                   ,PROFIT_COMM_TYP
                   ,COMM_PCT
                   ,PROFIT_COMM_ADJ_FNL_DT
                   ,PROFIT_COMM_ADJ_FREQ
                   ,MGMT_BASE
                   ,LAST_UPDT
                   ,CLMS_PROCSS_CLM_DEPT
                   ,INRNG_RI
                   ,ASSM_LIAB_CUT
                   ,REV_QUAL_CNTRL
                   ,ACCMD_BUS
                   ,UNUSL_LOSS_LMTNS
                   ,AWAC_LEAD
                   ,SOB_RETRO_FAC_PCT
                   ,AWAC_LND_REFR
                   ,PSAC_NBR
                   ,LLOYDS_BOX
                   ,SGND_LN_SLIP_ORD_PCT
                   ,SLIP_ORDR_PCT
                   ,TIME_PRD
                   ,BRKR_CONT
                   ,BILL_COMPANY_REF
                   ,EFF_DT
                   ,LP_CDNG_CMP_TKBK_BEG_PCT
                   ,XPL_OCC_LMT
                   ,XPL_ANN_AGG
                   ,ECO_OCC_LMT
                   ,TERMS_TRD_DT
                   ,MULTI_YR_FROM
                   ,STOP_PYMNT_FLG
                   ,STOP_PYMNT_DT
                   ,CANCELED_DT
                   ,CANCELED_BY
                   ,CANCELED_RSN
                   ,REACTIVE_DT
                   ,TERM_CONTNS
                   ,CANCELBLE_DAYS
                   ,CANCELBLE_FREQ
                   ,CONTRACT_REFERENCE
                   ,GRP_NAME
                   ,AGG_LMT_PCT
                   ,OCC_LMT_DESC
                   ,OCC_LMT_AMT
                   ,OCC_LMT_PCT
                   ,OCC_LMT_AWAC_AMT
                   ,ANN_AGG_DED_LMT_DESC
                   ,ANN_AGG_DED_LMT_AMT
                   ,ANN_AGG_DED_LMT_PCT_PREM
                   ,ANN_AGG_DED_AMT_CENT_PCT
                   ,ANN_AGG_DED_AWAC_AMT
                   ,CUR_LR_CAP_LMT_AMT
                   ,FRNCHS_MIN_AMT
                   ,FRNCHS_MAX_AMT
                   ,FRNCHS_EST_AMT
                   ,WRRNT_INDSTR_LOSS
                   ,LC_LOSS_RATIO_END_PCT
                   ,LC_EXCSS_RT_BGN_PCT
                   ,INDXN_CLSE_MRGN
                   ,INDXN_CLSE_TYPE
                   ,PROFIT_COMM_ADJ_FRST_DT
                   ,MGMT_EXP_AFTR
                   ,UNDERWRITING_YEAR
                   ,TIRS_UW_VER_NBR
                   ,RENEW_SUBMSS
                   ,CRTD
                   ,AUTHRZD_LN_PCT
                   ,EST_SGND_LN_PCT
                   ,ACTL_SGND_LN
                   ,ASSTD_TRTY_NBR
                   ,US_COAST
                   ,INCL_WORKERS_COMP
                   ,ACTL_REV
                   ,AUTO_CALC_UNERND_PREM
                   ,SOB_RETRO_PCT
                   ,SOB_TRTY_PCT
                   ,SOB_DIRECT_PRM_PCT
                   ,SOB_TOTAL_PCT
                   ,LIRMA_BUS
                   ,DWNGRD_CLSE
                   ,RTNG_AGNCY_TRIG
                   ,TWO_WAY_TRIG
                   ,THRSH
                   ,CDNG_COMPANY_REF
                   ,CDNG_COMPANY_CONT
                   ,BRKR_REF
                   ,BILL_COMPANY_CONT
                   ,INCEPT_DT
                   ,EXP_DT
                   ,XPL_DESC
                   ,XPL_PCT
                   ,ECO_DESC
                   ,ECO_PCT
                   ,ECO_ANN_AGG
                   ,INDXN_CLSE_INDX
                   ,INDXN_CLSE_DT
                   ,MULTI_YR_TO
                   ,STOP_PYMNT_TXT
                   ,PNOC_BY
                   ,AGG_LMT_DESC
                   ,LMT_CURR_CD
                   ,LMT_CURR_NAME
                   ,LAST_UW_AUDIT_DT
                   ,ACTIVE_DT,
                    hash_value,
                    source_key
                FROM AW_STG.cognos.stage_att_contract
				WHERE be_cd IS NOT null
        --AND CONTRACT_NBR NOT LIKE 'P%'--31370JA2021'
            ) CS
                ON
                (
                    CM.CONTRACT_NBR = CS.be_cd
                    AND CM.source_key = CS.source_key
                    --AND CM.END_DATE = '9999-12-31 00:00:00.000'
                )
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        --be_cd,
                        be_name
                       ,CONTRACT_NBR
                       ,PLCY_SRC
                       ,FINANCIAL_LOB
                       ,LMT_EXCHANGE_RATE
                       ,AGG_LMT_AMT
                       ,AGG_LMT_PCT_PREM
                       ,AGG_LMT_AMT_CENT_PCT
                       ,AGG_LMT_AWAC_AMT
                       ,OCC_LMT_PCT_PREM
                       ,OCC_LMT_AMT_CENT_PCT
                       ,ANN_AGG_DED_LMT_PCT
                       ,CUR_LR_CAP_LMT_DESC
                       ,CUR_LR_CAP_LMT_PCT
                       ,CUR_LR_CAP_LMT_PCT_PREM
                       ,CUR_LR_AMT_CENT_PCT
                       ,CUR_LR_AWAC_AMT
                       ,WRRNT_RSK_PRG
                       ,LC_LOSS_RATIO_BGN_PCT
                       ,LC_EXCSS_RT_END_PCT
                       ,LC_CDNG_CMP_TKBK_BEG
                       ,LP_LOSS_RATIO_BEG_PCT
                       ,LP_LOSS_RATIO_END
                       ,INDXN_CLSE_INDX_NM
                       ,INDXN_CLSE_CURR
                       ,PROFIT_COMM_TYP
                       ,COMM_PCT
                       ,PROFIT_COMM_ADJ_FNL_DT
                       ,PROFIT_COMM_ADJ_FREQ
                       ,MGMT_BASE
                       ,LAST_UPDT
                       ,CLMS_PROCSS_CLM_DEPT
                       ,INRNG_RI
                       ,ASSM_LIAB_CUT
                       ,REV_QUAL_CNTRL
                       ,ACCMD_BUS
                       ,UNUSL_LOSS_LMTNS
                       ,AWAC_LEAD
                       ,SOB_RETRO_FAC_PCT
                       ,AWAC_LND_REFR
                       ,PSAC_NBR
                       ,LLOYDS_BOX
                       ,SGND_LN_SLIP_ORD_PCT
                       ,SLIP_ORDR_PCT
                       ,TIME_PRD
                       ,BRKR_CONT
                       ,BILL_COMPANY_REF
                       ,EFF_DT
                       ,LP_CDNG_CMP_TKBK_BEG_PCT
                       ,XPL_OCC_LMT
                       ,XPL_ANN_AGG
                       ,ECO_OCC_LMT
                       ,TERMS_TRD_DT
                       ,MULTI_YR_FROM
                       ,STOP_PYMNT_FLG
                       ,STOP_PYMNT_DT
                       ,CANCELED_DT
                       ,CANCELED_BY
                       ,CANCELED_RSN
                       ,REACTIVE_DT
                       ,TERM_CONTNS
                       ,CANCELBLE_DAYS
                       ,CANCELBLE_FREQ
                       ,CONTRACT_REFERENCE
                       ,GRP_NAME
                       ,AGG_LMT_PCT
                       ,OCC_LMT_DESC
                       ,OCC_LMT_AMT
                       ,OCC_LMT_PCT
                       ,OCC_LMT_AWAC_AMT
                       ,ANN_AGG_DED_LMT_DESC
                       ,ANN_AGG_DED_LMT_AMT
                       ,ANN_AGG_DED_LMT_PCT_PREM
                       ,ANN_AGG_DED_AMT_CENT_PCT
                       ,ANN_AGG_DED_AWAC_AMT
                       ,CUR_LR_CAP_LMT_AMT
                       ,FRNCHS_MIN_AMT
                       ,FRNCHS_MAX_AMT
                       ,FRNCHS_EST_AMT
                       ,WRRNT_INDSTR_LOSS
                       ,LC_LOSS_RATIO_END_PCT
                       ,LC_EXCSS_RT_BGN_PCT
                       ,INDXN_CLSE_MRGN
                       ,INDXN_CLSE_TYPE
                       ,PROFIT_COMM_ADJ_FRST_DT
                       ,MGMT_EXP_AFTR
                       ,UNDERWRITING_YEAR
                       ,TIRS_UW_VER_NBR
                       ,RENEW_SUBMSS
                       ,CRTD
                       ,AUTHRZD_LN_PCT
                       ,EST_SGND_LN_PCT
                       ,ACTL_SGND_LN
                       ,ASSTD_TRTY_NBR
                       ,US_COAST
                       ,INCL_WORKERS_COMP
                       ,ACTL_REV
                       ,AUTO_CALC_UNERND_PREM
                       ,SOB_RETRO_PCT
                       ,SOB_TRTY_PCT
                       ,SOB_DIRECT_PRM_PCT
                       ,SOB_TOTAL_PCT
                       ,LIRMA_BUS
                       ,DWNGRD_CLSE
                       ,RTNG_AGNCY_TRIG
                       ,TWO_WAY_TRIG
                       ,THRSH
                       ,CDNG_COMPANY_REF
                       ,CDNG_COMPANY_CONT
                       ,BRKR_REF
                       ,BILL_COMPANY_CONT
                       ,INCEPT_DT
                       ,EXP_DT
                       ,XPL_DESC
                       ,XPL_PCT
                       ,ECO_DESC
                       ,ECO_PCT
                       ,ECO_ANN_AGG
                       ,INDXN_CLSE_INDX
                       ,INDXN_CLSE_DT
                       ,MULTI_YR_TO
                       ,STOP_PYMNT_TXT
                       ,PNOC_BY
                       ,AGG_LMT_DESC
                       ,LMT_CURR_CD
                       ,LMT_CURR_NAME
                       ,LAST_UW_AUDIT_DT
                       ,ACTIVE_DT,
                        insert_batch_key,
                        hash_value,
                        source_key
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        --CS.be_cd,
                        CS.BE_NAME
                       ,CS.CONTRACT_NBR
                       ,CS.PLCY_SRC
                       ,CS.FINANCIAL_LOB
                       ,CS.LMT_EXCHANGE_RATE
                       ,CS.AGG_LMT_AMT
                       ,CS.AGG_LMT_PCT_PREM
                       ,CS.AGG_LMT_AMT_CENT_PCT
                       ,CS.AGG_LMT_AWAC_AMT
                       ,CS.OCC_LMT_PCT_PREM
                       ,CS.OCC_LMT_AMT_CENT_PCT
                       ,CS.ANN_AGG_DED_LMT_PCT
                       ,CS.CUR_LR_CAP_LMT_DESC
                       ,CS.CUR_LR_CAP_LMT_PCT
                       ,CS.CUR_LR_CAP_LMT_PCT_PREM
                       ,CS.CUR_LR_AMT_CENT_PCT
                       ,CS.CUR_LR_AWAC_AMT
                       ,CS.WRRNT_RSK_PRG
                       ,CS.LC_LOSS_RATIO_BGN_PCT
                       ,CS.LC_EXCSS_RT_END_PCT
                       ,CS.LC_CDNG_CMP_TKBK_BEG
                       ,CS.LP_LOSS_RATIO_BEG_PCT
                       ,CS.LP_LOSS_RATIO_END
                       ,CS.INDXN_CLSE_INDX_NM
                       ,CS.INDXN_CLSE_CURR
                       ,CS.PROFIT_COMM_TYP
                       ,CS.COMM_PCT
                       ,CS.PROFIT_COMM_ADJ_FNL_DT
                       ,CS.PROFIT_COMM_ADJ_FREQ
                       ,CS.MGMT_BASE
                       ,CS.LAST_UPDT
                       ,CS.CLMS_PROCSS_CLM_DEPT
                       ,CS.INRNG_RI
                       ,CS.ASSM_LIAB_CUT
                       ,CS.REV_QUAL_CNTRL
                       ,CS.ACCMD_BUS
                       ,CS.UNUSL_LOSS_LMTNS
                       ,CS.AWAC_LEAD
                       ,CS.SOB_RETRO_FAC_PCT
                       ,CS.AWAC_LND_REFR
                       ,CS.PSAC_NBR
                       ,CS.LLOYDS_BOX
                       ,CS.SGND_LN_SLIP_ORD_PCT
                       ,CS.SLIP_ORDR_PCT
                       ,CS.TIME_PRD
                       ,CS.BRKR_CONT
                       ,CS.BILL_COMPANY_REF
                       ,CS.EFF_DT
                       ,CS.LP_CDNG_CMP_TKBK_BEG_PCT
                       ,CS.XPL_OCC_LMT
                       ,CS.XPL_ANN_AGG
                       ,CS.ECO_OCC_LMT
                       ,CS.TERMS_TRD_DT
                       ,CS.MULTI_YR_FROM
                       ,CS.STOP_PYMNT_FLG
                       ,CS.STOP_PYMNT_DT
                       ,CS.CANCELED_DT
                       ,CS.CANCELED_BY
                       ,CS.CANCELED_RSN
                       ,CS.REACTIVE_DT
                       ,CS.TERM_CONTNS
                       ,CS.CANCELBLE_DAYS
                       ,CS.CANCELBLE_FREQ
                       ,CS.CONTRACT_REFERENCE
                       ,CS.GRP_NAME
                       ,CS.AGG_LMT_PCT
                       ,CS.OCC_LMT_DESC
                       ,CS.OCC_LMT_AMT
                       ,CS.OCC_LMT_PCT
                       ,CS.OCC_LMT_AWAC_AMT
                       ,CS.ANN_AGG_DED_LMT_DESC
                       ,CS.ANN_AGG_DED_LMT_AMT
                       ,CS.ANN_AGG_DED_LMT_PCT_PREM
                       ,CS.ANN_AGG_DED_AMT_CENT_PCT
                       ,CS.ANN_AGG_DED_AWAC_AMT
                       ,CS.CUR_LR_CAP_LMT_AMT
                       ,CS.FRNCHS_MIN_AMT
                       ,CS.FRNCHS_MAX_AMT
                       ,CS.FRNCHS_EST_AMT
                       ,CS.WRRNT_INDSTR_LOSS
                       ,CS.LC_LOSS_RATIO_END_PCT
                       ,CS.LC_EXCSS_RT_BGN_PCT
                       ,CS.INDXN_CLSE_MRGN
                       ,CS.INDXN_CLSE_TYPE
                       ,CS.PROFIT_COMM_ADJ_FRST_DT
                       ,CS.MGMT_EXP_AFTR
                       ,CS.UNDERWRITING_YEAR
                       ,CS.TIRS_UW_VER_NBR
                       ,CS.RENEW_SUBMSS
                       ,CS.CRTD
                       ,CS.AUTHRZD_LN_PCT
                       ,CS.EST_SGND_LN_PCT
                       ,CS.ACTL_SGND_LN
                       ,CS.ASSTD_TRTY_NBR
                       ,CS.US_COAST
                       ,CS.INCL_WORKERS_COMP
                       ,CS.ACTL_REV
                       ,CS.AUTO_CALC_UNERND_PREM
                       ,CS.SOB_RETRO_PCT
                       ,CS.SOB_TRTY_PCT
                       ,CS.SOB_DIRECT_PRM_PCT
                       ,CS.SOB_TOTAL_PCT
                       ,CS.LIRMA_BUS
                       ,CS.DWNGRD_CLSE
                       ,CS.RTNG_AGNCY_TRIG
                       ,CS.TWO_WAY_TRIG
                       ,CS.THRSH
                       ,CS.CDNG_COMPANY_REF
                       ,CS.CDNG_COMPANY_CONT
                       ,CS.BRKR_REF
                       ,CS.BILL_COMPANY_CONT
                       ,CS.INCEPT_DT
                       ,CS.EXP_DT
                       ,CS.XPL_DESC
                       ,CS.XPL_PCT
                       ,CS.ECO_DESC
                       ,CS.ECO_PCT
                       ,CS.ECO_ANN_AGG
                       ,CS.INDXN_CLSE_INDX
                       ,CS.INDXN_CLSE_DT
                       ,CS.MULTI_YR_TO
                       ,CS.STOP_PYMNT_TXT
                       ,CS.PNOC_BY
                       ,CS.AGG_LMT_DESC
                       ,CS.LMT_CURR_CD
                       ,CS.LMT_CURR_NAME
                       ,CS.LAST_UW_AUDIT_DT
                       ,CS.ACTIVE_DT,
                        @v_batch_key,
                        CS.hash_value,
                        CS.source_key
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.CONTRACT_NBR,
                     CS.BE_NAME
                    --,CS.CONTRACT_NBR
                    ,CS.PLCY_SRC
                    ,CS.FINANCIAL_LOB
                    ,CS.LMT_EXCHANGE_RATE
                    ,CS.AGG_LMT_AMT
                    ,CS.AGG_LMT_PCT_PREM
                    ,CS.AGG_LMT_AMT_CENT_PCT
                    ,CS.AGG_LMT_AWAC_AMT
                    ,CS.OCC_LMT_PCT_PREM
                    ,CS.OCC_LMT_AMT_CENT_PCT
                    ,CS.ANN_AGG_DED_LMT_PCT
                    ,CS.CUR_LR_CAP_LMT_DESC
                    ,CS.CUR_LR_CAP_LMT_PCT
                    ,CS.CUR_LR_CAP_LMT_PCT_PREM
                    ,CS.CUR_LR_AMT_CENT_PCT
                    ,CS.CUR_LR_AWAC_AMT
                    ,CS.WRRNT_RSK_PRG
                    ,CS.LC_LOSS_RATIO_BGN_PCT
                    ,CS.LC_EXCSS_RT_END_PCT
                    ,CS.LC_CDNG_CMP_TKBK_BEG
                    ,CS.LP_LOSS_RATIO_BEG_PCT
                    ,CS.LP_LOSS_RATIO_END
                    ,CS.INDXN_CLSE_INDX_NM
                    ,CS.INDXN_CLSE_CURR
                    ,CS.PROFIT_COMM_TYP
                    ,CS.COMM_PCT
                    ,CS.PROFIT_COMM_ADJ_FNL_DT
                    ,CS.PROFIT_COMM_ADJ_FREQ
                    ,CS.MGMT_BASE
                    ,CS.LAST_UPDT
                    ,CS.CLMS_PROCSS_CLM_DEPT
                    ,CS.INRNG_RI
                    ,CS.ASSM_LIAB_CUT
                    ,CS.REV_QUAL_CNTRL
                    ,CS.ACCMD_BUS
                    ,CS.UNUSL_LOSS_LMTNS
                    ,CS.AWAC_LEAD
                    ,CS.SOB_RETRO_FAC_PCT
                    ,CS.AWAC_LND_REFR
                    ,CS.PSAC_NBR
                    ,CS.LLOYDS_BOX
                    ,CS.SGND_LN_SLIP_ORD_PCT
                    ,CS.SLIP_ORDR_PCT
                    ,CS.TIME_PRD
                    ,CS.BRKR_CONT
                    ,CS.BILL_COMPANY_REF
                    ,CS.EFF_DT
                    ,CS.LP_CDNG_CMP_TKBK_BEG_PCT
                    ,CS.XPL_OCC_LMT
                    ,CS.XPL_ANN_AGG
                    ,CS.ECO_OCC_LMT
                    ,CS.TERMS_TRD_DT
                    ,CS.MULTI_YR_FROM
                    ,CS.STOP_PYMNT_FLG
                    ,CS.STOP_PYMNT_DT
                    ,CS.CANCELED_DT
                    ,CS.CANCELED_BY
                    ,CS.CANCELED_RSN
                    ,CS.REACTIVE_DT
                    ,CS.TERM_CONTNS
                    ,CS.CANCELBLE_DAYS
                    ,CS.CANCELBLE_FREQ
                    ,CS.CONTRACT_REFERENCE
                    ,CS.GRP_NAME
                    ,CS.AGG_LMT_PCT
                    ,CS.OCC_LMT_DESC
                    ,CS.OCC_LMT_AMT
                    ,CS.OCC_LMT_PCT
                    ,CS.OCC_LMT_AWAC_AMT
                    ,CS.ANN_AGG_DED_LMT_DESC
                    ,CS.ANN_AGG_DED_LMT_AMT
                    ,CS.ANN_AGG_DED_LMT_PCT_PREM
                    ,CS.ANN_AGG_DED_AMT_CENT_PCT
                    ,CS.ANN_AGG_DED_AWAC_AMT
                    ,CS.CUR_LR_CAP_LMT_AMT
                    ,CS.FRNCHS_MIN_AMT
                    ,CS.FRNCHS_MAX_AMT
                    ,CS.FRNCHS_EST_AMT
                    ,CS.WRRNT_INDSTR_LOSS
                    ,CS.LC_LOSS_RATIO_END_PCT
                    ,CS.LC_EXCSS_RT_BGN_PCT
                    ,CS.INDXN_CLSE_MRGN
                    ,CS.INDXN_CLSE_TYPE
                    ,CS.PROFIT_COMM_ADJ_FRST_DT
                    ,CS.MGMT_EXP_AFTR
                    ,CS.UNDERWRITING_YEAR
                    ,CS.TIRS_UW_VER_NBR
                    ,CS.RENEW_SUBMSS
                    ,CS.CRTD
                    ,CS.AUTHRZD_LN_PCT
                    ,CS.EST_SGND_LN_PCT
                    ,CS.ACTL_SGND_LN
                    ,CS.ASSTD_TRTY_NBR
                    ,CS.US_COAST
                    ,CS.INCL_WORKERS_COMP
                    ,CS.ACTL_REV
                    ,CS.AUTO_CALC_UNERND_PREM
                    ,CS.SOB_RETRO_PCT
                    ,CS.SOB_TRTY_PCT
                    ,CS.SOB_DIRECT_PRM_PCT
                    ,CS.SOB_TOTAL_PCT
                    ,CS.LIRMA_BUS
                    ,CS.DWNGRD_CLSE
                    ,CS.RTNG_AGNCY_TRIG
                    ,CS.TWO_WAY_TRIG
                    ,CS.THRSH
                    ,CS.CDNG_COMPANY_REF
                    ,CS.CDNG_COMPANY_CONT
                    ,CS.BRKR_REF
                    ,CS.BILL_COMPANY_CONT
                    ,CS.INCEPT_DT
                    ,CS.EXP_DT
                    ,CS.XPL_DESC
                    ,CS.XPL_PCT
                    ,CS.ECO_DESC
                    ,CS.ECO_PCT
                    ,CS.ECO_ANN_AGG
                    ,CS.INDXN_CLSE_INDX
                    ,CS.INDXN_CLSE_DT
                    ,CS.MULTI_YR_TO
                    ,CS.STOP_PYMNT_TXT
                    ,CS.PNOC_BY
                    ,CS.AGG_LMT_DESC
                    ,CS.LMT_CURR_CD
                    ,CS.LMT_CURR_NAME
                    ,CS.LAST_UW_AUDIT_DT
                    ,CS.ACTIVE_DT,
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
            FROM EDW_PREPROD.cognos.att_contract (NOLOCK)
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
                = 'Error: Loading cognos.att_contract between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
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

