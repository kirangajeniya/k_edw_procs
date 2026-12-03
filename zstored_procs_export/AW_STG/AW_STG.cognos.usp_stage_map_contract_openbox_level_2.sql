-- Database: AW_STG
-- Schema: cognos
-- Procedure: usp_stage_map_contract_openbox_level_2


/*
SELECT * FROM aw_stg.cognos.map_contract;

SELECT contract_level, COUNT(*) FROM aw_stg.cognos.map_contract GROUP BY contract_level ORDER BY contract_level

exec aw_stg.cognos.[usp_stage_map_contract_openbox_level_1]
exec aw_stg.cognos.[usp_stage_map_contract_openbox_level_2]
*/

CREATE PROCEDURE cognos.[usp_stage_map_contract_openbox_level_2]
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

        DELETE  FROM cognos.map_contract
        WHERE   contract_level = 2;

        DECLARE @run_date AS DATETIME  = GETDATE();
 
        INSERT  INTO cognos.map_contract
                ( contract_level ,
                  [be_id] ,
                  [START_DATE] ,
                  [END_DATE] ,

	                SUB_DEPT ,
	                SUB_DEPT_NAME ,
	                SUB_DEPT_CD ,
	                BRKR_PARENT_COMP ,
	                BRKR_PARENT_CD ,
	                BRKR_PARENT_COMP_NAME ,
	                DIV ,
	                DIV_NAME ,
	                DIV_CD ,
	                ACCML_RSK ,
	                ACCML_RSK_NAME ,
	                ACCML_RSK_CD ,
	                LAST_UPDT_USER ,
	                LAST_UPDT_USER_NAME ,
	                LAST_UPDT_USER_CD ,
	                VAT ,
	                VAT_NAME ,
	                VAT_CD ,
	                CNTRCT_PRTY ,
	                CNTRCT_PRTY_NAME ,
	                CNTRCT_PRTY_CD ,
	                COMPANY_DOMICILE ,
	                COMPANY_DOMICILE_NAME ,
	                CTRY_CD ,
	                MGA_COMPANY ,
	                MGA_COMPANY_NAME ,
	                MGA_COMPANY_CD ,
	                MGA_PROD_KEY ,
	                MGA_ADDR_2 ,
	                MGA_TAX_ID ,
	                MGA_CITY ,
	                MGA_ADDR_3 ,
	                MGA_NAIC ,
	                MGA_ADDR_1 ,
	                MGA_ZIP ,
	                MGA_PHONE ,
	                MGA_STATUS_FLG ,
	                MGA_PROD_NBR ,
	                MGA_PARENT_KEY ,
	                BILL_COMPANY ,
	                BILL_COMPANY_NAME ,
	                BILL_COMPANY_CD ,
	                BILL_ADDR_1 ,
	                BILL_PARENT_KEY ,
	                BILL_PROD_NBR ,
	                BILL_NAIC ,
	                BILL_TAX_ID ,
	                BILL_PHONE ,
	                BILL_ZIP ,
	                BILL_CITY ,
	                BILL_STATUS_FLG ,
	                BILL_PROD_KEY ,
	                BILL_ADDR_2 ,
	                BILL_ADDR_3 ,
	                CEDNG_COMPANY ,
	                CEDNG_COMPANY_NAME ,
	                CEDNG_COMPANY_CD ,
	                CEDNG_NAIC ,
	                CEDNG_PROD_KEY ,
	                CEDNG_PROD_NBR ,
	                CEDNG_TAX_ID ,
	                CEDNG_CITY ,
	                CEDNG_ADDR_3 ,
	                CEDNG_STATUS_FLG ,
	                CEDNG_PARENT_KEY ,
	                CEDNG_ADDR_2 ,
	                CEDNG_ADDR_1 ,
	                CEDNG_PHONE ,
	                CEDNG_ZIP ,
	                CEDING_COUNTRY ,
	                CEDING_STATE ,
	                TRTY_FAC ,
	                TRTY_FAC_NAME ,
	                TRTY_FAC_CD ,
	                TIRS_UW_ASSM_CEDED ,
	                TIRS_UW_ASSM_CEDED_NAME ,
	                TIRS_UW_ASSM_CEDED_CD ,
	                PRO_RATA_XOL ,
	                PRO_RATA_XOL_NAME ,
	                PRO_RATA_XOL_CD ,
	                DFND_ACT_EXPOS ,
	                DFND_ACT_EXPOS_NAME ,
	                DFND_ACT_EXPOS_CD ,
	                SCHDL_COMPANY ,
	                SCHDL_COMPANY_NAME ,
	                SCHDL_COMPANY_CD ,
	                SCHDL_PARENT_KEY ,
	                SCHDL_STATUS_FLG ,
	                SCHDL_ZIP ,
	                SCHDL_NAIC ,
	                SCHDL_TAX_ID ,
	                SCHDL_PROD_NBR ,
	                SCHDL_ADDR_1 ,
	                SCHDL_PHONE ,
	                SCHDL_PROD_KEY ,
	                SCHDL_CITY ,
	                SCHDL_ADDR_3 ,
	                SCHDL_ADDR_2 ,
	                TRROR_EXPOS ,
	                TRROR_EXPOS_NAME ,
	                TRROR_EXPOS_CD ,
	                CLM_TPA_COMPANY ,
	                CLM_TPA_COMPANY_NAME ,
	                CLM_TPA_COMPANY_CD ,
	                CLM_TPA_PROD_KEY ,
	                CLM_TPA_NAIC ,
	                CLM_TPA_PARENT_KEY ,
	                CLM_TPA_CITY ,
	                CLM_TPA_ADDR_2 ,
	                CLM_TPA_ZIP ,
	                CLM_TPA_TAX_ID ,
	                CLM_TPA_ADDR_3 ,
	                CLM_TPA_STATUS_FLG ,
	                CLM_TPA_PROD_NBR ,
	                CLM_TPA_PHONE ,
	                CLM_TPA_ADDR_1 ,
	                RPT_OFF ,
	                RPT_OFF_NAME ,
	                RPT_OFF_CD ,
	                Y2K_EXPOS ,
	                Y2K_EXPOS_NAME ,
	                Y2K_EXPOS_CD ,
	                EXPOS ,
	                EXPOS_NAME ,
	                EXPOS_CD ,
	                NBC_EXPOS ,
	                NBC_EXPOS_NAME ,
	                NBC_EXPOS_CD ,
	                EXPOS_TERR ,
	                EXPOS_TERR_NAME ,
	                EXPOS_TERR_CD ,
	                CUR_UW ,
	                CUR_UW_NAME ,
	                CUR_UW_CD ,
	                ORIG_UW ,
	                ORIG_UW_NAME ,
	                ORIG_UW_CD ,
	                CNTRCT_TYP ,
	                CNTRCT_TYP_NAME ,
	                CNTRCT_TYP_CD ,
	                CNTRCT_STATUS ,
	                CNTRCT_STATUS_NAME ,
	                CNTRCT_STATUS_CD ,
	                NEW_RENW ,
	                NEW_RENW_NAME ,
	                NEW_RENW_CD ,
	                LYR ,
	                LYR_NAME ,
	                LYR_CD ,
	                SIR ,
	                SIR_NAME ,
	                SIR_CD ,
	                TIRS_UW_ALAE ,
	                TIRS_UW_ALAE_NAME ,
	                TIRS_UW_ALAE_CD ,
	                RT_BASIS ,
	                RT_BASIS_NAME ,
	                RT_BASIS_CD ,
	                SUNST_CLSE ,
	                SUNST_CLSE_NAME ,
	                SUNST_CLSE_CD ,
	                LOSS_PRD ,
	                LOSS_PRD_NAME ,
	                LOSS_PRD_CD ,
	                LOSS_BASIS ,
	                LOSS_BASIS_NAME ,
	                LOSS_BASIS_CD ,
	                ATTACH_BASIS ,
	                ATTACH_BASIS_NAME ,
	                ATTACH_BASIS_CD ,
	                PREM_ADJ_FREQ ,
	                PREM_ADJ_FREQ_NAME ,
	                PREM_ADJ_FREQ_CD ,
	                TRTY_TYPE ,
	                TRTY_TYPE_NAME ,
	                TRTY_TYPE_CD ,
	                RI_COV ,
	                RI_COV_NAME ,
	                RI_COV_CD ,
	                BRKR_COMPANY ,
	                BRKR_COMPANY_NAME ,
	                BRKR_COMPANY_CD ,
	                BRKR_PARENT_KEY ,
	                BRKR_ADDR_1 ,
	                BRKR_STATUS_FLG ,
	                BRKR_ADDR_3 ,
	                BROKER_NAIC ,
	                BRKR_PHONE ,
	                BRKR_CITY ,
	                BRKR_PROD_KEY ,
	                BRKR_TAX_ID ,
	                BRKR_PROD_NBR ,
	                BRKR_ZIP ,
	                BRKR_ADDR_2 ,
	                BROKER_COUNTRY ,
	                BROKER_STATE ,
	                CONTRACT ,
	                CONTRACT_NAME ,
	                CONTRACT_NBR ,
	                FRNCHS_EST_AMT   ,
	                WRRNT_RSK_PRG ,
	                STOP_PYMNT_FLG ,
	                STOP_PYMNT_TXT ,
	                STOP_PYMNT_DT ,
	                WRRNT_INDSTR_LOSS ,
	                LC_LOSS_RATIO_BGN_PCT ,
	                CANCELED_DT ,
	                OCC_LMT_AMT  ,
	                OCC_LMT_PCT ,
	                LC_LOSS_RATIO_END_PCT ,
	                LC_EXCSS_RT_BGN_PCT ,
	                LC_EXCSS_RT_END_PCT ,
	                PROFIT_COMM_ADJ_FNL_DT ,
	                PROFIT_COMM_ADJ_FREQ ,
	                MGMT_EXP_AFTR ,
	                MGMT_BASE ,
	                OCC_LMT_PCT_PREM ,
	                ANN_AGG_DED_LMT_PCT_PREM,
	                ANN_AGG_DED_AMT_CENT_PCT  ,
	                INDXN_CLSE_TYPE ,
	                PROFIT_COMM_TYP ,
	                COMM_PCT  ,
	                PROFIT_COMM_ADJ_FRST_DT ,
	                OCC_LMT_AWAC_AMT  ,
	                ANN_AGG_DED_LMT_DESC ,
	                ANN_AGG_DED_AWAC_AMT  ,
	                ANN_AGG_DED_LMT_AMT  ,
	                INDXN_CLSE_MRGN ,
	                INDXN_CLSE_INDX_NM ,
	                INDXN_CLSE_CURR ,
	                CUR_LR_CAP_LMT_PCT ,
	                CUR_LR_CAP_LMT_PCT_PREM  ,
	                CUR_LR_AMT_CENT_PCT ,
	                CANCELED_BY ,
	                CANCELED_RSN ,
	                ACTIVE_DT ,
	                REACTIVE_DT ,
	                TERM_CONTNS ,
	                CANCELBLE_DAYS ,
	                CANCELBLE_FREQ ,
	                ANN_AGG_DED_LMT_PCT  ,
	                PNOC_BY ,
	                AGG_LMT_DESC ,
	                GRP_NAME ,
	                CUR_LR_CAP_LMT_DESC ,
	                CUR_LR_CAP_LMT_AMT  ,
	                AGG_LMT_PCT_PREM ,
	                OCC_LMT_DESC ,
	                AGG_LMT_AMT ,
	                AGG_LMT_PCT ,
	                AGG_LMT_AWAC_AMT ,
	                SOB_RETRO_FAC_PCT ,
	                SOB_TRTY_PCT ,
	                SOB_DIRECT_PRM_PCT ,
	                SOB_TOTAL_PCT ,
	                AWAC_LND_REFR ,
	                PSAC_NBR ,
	                LIRMA_BUS ,
	                AUTHRZD_LN_PCT  ,
	                EST_SGND_LN_PCT  ,
	                ACTL_SGND_LN ,
	                ASSTD_TRTY_NBR ,
	                US_COAST ,
	                CLMS_PROCSS_CLM_DEPT ,
	                INCL_WORKERS_COMP ,
	                ACTL_REV ,
	                OCC_LMT_AMT_CENT_PCT  ,
	                INRNG_RI ,
	                AUTO_CALC_UNERND_PREM ,
	                ASSM_LIAB_CUT ,
	                REV_QUAL_CNTRL ,
	                ACCMD_BUS ,
	                UNUSL_LOSS_LMTNS ,
	                AWAC_LEAD ,
	                SOB_RETRO_PCT ,
	                UNDERWRITING_YEAR,
	                TIRS_UW_VER_NBR ,
	                RENEW_SUBMSS ,
	                CRTD ,
	                LAST_UPDT ,
	                CUR_LR_AWAC_AMT ,
	                FRNCHS_MIN_AMT ,
	                FRNCHS_MAX_AMT ,
	                AGG_LMT_AMT_CENT_PCT ,
	                LC_CDNG_CMP_TKBK_BEG ,
	                LP_LOSS_RATIO_BEG_PCT ,
	                LP_LOSS_RATIO_END ,
	                LLOYDS_BOX ,
	                SGND_LN_SLIP_ORD_PCT ,
	                SLIP_ORDR_PCT ,
	                DWNGRD_CLSE ,
	                RTNG_AGNCY_TRIG ,
	                TWO_WAY_TRIG ,
	                THRSH ,
	                TIME_PRD ,
	                CDNG_COMPANY_REF ,
	                CDNG_COMPANY_CONT ,
	                BRKR_REF ,
	                BRKR_CONT ,
	                BILL_COMPANY_REF ,
	                BILL_COMPANY_CONT ,
	                INCEPT_DT ,
	                EFF_DT ,
	                EXP_DT ,
	                LP_CDNG_CMP_TKBK_BEG_PCT ,
	                XPL_DESC ,
	                XPL_OCC_LMT ,
	                XPL_PCT ,
	                XPL_ANN_AGG,
	                ECO_DESC ,
	                ECO_OCC_LMT,
	                ECO_PCT ,
	                ECO_ANN_AGG ,
	                INDXN_CLSE_INDX ,
	                INDXN_CLSE_DT ,
	                TERMS_TRD_DT ,
	                LAST_UW_AUDIT_DT ,
	                MULTI_YR_FROM ,
	                MULTI_YR_TO ,
	                LMT_CURR_CD ,
	                LMT_CURR_NAME ,
	                PLCY_SRC ,
	                CONTRACT_REFERENCE ,
	                FINANCIAL_LOB ,
	                LMT_EXCHANGE_RATE ,
	                CNTRCT_SEC ,
	                SECTION_STATUS ,
	                SECTION_REFERENCE ,
	                DEPT ,
	                DEPT_NAME ,
	                DEPT_CD ,
	                BRCH_GRP_PARENT ,
	                BRKRGRP_PARENT
                  ,source_key
                )
               SELECT  2 AS contract_level ,
                        acs.old_be_id AS be_id ,
                        acs.start_date AS START_DATE ,
                        '12/31/9999' AS END_DATE 
                      , mc.SUB_DEPT
                      , mc.SUB_DEPT_NAME
                      , mc.SUB_DEPT_CD
                      , mc.BRKR_PARENT_COMP  -- uncoded for ob
                      , mc.BRKR_PARENT_CD  -- uncoded for ob
                      , mc.BRKR_PARENT_COMP_NAME  -- uncoded for ob
                      , mc.DIV
                      , mc.DIV_NAME
                      , mc.DIV_CD
                      , mc.ACCML_RSK  -- uncoded for ob
                      , mc.ACCML_RSK_NAME  -- uncoded for ob
                      , mc.ACCML_RSK_CD  -- uncoded for ob

                      , mc.LAST_UPDT_USER  -- uncoded for ob
                      , mc.LAST_UPDT_USER_NAME  -- uncoded for ob
                      , mc.LAST_UPDT_USER_CD  -- uncoded for ob

                      , mc.VAT  -- uncoded for ob
                      , mc.VAT_NAME  -- uncoded for ob
                      , mc.VAT_CD  -- uncoded for ob

                      , mc.CNTRCT_PRTY  -- uncoded for ob
                      , mc.CNTRCT_PRTY_NAME  -- uncoded for ob
                      , mc.CNTRCT_PRTY_CD  -- uncoded for ob

                      , mc.COMPANY_DOMICILE
                      , mc.COMPANY_DOMICILE_NAME
                      , mc.CTRY_CD

                      , mc.MGA_COMPANY  -- uncoded for ob
                      , mc.MGA_COMPANY_NAME  -- uncoded for ob
                      , mc.MGA_COMPANY_CD  -- uncoded for ob

                      , mc.MGA_PROD_KEY  -- uncoded for ob
                      , mc.MGA_ADDR_2  -- uncoded for ob
                      , mc.MGA_TAX_ID  -- uncoded for ob
                      , mc.MGA_CITY  -- uncoded for ob
                      , mc.MGA_ADDR_3  -- uncoded for ob
                      , mc.MGA_NAIC  -- uncoded for ob
                      , mc.MGA_ADDR_1  -- uncoded for ob
                      , mc.MGA_ZIP  -- uncoded for ob
                      , mc.MGA_PHONE  -- uncoded for ob
                      , mc.MGA_STATUS_FLG  -- uncoded for ob
                      , mc.MGA_PROD_NBR  -- uncoded for ob
                      , mc.MGA_PARENT_KEY  -- uncoded for ob

                      , mc.BILL_COMPANY
                      , mc.BILL_COMPANY_NAME
                      , mc.BILL_COMPANY_CD
                      , mc.BILL_ADDR_1
                      , mc.BILL_PARENT_KEY
                      , mc.BILL_PROD_NBR
                      , mc.BILL_NAIC
                      , mc.BILL_TAX_ID
                      , mc.BILL_PHONE
                      , mc.BILL_ZIP
                      , mc.BILL_CITY
                      , mc.BILL_STATUS_FLG
                      , mc.BILL_PROD_KEY
                      , mc.BILL_ADDR_2
                      , mc.BILL_ADDR_3
                      , mc.CEDNG_COMPANY
                      , mc.CEDNG_COMPANY_NAME
                      , mc.CEDNG_COMPANY_CD
                      , mc.CEDNG_NAIC
                      , mc.CEDNG_PROD_KEY
                      , mc.CEDNG_PROD_NBR
                      , mc.CEDNG_TAX_ID
                      , mc.CEDNG_CITY
                      , mc.CEDNG_ADDR_3
                      , mc.CEDNG_STATUS_FLG
                      , mc.CEDNG_PARENT_KEY
                      , mc.CEDNG_ADDR_2
                      , mc.CEDNG_ADDR_1
                      , mc.CEDNG_PHONE
                      , mc.CEDNG_ZIP
                      , mc.CEDING_COUNTRY
                      , mc.CEDING_STATE

                      , mc.TRTY_FAC
                      , mc.TRTY_FAC_NAME
                      , mc.TRTY_FAC_CD

                      , mc.TIRS_UW_ASSM_CEDED
                      , mc.TIRS_UW_ASSM_CEDED_NAME
                      , mc.TIRS_UW_ASSM_CEDED_CD

                      , mc.PRO_RATA_XOL
                      , mc.PRO_RATA_XOL_NAME
                      , mc.PRO_RATA_XOL_CD

                      , mc.DFND_ACT_EXPOS  -- uncoded for ob
                      , mc.DFND_ACT_EXPOS_NAME  -- uncoded for ob
                      , mc.DFND_ACT_EXPOS_CD  -- uncoded for ob

                      , mc.SCHDL_COMPANY  -- uncoded for ob
                      , mc.SCHDL_COMPANY_NAME  -- uncoded for ob
                      , mc.SCHDL_COMPANY_CD  -- uncoded for ob
                      , mc.SCHDL_PARENT_KEY  -- uncoded for ob
                      , mc.SCHDL_STATUS_FLG  -- uncoded for ob
                      , mc.SCHDL_ZIP  -- uncoded for ob
                      , mc.SCHDL_NAIC  -- uncoded for ob
                      , mc.SCHDL_TAX_ID  -- uncoded for ob
                      , mc.SCHDL_PROD_NBR  -- uncoded for ob
                      , mc.SCHDL_ADDR_1  -- uncoded for ob
                      , mc.SCHDL_PHONE  -- uncoded for ob
                      , mc.SCHDL_PROD_KEY  -- uncoded for ob
                      , mc.SCHDL_CITY  -- uncoded for ob
                      , mc.SCHDL_ADDR_3  -- uncoded for ob
                      , mc.SCHDL_ADDR_2  -- uncoded for ob

                      , mc.TRROR_EXPOS  -- uncoded for ob
                      , mc.TRROR_EXPOS_NAME  -- uncoded for ob
                      , mc.TRROR_EXPOS_CD  -- uncoded for ob

                      , mc.CLM_TPA_COMPANY  -- uncoded for ob
                      , mc.CLM_TPA_COMPANY_NAME  -- uncoded for ob
                      , mc.CLM_TPA_COMPANY_CD  -- uncoded for ob
                      , mc.CLM_TPA_PROD_KEY  -- uncoded for ob
                      , mc.CLM_TPA_NAIC  -- uncoded for ob
                      , mc.CLM_TPA_PARENT_KEY  -- uncoded for ob
                      , mc.CLM_TPA_CITY  -- uncoded for ob
                      , mc.CLM_TPA_ADDR_2  -- uncoded for ob
                      , mc.CLM_TPA_ZIP  -- uncoded for ob
                      , mc.CLM_TPA_TAX_ID  -- uncoded for ob
                      , mc.CLM_TPA_ADDR_3  -- uncoded for ob
                      , mc.CLM_TPA_STATUS_FLG  -- uncoded for ob
                      , mc.CLM_TPA_PROD_NBR  -- uncoded for ob
                      , mc.CLM_TPA_PHONE  -- uncoded for ob
                      , mc.CLM_TPA_ADDR_1  -- uncoded for ob

                      , mc.RPT_OFF
                      , mc.RPT_OFF_NAME
                      , mc.RPT_OFF_CD

                      , mc.Y2K_EXPOS  -- uncoded for ob
                      , mc.Y2K_EXPOS_NAME  -- uncoded for ob
                      , mc.Y2K_EXPOS_CD  -- uncoded for ob

                      , mc.EXPOS
                      , mc.EXPOS_NAME
                      , mc.EXPOS_CD

                      , mc.NBC_EXPOS  -- uncoded for ob
                      , mc.NBC_EXPOS_NAME  -- uncoded for ob
                      , mc.NBC_EXPOS_CD  -- uncoded for ob

                      , mc.EXPOS_TERR  -- uncoded for ob
                      , mc.NBC_EXPOS_NAME  -- uncoded for ob
                      , mc.EXPOS_TERR_CD  -- uncoded for ob

                      , mc.CUR_UW
                      , mc.CUR_UW_NAME
                      , mc.CUR_UW_CD

                      , mc.ORIG_UW
                      , mc.ORIG_UW_NAME
                      , mc.ORIG_UW_CD

                      , mc.CNTRCT_TYP
                      , mc.CNTRCT_TYP_NAME
                      , mc.CNTRCT_TYP_CD

                      , mc.CNTRCT_STATUS
                      , mc.CNTRCT_STATUS_NAME
                      , mc.CNTRCT_STATUS_CD

                      , mc.NEW_RENW
                      , mc.NEW_RENW_NAME
                      , mc.NEW_RENW_CD

                      , '12255639' AS LYR  -- uncoded for ob
                      , 'Uncoded' AS LYR_NAME  -- uncoded for ob
                      , '-9999' AS LYR_CD  -- uncoded for ob

                      , '12259314' AS SIR  -- uncoded for ob
                      , 'Uncoded' AS SIR_NAME  -- uncoded for ob
                      , '-9999' AS SIR_CD  -- uncoded for ob

                      , '12261114' AS TIRS_UW_ALAE  -- uncoded for ob
                      , 'Uncoded' AS TIRS_UW_ALAE_NAME  -- uncoded for ob
                      , '-9999' AS TIRS_UW_ALAE_CD  -- uncoded for ob

                      , rtb.old_BE_ID RT_BASIS
                      , rtb.BE_NAME RT_BASIS_NAME
                      , cs.RT_BASIS_CD

                      , '12259344' AS SUNST_CLSE  -- uncoded for ob
                      , 'Uncoded' AS SUNST_CLSE_NAME  -- uncoded for ob
                      , '-9999' AS SUNST_CLSE_CD  -- uncoded for ob

                      , '12255754' AS LOSS_PRD  -- uncoded for ob
                      , 'Uncoded' AS LOSS_PRD_NAME  -- uncoded for ob
                      , '-9999' AS LOSS_PRD_CD  -- uncoded for ob

                      , '12255714' AS LOSS_BASIS  -- uncoded for ob
                      , 'Uncoded' AS LOSS_BASIS_NAME  -- uncoded for ob
                      , '-9999' AS LOSS_BASIS_CD  -- uncoded for ob

                      , aab.old_BE_ID AS ATTACH_BASIS  -- uncoded for ob
                      , aab.BE_NAME AS ATTACH_BASIS_NAME  -- uncoded for ob
                      , aab.ATTACH_BASIS_CD  -- uncoded for ob

                      , '12256039' AS PREM_ADJ_FREQ  -- uncoded for ob
                      , 'Uncoded' AS PREM_ADJ_FREQ_NAME  -- uncoded for ob
                      , '-9999' AS PREM_ADJ_FREQ_CD  -- uncoded for ob

                      , att.old_BE_ID AS TRTY_TYPE  -- uncoded for ob
                      , att.BE_NAME AS TRTY_TYPE_NAME  -- uncoded for ob
                      , att.TRTY_TYPE_CD  -- uncoded for ob

                      , ric.old_BE_ID AS RI_COV  -- uncoded for ob
                      , ric.BE_NAME AS RI_COV_NAME  -- uncoded for ob
                      , ric.RI_COV_CD  -- uncoded for ob

                      , mc.BRKR_COMPANY
                      , mc.BRKR_COMPANY_NAME
                      , mc.BRKR_COMPANY_CD
                      , mc.BRKR_PARENT_KEY
                      , mc.BRKR_ADDR_1
                      , mc.BRKR_STATUS_FLG
                      , mc.BRKR_ADDR_3
                      , mc.BROKER_NAIC
                      , mc.BRKR_PHONE
                      , mc.BRKR_CITY
                      , mc.BRKR_PROD_KEY
                      , mc.BRKR_TAX_ID
                      , mc.BRKR_PROD_NBR
                      , mc.BRKR_ZIP
                      , mc.BRKR_ADDR_2
                      , mc.BROKER_COUNTRY
                      , mc.BROKER_STATE

                      , mc.CONTRACT
                      , mc.CONTRACT_NAME
                      , mc.CONTRACT_NBR

                      , mc.FRNCHS_EST_AMT
                      , mc.WRRNT_RSK_PRG
                      , mc.STOP_PYMNT_FLG
                      , mc.STOP_PYMNT_TXT
                      , mc.STOP_PYMNT_DT
                      , mc.WRRNT_INDSTR_LOSS
                      , mc.LC_LOSS_RATIO_BGN_PCT
                      , mc.CANCELED_DT
                      , mc.OCC_LMT_AMT
                      , mc.OCC_LMT_PCT
                      , mc.LC_LOSS_RATIO_END_PCT
                      , mc.LC_EXCSS_RT_BGN_PCT
                      , mc.LC_EXCSS_RT_END_PCT
                      , mc.PROFIT_COMM_ADJ_FNL_DT
                      , mc.PROFIT_COMM_ADJ_FREQ
                      , mc.MGMT_EXP_AFTR
                      , mc.MGMT_BASE
                      , mc.OCC_LMT_PCT_PREM
                      , mc.ANN_AGG_DED_LMT_PCT_PREM
                      , mc.ANN_AGG_DED_AMT_CENT_PCT
                      , mc.INDXN_CLSE_TYPE
                      , mc.PROFIT_COMM_TYP
                      , mc.COMM_PCT
                      , mc.PROFIT_COMM_ADJ_FRST_DT
                      , mc.OCC_LMT_AWAC_AMT
                      , mc.ANN_AGG_DED_LMT_DESC
                      , mc.ANN_AGG_DED_AWAC_AMT
                      , mc.ANN_AGG_DED_LMT_AMT
                      , mc.INDXN_CLSE_MRGN
                      , mc.INDXN_CLSE_INDX_NM
                      , mc.INDXN_CLSE_CURR
                      , mc.CUR_LR_CAP_LMT_PCT
                      , mc.CUR_LR_CAP_LMT_PCT_PREM
                      , mc.CUR_LR_AMT_CENT_PCT
                      , mc.CANCELED_BY
                      , mc.CANCELED_RSN
                      , mc.ACTIVE_DT
                      , mc.REACTIVE_DT
                      , mc.TERM_CONTNS
                      , mc.CANCELBLE_DAYS
                      , mc.CANCELBLE_FREQ
                      , mc.ANN_AGG_DED_LMT_PCT
                      , mc.PNOC_BY
                      , mc.AGG_LMT_DESC
                      , mc.GRP_NAME
                      , mc.CUR_LR_CAP_LMT_DESC
                      , mc.CUR_LR_CAP_LMT_AMT
                      , mc.AGG_LMT_PCT_PREM
                      , mc.OCC_LMT_DESC
                      , mc.AGG_LMT_AMT
                      , mc.AGG_LMT_PCT
                      , mc.AGG_LMT_AWAC_AMT
                      , mc.SOB_RETRO_FAC_PCT
                      , mc.SOB_TRTY_PCT
                      , mc.SOB_DIRECT_PRM_PCT
                      , mc.SOB_TOTAL_PCT
                      , mc.AWAC_LND_REFR
                      , mc.PSAC_NBR
                      , mc.LIRMA_BUS
                      , mc.AUTHRZD_LN_PCT
                      , mc.EST_SGND_LN_PCT
                      , mc.ACTL_SGND_LN
                      , mc.ASSTD_TRTY_NBR
                      , mc.US_COAST
                      , mc.CLMS_PROCSS_CLM_DEPT
                      , mc.INCL_WORKERS_COMP
                      , mc.ACTL_REV
                      , mc.OCC_LMT_AMT_CENT_PCT
                      , mc.INRNG_RI
                      , mc.AUTO_CALC_UNERND_PREM
                      , mc.ASSM_LIAB_CUT
                      , mc.REV_QUAL_CNTRL
                      , mc.ACCMD_BUS
                      , mc.UNUSL_LOSS_LMTNS
                      , mc.AWAC_LEAD
                      , mc.SOB_RETRO_PCT
                      , mc.UNDERWRITING_YEAR
                      , mc.TIRS_UW_VER_NBR
                      , mc.RENEW_SUBMSS
                      , mc.CRTD
                      , mc.LAST_UPDT
                      , mc.CUR_LR_AWAC_AMT
                      , mc.FRNCHS_MIN_AMT
                      , mc.FRNCHS_MAX_AMT
                      , mc.AGG_LMT_AMT_CENT_PCT
                      , mc.LC_CDNG_CMP_TKBK_BEG
                      , mc.LP_LOSS_RATIO_BEG_PCT
                      , mc.LP_LOSS_RATIO_END
                      , mc.LLOYDS_BOX
                      , mc.SGND_LN_SLIP_ORD_PCT
                      , mc.SLIP_ORDR_PCT
                      , mc.DWNGRD_CLSE
                      , mc.RTNG_AGNCY_TRIG
                      , mc.TWO_WAY_TRIG
                      , mc.THRSH
                      , mc.TIME_PRD
                      , mc.CDNG_COMPANY_REF
                      , mc.CDNG_COMPANY_CONT
                      , mc.BRKR_REF
                      , mc.BRKR_CONT
                      , mc.BILL_COMPANY_REF
                      , mc.BILL_COMPANY_CONT
                      , mc.INCEPT_DT
                      , mc.EFF_DT
                      , mc.EXP_DT
                      , mc.LP_CDNG_CMP_TKBK_BEG_PCT
                      , mc.XPL_DESC
                      , mc.XPL_OCC_LMT
                      , mc.XPL_PCT
                      , mc.XPL_ANN_AGG
                      , mc.ECO_DESC
                      , mc.ECO_OCC_LMT
                      , mc.ECO_PCT
                      , mc.ECO_ANN_AGG
                      , mc.INDXN_CLSE_INDX
                      , mc.INDXN_CLSE_DT
                      , mc.TERMS_TRD_DT
                      , mc.LAST_UW_AUDIT_DT
                      , mc.MULTI_YR_FROM
                      , mc.MULTI_YR_TO
                      , mc.LMT_CURR_CD
                      , mc.LMT_CURR_NAME
                      , mc.PLCY_SRC
                      , mc.CONTRACT_REFERENCE
                      , mc.FINANCIAL_LOB
                      , mc.LMT_EXCHANGE_RATE
                      , acs.old_BE_ID AS CNTRCT_SEC
                      , acs.SECTION_STATUS
                      , acs.SECTION_REFERENCE
                      , mc.DEPT
                      , mc.DEPT_NAME
                      , mc.DEPT_CD
                      , mc.BRCH_GRP_PARENT
                      , mc.BRKRGRP_PARENT
                        ,1 AS source_key  -- openbox
						FROM edw_staging.openbox.ContractSection cs
                            JOIN AW_STG.cognos.map_contract mc ON mc.CONTRACT_NBR = cs.CONTRACT_NBR  
                                                            AND mc.contract_level = 1
                                                            --AND c.END_DATE = '9999-12-31'	--??
            JOIN EDW_PREPROD.cognos.ATT_CNTRCT_SEC acs
             ON acs.CNTRCT_SEC_NBR = cs.CNTRCT_SEC_NBR
             AND acs.end_date > @run_date
             AND acs.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_ATTACH_BASIS aab
             ON aab.ATTACH_BASIS_CD = cs.ATTACH_BASIS_CD
             AND aab.end_date > @run_date
             AND aab.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_TRTY_TYPE att
             ON att.TRTY_TYPE_CD = cs.TRTY_TYPE_CD
             AND att.end_date > @run_date
             AND att.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_RI_COV ric
             ON ric.RI_COV_CD = cs.RI_COV_CD
             AND ric.end_date > @run_date
             AND ric.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_RT_BASIS rtb
             ON rtb.RT_BASIS_CD = cs.RT_BASIS_CD
             AND rtb.end_date > @run_date
             AND rtb.start_date <= @run_date




---------------------------
---  Set hash_value
---------------------------
            UPDATE  AW_STG.cognos.map_contract
            SET     hash_value = HASHBYTES('SHA1',
	                + ISNULL(RTRIM(SUB_DEPT), '')
	                + ISNULL(RTRIM(SUB_DEPT_NAME), '')
	                + ISNULL(RTRIM(SUB_DEPT_CD), '')
	                + ISNULL(RTRIM(BRKR_PARENT_COMP), '')
	                + ISNULL(RTRIM(BRKR_PARENT_CD), '')
	                + ISNULL(RTRIM(BRKR_PARENT_COMP_NAME), '')
	                + ISNULL(RTRIM(DIV), '')
	                + ISNULL(RTRIM(DIV_NAME), '')
	                + ISNULL(RTRIM(DIV_CD), '')
	                + ISNULL(RTRIM(ACCML_RSK), '')
	                + ISNULL(RTRIM(ACCML_RSK_NAME), '')
	                + ISNULL(RTRIM(ACCML_RSK_CD), '')
	                + ISNULL(RTRIM(LAST_UPDT_USER), '')
	                + ISNULL(RTRIM(LAST_UPDT_USER_NAME), '')
	                + ISNULL(RTRIM(LAST_UPDT_USER_CD), '')
	                + ISNULL(RTRIM(VAT), '')
	                + ISNULL(RTRIM(VAT_NAME), '')
	                + ISNULL(RTRIM(VAT_CD), '')
	                + ISNULL(RTRIM(CNTRCT_PRTY), '')
	                + ISNULL(RTRIM(CNTRCT_PRTY_NAME), '')
	                + ISNULL(RTRIM(CNTRCT_PRTY_CD), '')
	                + ISNULL(RTRIM(COMPANY_DOMICILE), '')
	                + ISNULL(RTRIM(COMPANY_DOMICILE_NAME), '')
	                + ISNULL(RTRIM(CTRY_CD), '')
	                + ISNULL(RTRIM(MGA_COMPANY), '')
	                + ISNULL(RTRIM(MGA_COMPANY_NAME), '')
	                + ISNULL(RTRIM(MGA_COMPANY_CD), '')
	                + ISNULL(RTRIM(MGA_PROD_KEY), '')
	                + ISNULL(RTRIM(MGA_ADDR_2), '')
	                + ISNULL(RTRIM(MGA_TAX_ID), '')
	                + ISNULL(RTRIM(MGA_CITY), '')
	                + ISNULL(RTRIM(MGA_ADDR_3), '')
	                + ISNULL(RTRIM(MGA_NAIC), '')
	                + ISNULL(RTRIM(MGA_ADDR_1), '')
	                + ISNULL(RTRIM(MGA_ZIP), '')
	                + ISNULL(RTRIM(MGA_PHONE), '')
	                + ISNULL(RTRIM(MGA_STATUS_FLG), '')
	                + ISNULL(RTRIM(MGA_PROD_NBR), '')
	                + ISNULL(RTRIM(MGA_PARENT_KEY), '')
	                + ISNULL(RTRIM(BILL_COMPANY), '')
	                + ISNULL(RTRIM(BILL_COMPANY_NAME), '')
	                + ISNULL(RTRIM(BILL_COMPANY_CD), '')
	                + ISNULL(RTRIM(BILL_ADDR_1), '')
	                + ISNULL(RTRIM(BILL_PARENT_KEY), '')
	                + ISNULL(RTRIM(BILL_PROD_NBR), '')
	                + ISNULL(RTRIM(BILL_NAIC), '')
	                + ISNULL(RTRIM(BILL_TAX_ID), '')
	                + ISNULL(RTRIM(BILL_PHONE), '')
	                + ISNULL(RTRIM(BILL_ZIP), '')
	                + ISNULL(RTRIM(BILL_CITY), '')
	                + ISNULL(RTRIM(BILL_STATUS_FLG), '')
	                + ISNULL(RTRIM(BILL_PROD_KEY), '')
	                + ISNULL(RTRIM(BILL_ADDR_2), '')
	                + ISNULL(RTRIM(BILL_ADDR_3), '')
	                + ISNULL(RTRIM(CEDNG_COMPANY), '')
	                + ISNULL(RTRIM(CEDNG_COMPANY_NAME), '')
	                + ISNULL(RTRIM(CEDNG_COMPANY_CD), '')
	                + ISNULL(RTRIM(CEDNG_NAIC), '')
	                + ISNULL(RTRIM(CEDNG_PROD_KEY), '')
	                + ISNULL(RTRIM(CEDNG_PROD_NBR), '')
	                + ISNULL(RTRIM(CEDNG_TAX_ID), '')
	                + ISNULL(RTRIM(CEDNG_CITY), '')
	                + ISNULL(RTRIM(CEDNG_ADDR_3), '')
	                + ISNULL(RTRIM(CEDNG_STATUS_FLG), '')
	                + ISNULL(RTRIM(CEDNG_PARENT_KEY), '')
	                + ISNULL(RTRIM(CEDNG_ADDR_2), '')
	                + ISNULL(RTRIM(CEDNG_ADDR_1), '')
	                + ISNULL(RTRIM(CEDNG_PHONE), '')
	                + ISNULL(RTRIM(CEDNG_ZIP), '')
	                + ISNULL(RTRIM(CEDING_COUNTRY), '')
	                + ISNULL(RTRIM(CEDING_STATE), '')
	                + ISNULL(RTRIM(TRTY_FAC), '')
	                + ISNULL(RTRIM(TRTY_FAC_NAME), '')
	                + ISNULL(RTRIM(TRTY_FAC_CD), '')
	                + ISNULL(RTRIM(TIRS_UW_ASSM_CEDED), '')
	                + ISNULL(RTRIM(TIRS_UW_ASSM_CEDED_NAME), '')
	                + ISNULL(RTRIM(TIRS_UW_ASSM_CEDED_CD), '')
	                + ISNULL(RTRIM(PRO_RATA_XOL), '')
	                + ISNULL(RTRIM(PRO_RATA_XOL_NAME), '')
	                + ISNULL(RTRIM(PRO_RATA_XOL_CD), '')
	                + ISNULL(RTRIM(DFND_ACT_EXPOS), '')
	                + ISNULL(RTRIM(DFND_ACT_EXPOS_NAME), '')
	                + ISNULL(RTRIM(DFND_ACT_EXPOS_CD), '')
	                + ISNULL(RTRIM(SCHDL_COMPANY), '')
	                + ISNULL(RTRIM(SCHDL_COMPANY_NAME), '')
	                + ISNULL(RTRIM(SCHDL_COMPANY_CD), '')
	                + ISNULL(RTRIM(SCHDL_PARENT_KEY), '')
	                + ISNULL(RTRIM(SCHDL_STATUS_FLG), '')
	                + ISNULL(RTRIM(SCHDL_ZIP), '')
	                + ISNULL(RTRIM(SCHDL_NAIC), '')
	                + ISNULL(RTRIM(SCHDL_TAX_ID), '')
	                + ISNULL(RTRIM(SCHDL_PROD_NBR), '')
	                + ISNULL(RTRIM(SCHDL_ADDR_1), '')
	                + ISNULL(RTRIM(SCHDL_PHONE), '')
	                + ISNULL(RTRIM(SCHDL_PROD_KEY), '')
	                + ISNULL(RTRIM(SCHDL_CITY), '')
	                + ISNULL(RTRIM(SCHDL_ADDR_3), '')
	                + ISNULL(RTRIM(SCHDL_ADDR_2), '')
	                + ISNULL(RTRIM(TRROR_EXPOS), '')
	                + ISNULL(RTRIM(TRROR_EXPOS_NAME), '')
	                + ISNULL(RTRIM(TRROR_EXPOS_CD), '')
	                + ISNULL(RTRIM(CLM_TPA_COMPANY), '')
	                + ISNULL(RTRIM(CLM_TPA_COMPANY_NAME), '')
	                + ISNULL(RTRIM(CLM_TPA_COMPANY_CD), '')
	                + ISNULL(RTRIM(CLM_TPA_PROD_KEY), '')
	                + ISNULL(RTRIM(CLM_TPA_NAIC), '')
	                + ISNULL(RTRIM(CLM_TPA_PARENT_KEY), '')
	                + ISNULL(RTRIM(CLM_TPA_CITY), '')
	                + ISNULL(RTRIM(CLM_TPA_ADDR_2), '')
	                + ISNULL(RTRIM(CLM_TPA_ZIP), '')
	                + ISNULL(RTRIM(CLM_TPA_TAX_ID), '')
	                + ISNULL(RTRIM(CLM_TPA_ADDR_3), '')
	                + ISNULL(RTRIM(CLM_TPA_STATUS_FLG), '')
	                + ISNULL(RTRIM(CLM_TPA_PROD_NBR), '')
	                + ISNULL(RTRIM(CLM_TPA_PHONE), '')
	                + ISNULL(RTRIM(CLM_TPA_ADDR_1), '')
	                + ISNULL(RTRIM(RPT_OFF), '')
	                + ISNULL(RTRIM(RPT_OFF_NAME), '')
	                + ISNULL(RTRIM(RPT_OFF_CD), '')
	                + ISNULL(RTRIM(Y2K_EXPOS), '')
	                + ISNULL(RTRIM(Y2K_EXPOS_NAME), '')
	                + ISNULL(RTRIM(Y2K_EXPOS_CD), '')
	                + ISNULL(RTRIM(EXPOS), '')
	                + ISNULL(RTRIM(EXPOS_NAME), '')
	                + ISNULL(RTRIM(EXPOS_CD), '')
	                + ISNULL(RTRIM(NBC_EXPOS), '')
	                + ISNULL(RTRIM(NBC_EXPOS_NAME), '')
	                + ISNULL(RTRIM(NBC_EXPOS_CD), '')
	                + ISNULL(RTRIM(EXPOS_TERR), '')
	                + ISNULL(RTRIM(EXPOS_TERR_NAME), '')
	                + ISNULL(RTRIM(EXPOS_TERR_CD), '')
	                + ISNULL(RTRIM(CUR_UW), '')
	                + ISNULL(RTRIM(CUR_UW_NAME), '')
	                + ISNULL(RTRIM(CUR_UW_CD), '')
	                + ISNULL(RTRIM(ORIG_UW), '')
	                + ISNULL(RTRIM(ORIG_UW_NAME), '')
	                + ISNULL(RTRIM(ORIG_UW_CD), '')
	                + ISNULL(RTRIM(CNTRCT_TYP), '')
	                + ISNULL(RTRIM(CNTRCT_TYP_NAME), '')
	                + ISNULL(RTRIM(CNTRCT_TYP_CD), '')
	                + ISNULL(RTRIM(CNTRCT_STATUS), '')
	                + ISNULL(RTRIM(CNTRCT_STATUS_NAME), '')
	                + ISNULL(RTRIM(CNTRCT_STATUS_CD), '')
	                + ISNULL(RTRIM(NEW_RENW), '')
	                + ISNULL(RTRIM(NEW_RENW_NAME), '')
	                + ISNULL(RTRIM(NEW_RENW_CD), '')
	                + ISNULL(RTRIM(LYR), '')
	                + ISNULL(RTRIM(LYR_NAME), '')
	                + ISNULL(RTRIM(LYR_CD), '')
	                + ISNULL(RTRIM(SIR), '')
	                + ISNULL(RTRIM(SIR_NAME), '')
	                + ISNULL(RTRIM(SIR_CD), '')
	                + ISNULL(RTRIM(TIRS_UW_ALAE), '')
	                + ISNULL(RTRIM(TIRS_UW_ALAE_NAME), '')
	                + ISNULL(RTRIM(TIRS_UW_ALAE_CD), '')
	                + ISNULL(RTRIM(RT_BASIS), '')
	                + ISNULL(RTRIM(RT_BASIS_NAME), '')
	                + ISNULL(RTRIM(RT_BASIS_CD), '')
	                + ISNULL(RTRIM(SUNST_CLSE), '')
	                + ISNULL(RTRIM(SUNST_CLSE_NAME), '')
	                + ISNULL(RTRIM(SUNST_CLSE_CD), '')
	                + ISNULL(RTRIM(LOSS_PRD), '')
	                + ISNULL(RTRIM(LOSS_PRD_NAME), '')
	                + ISNULL(RTRIM(LOSS_PRD_CD), '')
	                + ISNULL(RTRIM(LOSS_BASIS), '')
	                + ISNULL(RTRIM(LOSS_BASIS_NAME), '')
	                + ISNULL(RTRIM(LOSS_BASIS_CD), '')
	                + ISNULL(RTRIM(ATTACH_BASIS), '')
	                + ISNULL(RTRIM(ATTACH_BASIS_NAME), '')
	                + ISNULL(RTRIM(ATTACH_BASIS_CD), '')
	                + ISNULL(RTRIM(PREM_ADJ_FREQ), '')
	                + ISNULL(RTRIM(PREM_ADJ_FREQ_NAME), '')
	                + ISNULL(RTRIM(PREM_ADJ_FREQ_CD), '')
	                + ISNULL(RTRIM(TRTY_TYPE), '')
	                + ISNULL(RTRIM(TRTY_TYPE_NAME), '')
	                + ISNULL(RTRIM(TRTY_TYPE_CD), '')
	                + ISNULL(RTRIM(RI_COV), '')
	                + ISNULL(RTRIM(RI_COV_NAME), '')
	                + ISNULL(RTRIM(RI_COV_CD), '')
	                + ISNULL(RTRIM(BRKR_COMPANY), '')
	                + ISNULL(RTRIM(BRKR_COMPANY_NAME), '')
	                + ISNULL(RTRIM(BRKR_COMPANY_CD), '')
	                + ISNULL(RTRIM(BRKR_PARENT_KEY), '')
	                + ISNULL(RTRIM(BRKR_ADDR_1), '')
	                + ISNULL(RTRIM(BRKR_STATUS_FLG), '')
	                + ISNULL(RTRIM(BRKR_ADDR_3), '')
	                + ISNULL(RTRIM(BROKER_NAIC), '')
	                + ISNULL(RTRIM(BRKR_PHONE), '')
	                + ISNULL(RTRIM(BRKR_CITY), '')
	                + ISNULL(RTRIM(BRKR_PROD_KEY), '')
	                + ISNULL(RTRIM(BRKR_TAX_ID), '')
	                + ISNULL(RTRIM(BRKR_PROD_NBR), '')
	                + ISNULL(RTRIM(BRKR_ZIP), '')
	                + ISNULL(RTRIM(BRKR_ADDR_2), '')
	                + ISNULL(RTRIM(BROKER_COUNTRY), '')
	                + ISNULL(RTRIM(BROKER_STATE), '')
	                + ISNULL(RTRIM(CONTRACT), '')
	                + ISNULL(RTRIM(CONTRACT_NAME), '')
	                + ISNULL(RTRIM(CONTRACT_NBR), '')
	                + ISNULL(RTRIM(FRNCHS_EST_AMT  ), '')
	                + ISNULL(RTRIM(WRRNT_RSK_PRG), '')
	                + ISNULL(RTRIM(STOP_PYMNT_FLG), '')
	                + ISNULL(RTRIM(STOP_PYMNT_TXT), '')
	                + ISNULL(RTRIM(STOP_PYMNT_DT), '')
	                + ISNULL(RTRIM(WRRNT_INDSTR_LOSS), '')
	                + ISNULL(RTRIM(LC_LOSS_RATIO_BGN_PCT), '')
	                + ISNULL(RTRIM(CANCELED_DT), '')
	                + ISNULL(RTRIM(OCC_LMT_AMT ), '')
	                + ISNULL(RTRIM(OCC_LMT_PCT), '')
	                + ISNULL(RTRIM(LC_LOSS_RATIO_END_PCT), '')
	                + ISNULL(RTRIM(LC_EXCSS_RT_BGN_PCT), '')
	                + ISNULL(RTRIM(LC_EXCSS_RT_END_PCT), '')
	                + ISNULL(RTRIM(PROFIT_COMM_ADJ_FNL_DT), '')
	                + ISNULL(RTRIM(PROFIT_COMM_ADJ_FREQ), '')
	                + ISNULL(RTRIM(MGMT_EXP_AFTR), '')
	                + ISNULL(RTRIM(MGMT_BASE), '')
	                + ISNULL(RTRIM(OCC_LMT_PCT_PREM), '')
	                + ISNULL(RTRIM(ANN_AGG_DED_LMT_PCT_PREM), '')
	                + ISNULL(RTRIM(ANN_AGG_DED_AMT_CENT_PCT ), '')
	                + ISNULL(RTRIM(INDXN_CLSE_TYPE), '')
	                + ISNULL(RTRIM(PROFIT_COMM_TYP), '')
	                + ISNULL(RTRIM(COMM_PCT ), '')
	                + ISNULL(RTRIM(PROFIT_COMM_ADJ_FRST_DT), '')
	                + ISNULL(RTRIM(OCC_LMT_AWAC_AMT ), '')
	                + ISNULL(RTRIM(ANN_AGG_DED_LMT_DESC), '')
	                + ISNULL(RTRIM(ANN_AGG_DED_AWAC_AMT ), '')
	                + ISNULL(RTRIM(ANN_AGG_DED_LMT_AMT ), '')
	                + ISNULL(RTRIM(INDXN_CLSE_MRGN), '')
	                + ISNULL(RTRIM(INDXN_CLSE_INDX_NM), '')
	                + ISNULL(RTRIM(INDXN_CLSE_CURR), '')
	                + ISNULL(RTRIM(CUR_LR_CAP_LMT_PCT), '')
	                + ISNULL(RTRIM(CUR_LR_CAP_LMT_PCT_PREM ), '')
	                + ISNULL(RTRIM(CUR_LR_AMT_CENT_PCT), '')
	                + ISNULL(RTRIM(CANCELED_BY), '')
	                + ISNULL(RTRIM(CANCELED_RSN), '')
	                + ISNULL(RTRIM(ACTIVE_DT), '')
	                + ISNULL(RTRIM(REACTIVE_DT), '')
	                + ISNULL(RTRIM(TERM_CONTNS), '')
	                + ISNULL(RTRIM(CANCELBLE_DAYS), '')
	                + ISNULL(RTRIM(CANCELBLE_FREQ), '')
	                + ISNULL(RTRIM(ANN_AGG_DED_LMT_PCT ), '')
	                + ISNULL(RTRIM(PNOC_BY), '')
	                + ISNULL(RTRIM(AGG_LMT_DESC), '')
	                + ISNULL(RTRIM(GRP_NAME), '')
	                + ISNULL(RTRIM(CUR_LR_CAP_LMT_DESC), '')
	                + ISNULL(RTRIM(CUR_LR_CAP_LMT_AMT ), '')
	                + ISNULL(RTRIM(AGG_LMT_PCT_PREM), '')
	                + ISNULL(RTRIM(OCC_LMT_DESC), '')
	                + ISNULL(RTRIM(AGG_LMT_AMT), '')
	                + ISNULL(RTRIM(AGG_LMT_PCT), '')
	                + ISNULL(RTRIM(AGG_LMT_AWAC_AMT), '')
	                + ISNULL(RTRIM(SOB_RETRO_FAC_PCT), '')
	                + ISNULL(RTRIM(SOB_TRTY_PCT), '')
	                + ISNULL(RTRIM(SOB_DIRECT_PRM_PCT), '')
	                + ISNULL(RTRIM(SOB_TOTAL_PCT), '')
	                + ISNULL(RTRIM(AWAC_LND_REFR), '')
	                + ISNULL(RTRIM(PSAC_NBR), '')
	                + ISNULL(RTRIM(LIRMA_BUS), '')
	                + ISNULL(RTRIM(AUTHRZD_LN_PCT ), '')
	                + ISNULL(RTRIM(EST_SGND_LN_PCT ), '')
	                + ISNULL(RTRIM(ACTL_SGND_LN), '')
	                + ISNULL(RTRIM(ASSTD_TRTY_NBR), '')
	                + ISNULL(RTRIM(US_COAST), '')
	                + ISNULL(RTRIM(CLMS_PROCSS_CLM_DEPT), '')
	                + ISNULL(RTRIM(INCL_WORKERS_COMP), '')
	                + ISNULL(RTRIM(ACTL_REV), '')
	                + ISNULL(RTRIM(OCC_LMT_AMT_CENT_PCT ), '')
	                + ISNULL(RTRIM(INRNG_RI), '')
	                + ISNULL(RTRIM(AUTO_CALC_UNERND_PREM), '')
	                + ISNULL(RTRIM(ASSM_LIAB_CUT), '')
	                + ISNULL(RTRIM(REV_QUAL_CNTRL), '')
	                + ISNULL(RTRIM(ACCMD_BUS), '')
	                + ISNULL(RTRIM(UNUSL_LOSS_LMTNS), '')
	                + ISNULL(RTRIM(AWAC_LEAD), '')
	                + ISNULL(RTRIM(SOB_RETRO_PCT), '')
	                + ISNULL(RTRIM(UNDERWRITING_YEAR), '')
	                + ISNULL(RTRIM(TIRS_UW_VER_NBR), '')
	                + ISNULL(RTRIM(RENEW_SUBMSS), '')
	                + ISNULL(RTRIM(CRTD), '')
	                + ISNULL(RTRIM(LAST_UPDT), '')
	                + ISNULL(RTRIM(CUR_LR_AWAC_AMT), '')
	                + ISNULL(RTRIM(FRNCHS_MIN_AMT), '')
	                + ISNULL(RTRIM(FRNCHS_MAX_AMT), '')
	                + ISNULL(RTRIM(AGG_LMT_AMT_CENT_PCT), '')
	                + ISNULL(RTRIM(LC_CDNG_CMP_TKBK_BEG), '')
	                + ISNULL(RTRIM(LP_LOSS_RATIO_BEG_PCT), '')
	                + ISNULL(RTRIM(LP_LOSS_RATIO_END), '')
	                + ISNULL(RTRIM(LLOYDS_BOX), '')
	                + ISNULL(RTRIM(SGND_LN_SLIP_ORD_PCT), '')
	                + ISNULL(RTRIM(SLIP_ORDR_PCT), '')
	                + ISNULL(RTRIM(DWNGRD_CLSE), '')
	                + ISNULL(RTRIM(RTNG_AGNCY_TRIG), '')
	                + ISNULL(RTRIM(TWO_WAY_TRIG), '')
	                + ISNULL(RTRIM(THRSH), '')
	                + ISNULL(RTRIM(TIME_PRD), '')
	                + ISNULL(RTRIM(CDNG_COMPANY_REF), '')
	                + ISNULL(RTRIM(CDNG_COMPANY_CONT), '')
	                + ISNULL(RTRIM(BRKR_REF), '')
	                + ISNULL(RTRIM(BRKR_CONT), '')
	                + ISNULL(RTRIM(BILL_COMPANY_REF), '')
	                + ISNULL(RTRIM(BILL_COMPANY_CONT), '')
	                + ISNULL(RTRIM(INCEPT_DT), '')
	                + ISNULL(RTRIM(EFF_DT), '')
	                + ISNULL(RTRIM(EXP_DT), '')
	                + ISNULL(RTRIM(LP_CDNG_CMP_TKBK_BEG_PCT), '')
	                + ISNULL(RTRIM(XPL_DESC), '')
	                + ISNULL(RTRIM(XPL_OCC_LMT), '')
	                + ISNULL(RTRIM(XPL_PCT), '')
	                + ISNULL(RTRIM(XPL_ANN_AGG), '')
	                + ISNULL(RTRIM(ECO_DESC), '')
	                + ISNULL(RTRIM(ECO_OCC_LMT), '')
	                + ISNULL(RTRIM(ECO_PCT), '')
	                + ISNULL(RTRIM(ECO_ANN_AGG), '')
	                + ISNULL(RTRIM(INDXN_CLSE_INDX), '')
	                + ISNULL(RTRIM(INDXN_CLSE_DT), '')
	                + ISNULL(RTRIM(TERMS_TRD_DT), '')
	                + ISNULL(RTRIM(LAST_UW_AUDIT_DT), '')
	                + ISNULL(RTRIM(MULTI_YR_FROM), '')
	                + ISNULL(RTRIM(MULTI_YR_TO), '')
	                + ISNULL(RTRIM(LMT_CURR_CD), '')
	                + ISNULL(RTRIM(LMT_CURR_NAME), '')
	                + ISNULL(RTRIM(PLCY_SRC), '')
	                + ISNULL(RTRIM(CONTRACT_REFERENCE), '')
	                + ISNULL(RTRIM(FINANCIAL_LOB), '')
	                + ISNULL(RTRIM(LMT_EXCHANGE_RATE), '')
	                + ISNULL(RTRIM(CNTRCT_SEC), '')
	                + ISNULL(RTRIM(SECTION_STATUS), '')
	                + ISNULL(RTRIM(SECTION_REFERENCE), '')
	                + ISNULL(RTRIM(DEPT), '')
	                + ISNULL(RTRIM(DEPT_NAME), '')
	                + ISNULL(RTRIM(DEPT_CD), '')
	                + ISNULL(RTRIM(BRCH_GRP_PARENT), '')
                  + ISNULL(RTRIM(BRKRGRP_PARENT), ''))
            WHERE contract_level = 2
            AND source_key = 1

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



