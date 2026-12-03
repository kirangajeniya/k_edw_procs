-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_map_contract


CREATE PROCEDURE [cognos].[usp_load_map_contract]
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

        INSERT  INTO EDW_PREPROD.cognos.map_contract
                ( contract_level ,
                  be_id ,
                  start_date ,
                  end_date ,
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
                  ,old_be_id ,
                  insert_datetime ,
                  source_key ,
                  hash_value
                )
                SELECT  contract_level ,
                        be_id ,
                        start_date ,
                        '9999-12-31' ,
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
                        ,old_be_id ,
                        insert_datetime ,
                        source_key ,
                        hash_value
                FROM    (
        MERGE cognos.map_contract t
        USING
            ( SELECT    contract_level ,
                        BE_ID ,
                        START_DATE ,
                        END_DATE ,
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
                        ,source_key ,
                        hash_value
              FROM      AW_STG.cognos.map_contract
            ) AS s
        ON	
			--t.source_key = @source_key
			--AND t.contract_level = @contract_level
            t.be_id COLLATE DATABASE_DEFAULT = s.be_id
            AND t.end_date = '9999-12-31'

        WHEN NOT MATCHED THEN
            INSERT ( contract_level ,
                     be_id ,
                     start_date ,
                     end_date ,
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
                     ,old_be_id ,
                     source_key ,
                     hash_value
                   )
            VALUES ( s.contract_level ,
                     s.be_id ,
                     s.start_date ,
                     s.end_date ,
	                   s.SUB_DEPT ,
	                   s.SUB_DEPT_NAME ,
	                   s.SUB_DEPT_CD ,
	                   s.BRKR_PARENT_COMP ,
	                   s.BRKR_PARENT_CD ,
	                   s.BRKR_PARENT_COMP_NAME ,
	                   s.DIV ,
	                   s.DIV_NAME ,
	                   s.DIV_CD ,
	                   s.ACCML_RSK ,
	                   s.ACCML_RSK_NAME ,
	                   s.ACCML_RSK_CD ,
	                   s.LAST_UPDT_USER ,
	                   s.LAST_UPDT_USER_NAME ,
	                   s.LAST_UPDT_USER_CD ,
	                   s.VAT ,
	                   s.VAT_NAME ,
	                   s.VAT_CD ,
	                   s.CNTRCT_PRTY ,
	                   s.CNTRCT_PRTY_NAME ,
	                   s.CNTRCT_PRTY_CD ,
	                   s.COMPANY_DOMICILE ,
	                   s.COMPANY_DOMICILE_NAME ,
	                   s.CTRY_CD ,
	                   s.MGA_COMPANY ,
	                   s.MGA_COMPANY_NAME ,
	                   s.MGA_COMPANY_CD ,
	                   s.MGA_PROD_KEY ,
	                   s.MGA_ADDR_2 ,
	                   s.MGA_TAX_ID ,
	                   s.MGA_CITY ,
	                   s.MGA_ADDR_3 ,
	                   s.MGA_NAIC ,
	                   s.MGA_ADDR_1 ,
	                   s.MGA_ZIP ,
	                   s.MGA_PHONE ,
	                   s.MGA_STATUS_FLG ,
	                   s.MGA_PROD_NBR ,
	                   s.MGA_PARENT_KEY ,
	                   s.BILL_COMPANY ,
	                   s.BILL_COMPANY_NAME ,
	                   s.BILL_COMPANY_CD ,
	                   s.BILL_ADDR_1 ,
	                   s.BILL_PARENT_KEY ,
	                   s.BILL_PROD_NBR ,
	                   s.BILL_NAIC ,
	                   s.BILL_TAX_ID ,
	                   s.BILL_PHONE ,
	                   s.BILL_ZIP ,
	                   s.BILL_CITY ,
	                   s.BILL_STATUS_FLG ,
	                   s.BILL_PROD_KEY ,
	                   s.BILL_ADDR_2 ,
	                   s.BILL_ADDR_3 ,
	                   s.CEDNG_COMPANY ,
	                   s.CEDNG_COMPANY_NAME ,
	                   s.CEDNG_COMPANY_CD ,
	                   s.CEDNG_NAIC ,
	                   s.CEDNG_PROD_KEY ,
	                   s.CEDNG_PROD_NBR ,
	                   s.CEDNG_TAX_ID ,
	                   s.CEDNG_CITY ,
	                   s.CEDNG_ADDR_3 ,
	                   s.CEDNG_STATUS_FLG ,
	                   s.CEDNG_PARENT_KEY ,
	                   s.CEDNG_ADDR_2 ,
	                   s.CEDNG_ADDR_1 ,
	                   s.CEDNG_PHONE ,
	                   s.CEDNG_ZIP ,
	                   s.CEDING_COUNTRY ,
	                   s.CEDING_STATE ,
	                   s.TRTY_FAC ,
	                   s.TRTY_FAC_NAME ,
	                   s.TRTY_FAC_CD ,
	                   s.TIRS_UW_ASSM_CEDED ,
	                   s.TIRS_UW_ASSM_CEDED_NAME ,
	                   s.TIRS_UW_ASSM_CEDED_CD ,
	                   s.PRO_RATA_XOL ,
	                   s.PRO_RATA_XOL_NAME ,
	                   s.PRO_RATA_XOL_CD ,
	                   s.DFND_ACT_EXPOS ,
	                   s.DFND_ACT_EXPOS_NAME ,
	                   s.DFND_ACT_EXPOS_CD ,
	                   s.SCHDL_COMPANY ,
	                   s.SCHDL_COMPANY_NAME ,
	                   s.SCHDL_COMPANY_CD ,
	                   s.SCHDL_PARENT_KEY ,
	                   s.SCHDL_STATUS_FLG ,
	                   s.SCHDL_ZIP ,
	                   s.SCHDL_NAIC ,
	                   s.SCHDL_TAX_ID ,
	                   s.SCHDL_PROD_NBR ,
	                   s.SCHDL_ADDR_1 ,
	                   s.SCHDL_PHONE ,
	                   s.SCHDL_PROD_KEY ,
	                   s.SCHDL_CITY ,
	                   s.SCHDL_ADDR_3 ,
	                   s.SCHDL_ADDR_2 ,
	                   s.TRROR_EXPOS ,
	                   s.TRROR_EXPOS_NAME ,
	                   s.TRROR_EXPOS_CD ,
	                   s.CLM_TPA_COMPANY ,
	                   s.CLM_TPA_COMPANY_NAME ,
	                   s.CLM_TPA_COMPANY_CD ,
	                   s.CLM_TPA_PROD_KEY ,
	                   s.CLM_TPA_NAIC ,
	                   s.CLM_TPA_PARENT_KEY ,
	                   s.CLM_TPA_CITY ,
	                   s.CLM_TPA_ADDR_2 ,
	                   s.CLM_TPA_ZIP ,
	                   s.CLM_TPA_TAX_ID ,
	                   s.CLM_TPA_ADDR_3 ,
	                   s.CLM_TPA_STATUS_FLG ,
	                   s.CLM_TPA_PROD_NBR ,
	                   s.CLM_TPA_PHONE ,
	                   s.CLM_TPA_ADDR_1 ,
	                   s.RPT_OFF ,
	                   s.RPT_OFF_NAME ,
	                   s.RPT_OFF_CD ,
	                   s.Y2K_EXPOS ,
	                   s.Y2K_EXPOS_NAME ,
	                   s.Y2K_EXPOS_CD ,
	                   s.EXPOS ,
	                   s.EXPOS_NAME ,
	                   s.EXPOS_CD ,
	                   s.NBC_EXPOS ,
	                   s.NBC_EXPOS_NAME ,
	                   s.NBC_EXPOS_CD ,
	                   s.EXPOS_TERR ,
	                   s.EXPOS_TERR_NAME ,
	                   s.EXPOS_TERR_CD ,
	                   s.CUR_UW ,
	                   s.CUR_UW_NAME ,
	                   s.CUR_UW_CD ,
	                   s.ORIG_UW ,
	                   s.ORIG_UW_NAME ,
	                   s.ORIG_UW_CD ,
	                   s.CNTRCT_TYP ,
	                   s.CNTRCT_TYP_NAME ,
	                   s.CNTRCT_TYP_CD ,
	                   s.CNTRCT_STATUS ,
	                   s.CNTRCT_STATUS_NAME ,
	                   s.CNTRCT_STATUS_CD ,
	                   s.NEW_RENW ,
	                   s.NEW_RENW_NAME ,
	                   s.NEW_RENW_CD ,
	                   s.LYR ,
	                   s.LYR_NAME ,
	                   s.LYR_CD ,
	                   s.SIR ,
	                   s.SIR_NAME ,
	                   s.SIR_CD ,
	                   s.TIRS_UW_ALAE ,
	                   s.TIRS_UW_ALAE_NAME ,
	                   s.TIRS_UW_ALAE_CD ,
	                   s.RT_BASIS ,
	                   s.RT_BASIS_NAME ,
	                   s.RT_BASIS_CD ,
	                   s.SUNST_CLSE ,
	                   s.SUNST_CLSE_NAME ,
	                   s.SUNST_CLSE_CD ,
	                   s.LOSS_PRD ,
	                   s.LOSS_PRD_NAME ,
	                   s.LOSS_PRD_CD ,
	                   s.LOSS_BASIS ,
	                   s.LOSS_BASIS_NAME ,
	                   s.LOSS_BASIS_CD ,
	                   s.ATTACH_BASIS ,
	                   s.ATTACH_BASIS_NAME ,
	                   s.ATTACH_BASIS_CD ,
	                   s.PREM_ADJ_FREQ ,
	                   s.PREM_ADJ_FREQ_NAME ,
	                   s.PREM_ADJ_FREQ_CD ,
	                   s.TRTY_TYPE ,
	                   s.TRTY_TYPE_NAME ,
	                   s.TRTY_TYPE_CD ,
	                   s.RI_COV ,
	                   s.RI_COV_NAME ,
	                   s.RI_COV_CD ,
	                   s.BRKR_COMPANY ,
	                   s.BRKR_COMPANY_NAME ,
	                   s.BRKR_COMPANY_CD ,
	                   s.BRKR_PARENT_KEY ,
	                   s.BRKR_ADDR_1 ,
	                   s.BRKR_STATUS_FLG ,
	                   s.BRKR_ADDR_3 ,
	                   s.BROKER_NAIC ,
	                   s.BRKR_PHONE ,
	                   s.BRKR_CITY ,
	                   s.BRKR_PROD_KEY ,
	                   s.BRKR_TAX_ID ,
	                   s.BRKR_PROD_NBR ,
	                   s.BRKR_ZIP ,
	                   s.BRKR_ADDR_2 ,
	                   s.BROKER_COUNTRY ,
	                   s.BROKER_STATE ,
	                   s.CONTRACT ,
	                   s.CONTRACT_NAME ,
	                   s.CONTRACT_NBR ,
	                   s.FRNCHS_EST_AMT   ,
	                   s.WRRNT_RSK_PRG ,
	                   s.STOP_PYMNT_FLG ,
	                   s.STOP_PYMNT_TXT ,
	                   s.STOP_PYMNT_DT ,
	                   s.WRRNT_INDSTR_LOSS ,
	                   s.LC_LOSS_RATIO_BGN_PCT ,
	                   s.CANCELED_DT ,
	                   s.OCC_LMT_AMT  ,
	                   s.OCC_LMT_PCT ,
	                   s.LC_LOSS_RATIO_END_PCT ,
	                   s.LC_EXCSS_RT_BGN_PCT ,
	                   s.LC_EXCSS_RT_END_PCT ,
	                   s.PROFIT_COMM_ADJ_FNL_DT ,
	                   s.PROFIT_COMM_ADJ_FREQ ,
	                   s.MGMT_EXP_AFTR ,
	                   s.MGMT_BASE ,
	                   s.OCC_LMT_PCT_PREM ,
	                   s.ANN_AGG_DED_LMT_PCT_PREM,
	                   s.ANN_AGG_DED_AMT_CENT_PCT  ,
	                   s.INDXN_CLSE_TYPE ,
	                   s.PROFIT_COMM_TYP ,
	                   s.COMM_PCT  ,
	                   s.PROFIT_COMM_ADJ_FRST_DT ,
	                   s.OCC_LMT_AWAC_AMT  ,
	                   s.ANN_AGG_DED_LMT_DESC ,
	                   s.ANN_AGG_DED_AWAC_AMT  ,
	                   s.ANN_AGG_DED_LMT_AMT  ,
	                   s.INDXN_CLSE_MRGN ,
	                   s.INDXN_CLSE_INDX_NM ,
	                   s.INDXN_CLSE_CURR ,
	                   s.CUR_LR_CAP_LMT_PCT ,
	                   s.CUR_LR_CAP_LMT_PCT_PREM  ,
	                   s.CUR_LR_AMT_CENT_PCT ,
	                   s.CANCELED_BY ,
	                   s.CANCELED_RSN ,
	                   s.ACTIVE_DT ,
	                   s.REACTIVE_DT ,
	                   s.TERM_CONTNS ,
	                   s.CANCELBLE_DAYS ,
	                   s.CANCELBLE_FREQ ,
	                   s.ANN_AGG_DED_LMT_PCT  ,
	                   s.PNOC_BY ,
	                   s.AGG_LMT_DESC ,
	                   s.GRP_NAME ,
	                   s.CUR_LR_CAP_LMT_DESC ,
	                   s.CUR_LR_CAP_LMT_AMT  ,
	                   s.AGG_LMT_PCT_PREM ,
	                   s.OCC_LMT_DESC ,
	                   s.AGG_LMT_AMT ,
	                   s.AGG_LMT_PCT ,
	                   s.AGG_LMT_AWAC_AMT ,
	                   s.SOB_RETRO_FAC_PCT ,
	                   s.SOB_TRTY_PCT ,
	                   s.SOB_DIRECT_PRM_PCT ,
	                   s.SOB_TOTAL_PCT ,
	                   s.AWAC_LND_REFR ,
	                   s.PSAC_NBR ,
	                   s.LIRMA_BUS ,
	                   s.AUTHRZD_LN_PCT  ,
	                   s.EST_SGND_LN_PCT  ,
	                   s.ACTL_SGND_LN ,
	                   s.ASSTD_TRTY_NBR ,
	                   s.US_COAST ,
	                   s.CLMS_PROCSS_CLM_DEPT ,
	                   s.INCL_WORKERS_COMP ,
	                   s.ACTL_REV ,
	                   s.OCC_LMT_AMT_CENT_PCT  ,
	                   s.INRNG_RI ,
	                   s.AUTO_CALC_UNERND_PREM ,
	                   s.ASSM_LIAB_CUT ,
	                   s.REV_QUAL_CNTRL ,
	                   s.ACCMD_BUS ,
	                   s.UNUSL_LOSS_LMTNS ,
	                   s.AWAC_LEAD ,
	                   s.SOB_RETRO_PCT ,
	                   s.UNDERWRITING_YEAR,
	                   s.TIRS_UW_VER_NBR ,
	                   s.RENEW_SUBMSS ,
	                   s.CRTD ,
	                   s.LAST_UPDT ,
	                   s.CUR_LR_AWAC_AMT ,
	                   s.FRNCHS_MIN_AMT ,
	                   s.FRNCHS_MAX_AMT ,
	                   s.AGG_LMT_AMT_CENT_PCT ,
	                   s.LC_CDNG_CMP_TKBK_BEG ,
	                   s.LP_LOSS_RATIO_BEG_PCT ,
	                   s.LP_LOSS_RATIO_END ,
	                   s.LLOYDS_BOX ,
	                   s.SGND_LN_SLIP_ORD_PCT ,
	                   s.SLIP_ORDR_PCT ,
	                   s.DWNGRD_CLSE ,
	                   s.RTNG_AGNCY_TRIG ,
	                   s.TWO_WAY_TRIG ,
	                   s.THRSH ,
	                   s.TIME_PRD ,
	                   s.CDNG_COMPANY_REF ,
	                   s.CDNG_COMPANY_CONT ,
	                   s.BRKR_REF ,
	                   s.BRKR_CONT ,
	                   s.BILL_COMPANY_REF ,
	                   s.BILL_COMPANY_CONT ,
	                   s.INCEPT_DT ,
	                   s.EFF_DT ,
	                   s.EXP_DT ,
	                   s.LP_CDNG_CMP_TKBK_BEG_PCT ,
	                   s.XPL_DESC ,
	                   s.XPL_OCC_LMT ,
	                   s.XPL_PCT ,
	                   s.XPL_ANN_AGG,
	                   s.ECO_DESC ,
	                   s.ECO_OCC_LMT,
	                   s.ECO_PCT ,
	                   s.ECO_ANN_AGG ,
	                   s.INDXN_CLSE_INDX ,
	                   s.INDXN_CLSE_DT ,
	                   s.TERMS_TRD_DT ,
	                   s.LAST_UW_AUDIT_DT ,
	                   s.MULTI_YR_FROM ,
	                   s.MULTI_YR_TO ,
	                   s.LMT_CURR_CD ,
	                   s.LMT_CURR_NAME ,
	                   s.PLCY_SRC ,
	                   s.CONTRACT_REFERENCE ,
	                   s.FINANCIAL_LOB ,
	                   s.LMT_EXCHANGE_RATE ,
	                   s.CNTRCT_SEC ,
	                   s.SECTION_STATUS ,
	                   s.SECTION_REFERENCE ,
	                   s.DEPT ,
	                   s.DEPT_NAME ,
	                   s.DEPT_CD ,
	                   s.BRCH_GRP_PARENT ,
	                   s.BRKRGRP_PARENT
                     ,'P' + CAST(be_id AS varchar(10))  --  AS old_be_id,
                     ,s.source_key ,
                     s.hash_value
                   )
        WHEN MATCHED AND (t.hash_value != s.hash_value) THEN
            UPDATE SET
                    t.end_date = @vdt_process_start_datetime ,
                    t.modify_datetime = GETDATE() ,					
                    t.load_into_mc = 0
        OUTPUT
            $Action Action_Out ,
            @vdt_process_start_datetime AS start_date ,
            Deleted.old_be_id ,
            GETDATE() AS insert_datetime ,
            s.contract_level ,
            s.be_id ,
	          s.SUB_DEPT ,
	          s.SUB_DEPT_NAME ,
	          s.SUB_DEPT_CD ,
	          s.BRKR_PARENT_COMP ,
	          s.BRKR_PARENT_CD ,
	          s.BRKR_PARENT_COMP_NAME ,
	          s.DIV ,
	          s.DIV_NAME ,
	          s.DIV_CD ,
	          s.ACCML_RSK ,
	          s.ACCML_RSK_NAME ,
	          s.ACCML_RSK_CD ,
	          s.LAST_UPDT_USER ,
	          s.LAST_UPDT_USER_NAME ,
	          s.LAST_UPDT_USER_CD ,
	          s.VAT ,
	          s.VAT_NAME ,
	          s.VAT_CD ,
	          s.CNTRCT_PRTY ,
	          s.CNTRCT_PRTY_NAME ,
	          s.CNTRCT_PRTY_CD ,
	          s.COMPANY_DOMICILE ,
	          s.COMPANY_DOMICILE_NAME ,
	          s.CTRY_CD ,
	          s.MGA_COMPANY ,
	          s.MGA_COMPANY_NAME ,
	          s.MGA_COMPANY_CD ,
	          s.MGA_PROD_KEY ,
	          s.MGA_ADDR_2 ,
	          s.MGA_TAX_ID ,
	          s.MGA_CITY ,
	          s.MGA_ADDR_3 ,
	          s.MGA_NAIC ,
	          s.MGA_ADDR_1 ,
	          s.MGA_ZIP ,
	          s.MGA_PHONE ,
	          s.MGA_STATUS_FLG ,
	          s.MGA_PROD_NBR ,
	          s.MGA_PARENT_KEY ,
	          s.BILL_COMPANY ,
	          s.BILL_COMPANY_NAME ,
	          s.BILL_COMPANY_CD ,
	          s.BILL_ADDR_1 ,
	          s.BILL_PARENT_KEY ,
	          s.BILL_PROD_NBR ,
	          s.BILL_NAIC ,
	          s.BILL_TAX_ID ,
	          s.BILL_PHONE ,
	          s.BILL_ZIP ,
	          s.BILL_CITY ,
	          s.BILL_STATUS_FLG ,
	          s.BILL_PROD_KEY ,
	          s.BILL_ADDR_2 ,
	          s.BILL_ADDR_3 ,
	          s.CEDNG_COMPANY ,
	          s.CEDNG_COMPANY_NAME ,
	          s.CEDNG_COMPANY_CD ,
	          s.CEDNG_NAIC ,
	          s.CEDNG_PROD_KEY ,
	          s.CEDNG_PROD_NBR ,
	          s.CEDNG_TAX_ID ,
	          s.CEDNG_CITY ,
	          s.CEDNG_ADDR_3 ,
	          s.CEDNG_STATUS_FLG ,
	          s.CEDNG_PARENT_KEY ,
	          s.CEDNG_ADDR_2 ,
	          s.CEDNG_ADDR_1 ,
	          s.CEDNG_PHONE ,
	          s.CEDNG_ZIP ,
	          s.CEDING_COUNTRY ,
	          s.CEDING_STATE ,
	          s.TRTY_FAC ,
	          s.TRTY_FAC_NAME ,
	          s.TRTY_FAC_CD ,
	          s.TIRS_UW_ASSM_CEDED ,
	          s.TIRS_UW_ASSM_CEDED_NAME ,
	          s.TIRS_UW_ASSM_CEDED_CD ,
	          s.PRO_RATA_XOL ,
	          s.PRO_RATA_XOL_NAME ,
	          s.PRO_RATA_XOL_CD ,
	          s.DFND_ACT_EXPOS ,
	          s.DFND_ACT_EXPOS_NAME ,
	          s.DFND_ACT_EXPOS_CD ,
	          s.SCHDL_COMPANY ,
	          s.SCHDL_COMPANY_NAME ,
	          s.SCHDL_COMPANY_CD ,
	          s.SCHDL_PARENT_KEY ,
	          s.SCHDL_STATUS_FLG ,
	          s.SCHDL_ZIP ,
	          s.SCHDL_NAIC ,
	          s.SCHDL_TAX_ID ,
	          s.SCHDL_PROD_NBR ,
	          s.SCHDL_ADDR_1 ,
	          s.SCHDL_PHONE ,
	          s.SCHDL_PROD_KEY ,
	          s.SCHDL_CITY ,
	          s.SCHDL_ADDR_3 ,
	          s.SCHDL_ADDR_2 ,
	          s.TRROR_EXPOS ,
	          s.TRROR_EXPOS_NAME ,
	          s.TRROR_EXPOS_CD ,
	          s.CLM_TPA_COMPANY ,
	          s.CLM_TPA_COMPANY_NAME ,
	          s.CLM_TPA_COMPANY_CD ,
	          s.CLM_TPA_PROD_KEY ,
	          s.CLM_TPA_NAIC ,
	          s.CLM_TPA_PARENT_KEY ,
	          s.CLM_TPA_CITY ,
	          s.CLM_TPA_ADDR_2 ,
	          s.CLM_TPA_ZIP ,
	          s.CLM_TPA_TAX_ID ,
	          s.CLM_TPA_ADDR_3 ,
	          s.CLM_TPA_STATUS_FLG ,
	          s.CLM_TPA_PROD_NBR ,
	          s.CLM_TPA_PHONE ,
	          s.CLM_TPA_ADDR_1 ,
	          s.RPT_OFF ,
	          s.RPT_OFF_NAME ,
	          s.RPT_OFF_CD ,
	          s.Y2K_EXPOS ,
	          s.Y2K_EXPOS_NAME ,
	          s.Y2K_EXPOS_CD ,
	          s.EXPOS ,
	          s.EXPOS_NAME ,
	          s.EXPOS_CD ,
	          s.NBC_EXPOS ,
	          s.NBC_EXPOS_NAME ,
	          s.NBC_EXPOS_CD ,
	          s.EXPOS_TERR ,
	          s.EXPOS_TERR_NAME ,
	          s.EXPOS_TERR_CD ,
	          s.CUR_UW ,
	          s.CUR_UW_NAME ,
	          s.CUR_UW_CD ,
	          s.ORIG_UW ,
	          s.ORIG_UW_NAME ,
	          s.ORIG_UW_CD ,
	          s.CNTRCT_TYP ,
	          s.CNTRCT_TYP_NAME ,
	          s.CNTRCT_TYP_CD ,
	          s.CNTRCT_STATUS ,
	          s.CNTRCT_STATUS_NAME ,
	          s.CNTRCT_STATUS_CD ,
	          s.NEW_RENW ,
	          s.NEW_RENW_NAME ,
	          s.NEW_RENW_CD ,
	          s.LYR ,
	          s.LYR_NAME ,
	          s.LYR_CD ,
	          s.SIR ,
	          s.SIR_NAME ,
	          s.SIR_CD ,
	          s.TIRS_UW_ALAE ,
	          s.TIRS_UW_ALAE_NAME ,
	          s.TIRS_UW_ALAE_CD ,
	          s.RT_BASIS ,
	          s.RT_BASIS_NAME ,
	          s.RT_BASIS_CD ,
	          s.SUNST_CLSE ,
	          s.SUNST_CLSE_NAME ,
	          s.SUNST_CLSE_CD ,
	          s.LOSS_PRD ,
	          s.LOSS_PRD_NAME ,
	          s.LOSS_PRD_CD ,
	          s.LOSS_BASIS ,
	          s.LOSS_BASIS_NAME ,
	          s.LOSS_BASIS_CD ,
	          s.ATTACH_BASIS ,
	          s.ATTACH_BASIS_NAME ,
	          s.ATTACH_BASIS_CD ,
	          s.PREM_ADJ_FREQ ,
	          s.PREM_ADJ_FREQ_NAME ,
	          s.PREM_ADJ_FREQ_CD ,
	          s.TRTY_TYPE ,
	          s.TRTY_TYPE_NAME ,
	          s.TRTY_TYPE_CD ,
	          s.RI_COV ,
	          s.RI_COV_NAME ,
	          s.RI_COV_CD ,
	          s.BRKR_COMPANY ,
	          s.BRKR_COMPANY_NAME ,
	          s.BRKR_COMPANY_CD ,
	          s.BRKR_PARENT_KEY ,
	          s.BRKR_ADDR_1 ,
	          s.BRKR_STATUS_FLG ,
	          s.BRKR_ADDR_3 ,
	          s.BROKER_NAIC ,
	          s.BRKR_PHONE ,
	          s.BRKR_CITY ,
	          s.BRKR_PROD_KEY ,
	          s.BRKR_TAX_ID ,
	          s.BRKR_PROD_NBR ,
	          s.BRKR_ZIP ,
	          s.BRKR_ADDR_2 ,
	          s.BROKER_COUNTRY ,
	          s.BROKER_STATE ,
	          s.CONTRACT ,
	          s.CONTRACT_NAME ,
	          s.CONTRACT_NBR ,
	          s.FRNCHS_EST_AMT   ,
	          s.WRRNT_RSK_PRG ,
	          s.STOP_PYMNT_FLG ,
	          s.STOP_PYMNT_TXT ,
	          s.STOP_PYMNT_DT ,
	          s.WRRNT_INDSTR_LOSS ,
	          s.LC_LOSS_RATIO_BGN_PCT ,
	          s.CANCELED_DT ,
	          s.OCC_LMT_AMT  ,
	          s.OCC_LMT_PCT ,
	          s.LC_LOSS_RATIO_END_PCT ,
	          s.LC_EXCSS_RT_BGN_PCT ,
	          s.LC_EXCSS_RT_END_PCT ,
	          s.PROFIT_COMM_ADJ_FNL_DT ,
	          s.PROFIT_COMM_ADJ_FREQ ,
	          s.MGMT_EXP_AFTR ,
	          s.MGMT_BASE ,
	          s.OCC_LMT_PCT_PREM ,
	          s.ANN_AGG_DED_LMT_PCT_PREM,
	          s.ANN_AGG_DED_AMT_CENT_PCT  ,
	          s.INDXN_CLSE_TYPE ,
	          s.PROFIT_COMM_TYP ,
	          s.COMM_PCT  ,
	          s.PROFIT_COMM_ADJ_FRST_DT ,
	          s.OCC_LMT_AWAC_AMT  ,
	          s.ANN_AGG_DED_LMT_DESC ,
	          s.ANN_AGG_DED_AWAC_AMT  ,
	          s.ANN_AGG_DED_LMT_AMT  ,
	          s.INDXN_CLSE_MRGN ,
	          s.INDXN_CLSE_INDX_NM ,
	          s.INDXN_CLSE_CURR ,
	          s.CUR_LR_CAP_LMT_PCT ,
	          s.CUR_LR_CAP_LMT_PCT_PREM  ,
	          s.CUR_LR_AMT_CENT_PCT ,
	          s.CANCELED_BY ,
	          s.CANCELED_RSN ,
	          s.ACTIVE_DT ,
	          s.REACTIVE_DT ,
	          s.TERM_CONTNS ,
	          s.CANCELBLE_DAYS ,
	          s.CANCELBLE_FREQ ,
	          s.ANN_AGG_DED_LMT_PCT  ,
	          s.PNOC_BY ,
	          s.AGG_LMT_DESC ,
	          s.GRP_NAME ,
	          s.CUR_LR_CAP_LMT_DESC ,
	          s.CUR_LR_CAP_LMT_AMT  ,
	          s.AGG_LMT_PCT_PREM ,
	          s.OCC_LMT_DESC ,
	          s.AGG_LMT_AMT ,
	          s.AGG_LMT_PCT ,
	          s.AGG_LMT_AWAC_AMT ,
	          s.SOB_RETRO_FAC_PCT ,
	          s.SOB_TRTY_PCT ,
	          s.SOB_DIRECT_PRM_PCT ,
	          s.SOB_TOTAL_PCT ,
	          s.AWAC_LND_REFR ,
	          s.PSAC_NBR ,
	          s.LIRMA_BUS ,
	          s.AUTHRZD_LN_PCT  ,
	          s.EST_SGND_LN_PCT  ,
	          s.ACTL_SGND_LN ,
	          s.ASSTD_TRTY_NBR ,
	          s.US_COAST ,
	          s.CLMS_PROCSS_CLM_DEPT ,
	          s.INCL_WORKERS_COMP ,
	          s.ACTL_REV ,
	          s.OCC_LMT_AMT_CENT_PCT  ,
	          s.INRNG_RI ,
	          s.AUTO_CALC_UNERND_PREM ,
	          s.ASSM_LIAB_CUT ,
	          s.REV_QUAL_CNTRL ,
	          s.ACCMD_BUS ,
	          s.UNUSL_LOSS_LMTNS ,
	          s.AWAC_LEAD ,
	          s.SOB_RETRO_PCT ,
	          s.UNDERWRITING_YEAR,
	          s.TIRS_UW_VER_NBR ,
	          s.RENEW_SUBMSS ,
	          s.CRTD ,
	          s.LAST_UPDT ,
	          s.CUR_LR_AWAC_AMT ,
	          s.FRNCHS_MIN_AMT ,
	          s.FRNCHS_MAX_AMT ,
	          s.AGG_LMT_AMT_CENT_PCT ,
	          s.LC_CDNG_CMP_TKBK_BEG ,
	          s.LP_LOSS_RATIO_BEG_PCT ,
	          s.LP_LOSS_RATIO_END ,
	          s.LLOYDS_BOX ,
	          s.SGND_LN_SLIP_ORD_PCT ,
	          s.SLIP_ORDR_PCT ,
	          s.DWNGRD_CLSE ,
	          s.RTNG_AGNCY_TRIG ,
	          s.TWO_WAY_TRIG ,
	          s.THRSH ,
	          s.TIME_PRD ,
	          s.CDNG_COMPANY_REF ,
	          s.CDNG_COMPANY_CONT ,
	          s.BRKR_REF ,
	          s.BRKR_CONT ,
	          s.BILL_COMPANY_REF ,
	          s.BILL_COMPANY_CONT ,
	          s.INCEPT_DT ,
	          s.EFF_DT ,
	          s.EXP_DT ,
	          s.LP_CDNG_CMP_TKBK_BEG_PCT ,
	          s.XPL_DESC ,
	          s.XPL_OCC_LMT ,
	          s.XPL_PCT ,
	          s.XPL_ANN_AGG,
	          s.ECO_DESC ,
	          s.ECO_OCC_LMT,
	          s.ECO_PCT ,
	          s.ECO_ANN_AGG ,
	          s.INDXN_CLSE_INDX ,
	          s.INDXN_CLSE_DT ,
	          s.TERMS_TRD_DT ,
	          s.LAST_UW_AUDIT_DT ,
	          s.MULTI_YR_FROM ,
	          s.MULTI_YR_TO ,
	          s.LMT_CURR_CD ,
	          s.LMT_CURR_NAME ,
	          s.PLCY_SRC ,
	          s.CONTRACT_REFERENCE ,
	          s.FINANCIAL_LOB ,
	          s.LMT_EXCHANGE_RATE ,
	          s.CNTRCT_SEC ,
	          s.SECTION_STATUS ,
	          s.SECTION_REFERENCE ,
	          s.DEPT ,
	          s.DEPT_NAME ,
	          s.DEPT_CD ,
	          s.BRCH_GRP_PARENT ,
	          s.BRKRGRP_PARENT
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

