-- Database: AW_STG
-- Schema: cognos
-- Procedure: usp_stage_map_contract_openbox_level_1


/*
SELECT * FROM aw_stg.cognos.map_contract;

SELECT TOP 10 * FROM edw_staging.[dbo].[TIRS_STG_CLM_CBE_Claim_LLYDS] WHERE TIRS_CLM_CD = 'LCL41380' ORDER BY CAST(CLM_CREATE_DT AS date) DESC--    -- latest records are from September? Assumed?
SELECT TOP 10 * FROM edw_preprod.cognos.att_tirs_clm WHERE END_DATE = '9999-12-31 00:00:00.000' AND TIRS_CLM_CD = 'LCL41380' ORDER BY TIRS_CLM_CD
--SELECT TOP 10 * FROM edw_preprod.dbo.att_tirs_clm WHERE END_DATE = '9999-12-31 00:00:00.000' AND TIRS_CLM_CD = 'LCL41380' ORDER BY TIRS_CLM_CD
SELECT * FROM edw_preprod.cognos.map_contract
WHERE END_DATE = '9999-12-31 00:00:00.000'
AND TIRS_CLM_CD LIKE 'LCL%'
AND TIRS_CLM_CD = 'LCL41380'
AND ASSM_CEDED != '$NOOID' -- will only see transactions
ORDER BY START_DATE DESC  -- 2016 is the latest?
*/

CREATE PROCEDURE cognos.[usp_stage_map_contract_openbox_level_1]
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

        TRUNCATE TABLE cognos.map_contract;

        DECLARE @run_date AS DATETIME  = GETDATE();
 
        INSERT  INTO cognos.[map_contract]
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
              -- a lot of these fields are not set for OB data, not sure yet if we will need the joins for TIRS data
              -- as TIRS data may be provided 'complete' from the Datalake for edw_preprod.cognos.map_contract
               SELECT  1 AS contract_level ,
                        ac.old_be_id AS be_id ,
                        ac.start_date AS START_DATE ,
                        '12/31/9999' AS END_DATE 
                      , sd.old_be_id AS SUB_DEPT
                      , sd.be_name AS SUB_DEPT_NAME
                      , c.SUB_DEPT_CD
                      --for some of these columns, we do have TIRS_STG_CBE_Contract_LLYDS columns, but they are set to -9999 so I am not bothering to JOIN to the ATT tables here,
                      -- although we will need to for TIRS
                      , '13625671' AS BRKR_PARENT_COMP  -- uncoded for ob
                      , '-9999' AS BRKR_PARENT_CD  -- uncoded for ob
                      , 'Uncoded' AS BRKR_PARENT_COMP_NAME  -- uncoded for ob
                      , ad.old_be_id AS DIV
                      , ad.be_name AS DIV_NAME
                      , c.DIV_CD
                      , '12245604' AS ACCML_RSK  -- uncoded for ob
                      , 'Uncoded' AS ACCML_RSK_NAME  -- uncoded for ob
                      , c.ACCML_RSK_CD AS ACCML_RSK_CD  -- uncoded for ob

                      , '12255514' AS LAST_UPDT_USER  -- uncoded for ob
                      , 'Uncoded' AS LAST_UPDT_USER_NAME  -- uncoded for ob
                      , c.LAST_UPDT_USER_CD AS LAST_UPDT_USER_CD  -- uncoded for ob

                      , '12261289' AS VAT  -- uncoded for ob
                      , 'Uncoded' AS VAT_NAME  -- uncoded for ob
                      , c.VAT_CD AS VAT_CD  -- uncoded for ob

                      , '12254404' AS CNTRCT_PRTY  -- uncoded for ob
                      , 'Uncoded' AS CNTRCT_PRTY_NAME  -- uncoded for ob
                      , c.CNTRCT_PRTY_CD AS CNTRCT_PRTY_CD  -- uncoded for ob

                      , cd.old_be_id AS COMPANY_DOMICILE
                      , cd.be_name AS COMPANY_DOMICILE_NAME
                      , c.CTRY_CD

                      , '12255794' AS MGA_COMPANY  -- uncoded for ob
                      , 'Uncoded' AS MGA_COMPANY_NAME  -- uncoded for ob
                      , c.MGA_COMPANY_CD AS MGA_COMPANY_CD  -- uncoded for ob

                      , '-9999' AS MGA_PROD_KEY  -- uncoded for ob
                      , 'Uncoded' AS MGA_ADDR_2  -- uncoded for ob
                      , '-9999' AS MGA_TAX_ID  -- uncoded for ob
                      , 'Uncoded' AS MGA_CITY  -- uncoded for ob
                      , 'Uncoded' AS MGA_ADDR_3  -- uncoded for ob
                      , '-9999' AS MGA_NAIC  -- uncoded for ob
                      , 'Uncoded' AS MGA_ADDR_1  -- uncoded for ob
                      , '-9999' AS MGA_ZIP  -- uncoded for ob
                      , '-9999' AS MGA_PHONE  -- uncoded for ob
                      , '-9999' AS MGA_STATUS_FLG  -- uncoded for ob
                      , '-9999' AS MGA_PROD_NBR  -- uncoded for ob
                      , '-9999' AS MGA_PARENT_KEY  -- uncoded for ob

                      , bc.old_be_id AS BILL_COMPANY
                      , bc.be_name AS BILL_COMPANY_NAME
                      , c.BILL_COMPANY_CD
                      , bc.BILL_ADDR_1
                      , bc.BILL_PARENT_KEY
                      , bc.BILL_PROD_NBR
                      , bc.BILL_NAIC
                      , bc.BILL_TAX_ID
                      , bc.BILL_PHONE
                      , bc.BILL_ZIP
                      , bc.BILL_CITY
                      , bc.BILL_STATUS_FLG
                      , bc.BILL_PROD_KEY
                      , bc.BILL_ADDR_2
                      , bc.BILL_ADDR_3
                      , cc.old_be_id AS CEDNG_COMPANY
                      , cc.be_name AS CEDNG_COMPANY_NAME
                      , c.CEDNG_COMPANY_CD
                      , cc.CEDNG_NAIC
                      , cc.CEDNG_PROD_KEY
                      , cc.CEDNG_PROD_NBR
                      , cc.CEDNG_TAX_ID
                      , cc.CEDNG_CITY
                      , cc.CEDNG_ADDR_3
                      , cc.CEDNG_STATUS_FLG
                      , cc.CEDNG_PARENT_KEY
                      , cc.CEDNG_ADDR_2
                      , cc.CEDNG_ADDR_1
                      , cc.CEDNG_PHONE
                      , cc.CEDNG_ZIP
                      , cc.CEDING_COUNTRY
                      , cc.CEDING_STATE

                      --, tc.be_id AS TRTY_FAC
                      --, tc.be_name AS TRTY_FAC_NAME
                      --, c.TRTY_FAC_CD

                      , CASE WHEN c.TRTY_FAC_CD = 'T' THEN '12261192' WHEN c.TRTY_FAC_CD = 'F' THEN '12261188' ELSE '$NOOID' END AS TRTY_FAC
                      , CASE WHEN c.TRTY_FAC_CD = 'T' THEN 'Treaty' WHEN c.TRTY_FAC_CD = 'F' THEN 'FAC' ELSE 'Not classified at this level' END AS TRTY_FAC_NAME
                      , c.TRTY_FAC_CD

                      , CASE WHEN c.ASSM_CEDED_CD = 'A' THEN '12261158' WHEN c.ASSM_CEDED_CD = 'C' THEN '12261162' ELSE '$NOOID' END AS TIRS_UW_ASSM_CEDED
                      , CASE WHEN c.ASSM_CEDED_CD = 'A' THEN 'Assumed' WHEN c.ASSM_CEDED_CD = 'C' THEN 'Ceded' ELSE 'Not classified at this level' END AS TIRS_UW_ASSM_CEDED_NAME
                      , c.ASSM_CEDED_CD AS TIRS_UW_ASSM_CEDED_CD

                      , CASE WHEN c.PRO_RATA_XOL_CD = 'X' THEN '12256087' WHEN c.PRO_RATA_XOL_CD = 'P' THEN '12256083' ELSE '$NOOID' END AS PRO_RATA_XOL
                      , CASE WHEN c.PRO_RATA_XOL_CD = 'X' THEN 'XOL' WHEN c.PRO_RATA_XOL_CD = 'P' THEN 'Pro Rata' ELSE 'Not classified at this level' END AS PRO_RATA_XOL_NAME
                      , c.PRO_RATA_XOL_CD

                      , '12254559' AS DFND_ACT_EXPOS  -- uncoded for ob
                      , 'Uncoded' AS DFND_ACT_EXPOS_NAME  -- uncoded for ob
                      , c.DFND_ACT_EXPOS_CD AS DFND_ACT_EXPOS_CD  -- uncoded for ob

                      , '12256209' AS SCHDL_COMPANY  -- uncoded for ob
                      , 'Uncoded' AS SCHDL_COMPANY_NAME  -- uncoded for ob
                      , c.SCHDL_COMPANY_CD AS SCHDL_COMPANY_CD  -- uncoded for ob
                      , '-9999' AS SCHDL_PARENT_KEY  -- uncoded for ob
                      , '-9999' AS SCHDL_STATUS_FLG  -- uncoded for ob
                      , '-9999' AS SCHDL_ZIP  -- uncoded for ob
                      , '-9999' AS SCHDL_NAIC  -- uncoded for ob
                      , '-9999' AS SCHDL_TAX_ID  -- uncoded for ob
                      , '-9999' AS SCHDL_PROD_NBR  -- uncoded for ob
                      , 'Uncoded' AS SCHDL_ADDR_1  -- uncoded for ob
                      , '-9999' AS SCHDL_PHONE  -- uncoded for ob
                      , '-9999' AS SCHDL_PROD_KEY  -- uncoded for ob
                      , 'Uncoded' AS SCHDL_CITY  -- uncoded for ob
                      , 'Uncoded' AS SCHDL_ADDR_3  -- uncoded for ob
                      , 'Uncoded' AS SCHDL_ADDR_2  -- uncoded for ob

                      , '12259374' AS TRROR_EXPOS  -- uncoded for ob
                      , 'Uncoded' AS TRROR_EXPOS_NAME  -- uncoded for ob
                      , c.TRROR_EXPOS_CD AS TRROR_EXPOS_CD  -- uncoded for ob

                      , '12252214' AS CLM_TPA_COMPANY  -- uncoded for ob
                      , 'Uncoded' AS CLM_TPA_COMPANY_NAME  -- uncoded for ob
                      , c.CLM_TPA_COMPANY_CD AS CLM_TPA_COMPANY_CD  -- uncoded for ob
                      , '-9999' AS CLM_TPA_PROD_KEY  -- uncoded for ob
                      , '-9999' AS CLM_TPA_NAIC  -- uncoded for ob
                      , '-9999' AS CLM_TPA_PARENT_KEY  -- uncoded for ob
                      , 'Uncoded' AS CLM_TPA_CITY  -- uncoded for ob
                      , 'Uncoded' AS CLM_TPA_ADDR_2  -- uncoded for ob
                      , '-9999' AS CLM_TPA_ZIP  -- uncoded for ob
                      , '-9999' AS CLM_TPA_TAX_ID  -- uncoded for ob
                      , 'Uncoded' AS CLM_TPA_ADDR_3  -- uncoded for ob
                      , '-9999' AS CLM_TPA_STATUS_FLG  -- uncoded for ob
                      , '-9999' AS CLM_TPA_PROD_NBR  -- uncoded for ob
                      , '-9999' AS CLM_TPA_PHONE  -- uncoded for ob
                      , 'Uncoded' AS CLM_TPA_ADDR_1  -- uncoded for ob

                      , ro.old_be_id AS RPT_OFF
                      , ro.be_name AS RPT_OFF_NAME
                      , c.RPT_OFF_CD

                      , '12261309' AS Y2K_EXPOS  -- uncoded for ob
                      , 'Uncoded' AS Y2K_EXPOS_NAME  -- uncoded for ob
                      , c.Y2K_EXPOS_CD AS Y2K_EXPOS_CD  -- uncoded for ob

                      , e.old_be_id AS EXPOS
                      , e.be_name AS EXPOS_NAME
                      , c.EXPOS_CD

                      , '12255869' AS NBC_EXPOS  -- uncoded for ob
                      , 'Uncoded' AS NBC_EXPOS_NAME  -- uncoded for ob
                      , c.NBC_EXPOS_CD  -- uncoded for ob

                      , '12255414' AS EXPOS_TERR  -- uncoded for ob
                      , 'Uncoded' AS NBC_EXPOS_NAME  -- uncoded for ob
                      , c.EXPOS_TERR_CD  -- uncoded for ob

                      , cu.old_be_id AS CUR_UW
                      , cu.be_name AS CUR_UW_NAME
                      , c.CUR_UW_CD

                      , ou.old_be_id AS ORIG_UW
                      , ou.be_name AS ORIG_UW_NAME
                      , c.ORIG_UW_CD

                      , CASE WHEN c.CNTRCT_TYP_CD = 'T' THEN '12254462' WHEN c.CNTRCT_TYP_CD = 'F' THEN '12254458' ELSE '$NOOID' END AS CNTRCT_TYP
                      , CASE WHEN c.CNTRCT_TYP_CD = 'T' THEN 'Treaty' WHEN c.CNTRCT_TYP_CD = 'F' THEN 'FAC' ELSE 'Not classified at this level' END AS CNTRCT_TYP_NAME
                      , c.CNTRCT_TYP_CD

                      , cs.old_be_id AS CNTRCT_STATUS
                      , cs.be_name AS CNTRCT_STATUS_NAME
                      , c.CNTRCT_STATUS_CD

                      , CASE WHEN c.NEW_RENW_CD = 'N' THEN '12255908' WHEN c.NEW_RENW_CD = 'R' THEN '12255912' ELSE '$NOOID' END AS NEW_RENW
                      , CASE WHEN c.NEW_RENW_CD = 'N' THEN 'New' WHEN c.NEW_RENW_CD = 'R' THEN 'Renewal' ELSE 'Not classified at this level' END AS NEW_RENW_NAME
                      , c.NEW_RENW_CD

                      , '$NOOID' AS LYR  -- uncoded for ob
                      , 'Not classified at this level' AS LYR_NAME  -- uncoded for ob
                      , 'Not classified at this level' AS LYR_CD  -- uncoded for ob

                      , '$NOOID' AS SIR  -- uncoded for ob
                      , 'Not classified at this level' AS SIR_NAME  -- uncoded for ob
                      , 'Not classified at this level' AS SIR_CD  -- uncoded for ob

                      , '$NOOID' AS TIRS_UW_ALAE  -- uncoded for ob
                      , 'Not classified at this level' AS TIRS_UW_ALAE_NAME  -- uncoded for ob
                      , 'Not classified at this level' AS TIRS_UW_ALAE_CD  -- uncoded for ob

                      , '$NOOID' AS RT_BASIS  -- uncoded for ob
                      , 'Not classified at this level' AS RT_BASIS_NAME  -- uncoded for ob
                      , 'Not classified at this level' AS RT_BASIS_CD  -- uncoded for ob

                      , '$NOOID' AS SUNST_CLSE  -- uncoded for ob
                      , 'Not classified at this level' AS SUNST_CLSE_NAME  -- uncoded for ob
                      , 'Not classified at this level' AS SUNST_CLSE_CD  -- uncoded for ob

                      , '$NOOID' AS LOSS_PRD  -- uncoded for ob
                      , 'Not classified at this level' AS LOSS_PRD_NAME  -- uncoded for ob
                      , 'Not classified at this level' AS LOSS_PRD_CD  -- uncoded for ob

                      , '$NOOID' AS LOSS_BASIS  -- uncoded for ob
                      , 'Not classified at this level' AS LOSS_BASIS_NAME  -- uncoded for ob
                      , 'Not classified at this level' AS LOSS_BASIS_CD  -- uncoded for ob

                      , '$NOOID' AS ATTACH_BASIS  -- uncoded for ob
                      , 'Not classified at this level' AS ATTACH_BASIS_NAME  -- uncoded for ob
                      , 'Not classified at this level' AS ATTACH_BASIS_CD  -- uncoded for ob

                      , '$NOOID' AS PREM_ADJ_FREQ  -- uncoded for ob
                      , 'Not classified at this level' AS PREM_ADJ_FREQ_NAME  -- uncoded for ob
                      , 'Not classified at this level' AS PREM_ADJ_FREQ_CD  -- uncoded for ob

                      , '$NOOID' AS TRTY_TYPE  -- uncoded for ob
                      , 'Not classified at this level' AS TRTY_TYPE_NAME  -- uncoded for ob
                      , 'Not classified at this level' AS TRTY_TYPE_CD  -- uncoded for ob

                      , '$NOOID' AS RI_COV  -- uncoded for ob
                      , 'Not classified at this level' AS RI_COV_NAME  -- uncoded for ob
                      , 'Not classified at this level' AS RI_COV_CD  -- uncoded for ob

                      , abc.old_be_id AS BRKR_COMPANY
                      , abc.be_name AS BRKR_COMPANY_NAME
                      , c.BRKR_COMPANY_CD
                      , abc.BRKR_PARENT_KEY
                      , abc.BRKR_ADDR_1
                      , abc.BRKR_STATUS_FLG
                      , abc.BRKR_ADDR_3
                      , abc.BROKER_NAIC
                      , abc.BRKR_PHONE
                      , abc.BRKR_CITY
                      , abc.BRKR_PROD_KEY
                      , abc.BRKR_TAX_ID
                      , abc.BRKR_PROD_NBR
                      , abc.BRKR_ZIP
                      , abc.BRKR_ADDR_2
                      , abc.BROKER_COUNTRY
                      , abc.BROKER_STATE

                      , ac.old_be_id AS CONTRACT
                      , ac.be_name AS CONTRACT_NAME
                      , c.CONTRACT_NBR

                      , c.FRNCHS_EST_AMT
                      , c.WRRNT_RSK_PRG
                      , c.STOP_PYMNT_FLG
                      , c.STOP_PYMNT_TXT
                      , c.STOP_PYMNT_DT
                      , c.WRRNT_INDSTR_LOSS
                      , c.LC_LOSS_RATIO_BGN_PCT
                      , c.CANCELED_DT
                      , c.OCC_LMT_AMT
                      , c.OCC_LMT_PCT
                      , c.LC_LOSS_RATIO_END_PCT
                      , c.LC_EXCSS_RT_BGN_PCT
                      , c.LC_EXCSS_RT_END_PCT
                      , c.PROFIT_COMM_ADJ_FNL_DT
                      , c.PROFIT_COMM_ADJ_FREQ
                      , c.MGMT_EXP_AFTR
                      , c.MGMT_BASE
                      , c.OCC_LMT_PCT_PREM
                      , c.ANN_AGG_DED_LMT_PCT_PREM
                      , c.ANN_AGG_DED_AMT_CENT_PCT
                      , c.INDXN_CLSE_TYPE
                      , c.PROFIT_COMM_TYP
                      , c.COMM_PCT
                      , c.PROFIT_COMM_ADJ_FRST_DT
                      , c.OCC_LMT_AWAC_AMT
                      , c.ANN_AGG_DED_LMT_DESC
                      , c.ANN_AGG_DED_AWAC_AMT
                      , c.ANN_AGG_DED_LMT_AMT
                      , c.INDXN_CLSE_MRGN
                      , c.INDXN_CLSE_INDX_NM
                      , c.INDXN_CLSE_CURR
                      , c.CUR_LR_CAP_LMT_PCT
                      , c.CUR_LR_CAP_LMT_PCT_PREM
                      , c.CUR_LR_AMT_CENT_PCT
                      , c.CANCELED_BY
                      , c.CANCELED_RSN
                      , c.ACTIVE_DT
                      , c.REACTIVE_DT
                      , c.TERM_CONTNS
                      , c.CANCELBLE_DAYS
                      , c.CANCELBLE_FREQ
                      , c.ANN_AGG_DED_LMT_PCT
                      , c.PNOC_BY
                      , c.AGG_LMT_DESC
                      , c.GRP_NAME
                      , c.CUR_LR_CAP_LMT_DESC
                      , c.CUR_LR_CAP_LMT_AMT
                      , c.AGG_LMT_PCT_PREM
                      , c.OCC_LMT_DESC
                      , c.AGG_LMT_AMT
                      , c.AGG_LMT_PCT
                      , c.AGG_LMT_AWAC_AMT
                      , c.SOB_RETRO_FAC_PCT
                      , c.SOB_TRTY_PCT
                      , c.SOB_DIRECT_PRM_PCT
                      , c.SOB_TOTAL_PCT
                      , c.AWAC_LND_REFR
                      , c.PSAC_NBR
                      , c.LIRMA_BUS
                      , c.AUTHRZD_LN_PCT
                      , c.EST_SGND_LN_PCT
                      , c.ACTL_SGND_LN
                      , c.ASSTD_TRTY_NBR
                      , c.US_COAST
                      , c.CLMS_PROCSS_CLM_DEPT
                      , c.INCL_WORKERS_COMP
                      , c.ACTL_REV
                      , c.OCC_LMT_AMT_CENT_PCT
                      , c.INRNG_RI
                      , c.AUTO_CALC_UNERND_PREM
                      , c.ASSM_LIAB_CUT
                      , c.REV_QUAL_CNTRL
                      , c.ACCMD_BUS
                      , c.UNUSL_LOSS_LMTNS
                      , c.AWAC_LEAD
                      , c.SOB_RETRO_PCT
                      , c.UW_YR AS UNDERWRITING_YEAR
                      , c.TIRS_UW_VER_NBR
                      , c.RENEW_SUBMSS
                      , c.CRTD
                      , c.LAST_UPDT
                      , c.CUR_LR_AWAC_AMT
                      , c.FRNCHS_MIN_AMT
                      , c.FRNCHS_MAX_AMT
                      , c.AGG_LMT_AMT_CENT_PCT
                      , c.LC_CDNG_CMP_TKBK_BEG
                      , c.LP_LOSS_RATIO_BEG_PCT
                      , c.LP_LOSS_RATIO_END
                      , c.LLOYDS_BOX
                      , c.SGND_LN_SLIP_ORD_PCT
                      , c.SLIP_ORDR_PCT
                      , c.DWNGRD_CLSE
                      , c.RTNG_AGNCY_TRIG
                      , c.TWO_WAY_TRIG
                      , c.THRSH
                      , c.TIME_PRD
                      , c.CDNG_COMPANY_REF
                      , c.CDNG_COMPANY_CONT
                      , c.BRKR_REF
                      , c.BRKR_CONT
                      , c.BILL_COMPANY_REF
                      , c.BILL_COMPANY_CONT
                      , c.INCEPT_DT
                      , c.EFF_DT
                      , c.EXP_DT
                      , c.LP_CDNG_CMP_TKBK_BEG_PCT
                      , c.XPL_DESC
                      , c.XPL_OCC_LMT
                      , c.XPL_PCT
                      , c.XPL_ANN_AGG
                      , c.ECO_DESC
                      , c.ECO_OCC_LMT
                      , c.ECO_PCT
                      , c.ECO_ANN_AGG
                      , c.INDXN_CLSE_INDX
                      , c.INDXN_CLSE_DT
                      , c.TERMS_TRD_DT
                      , c.LAST_UW_AUDIT_DT
                      , c.MULTI_YR_FROM
                      , c.MULTI_YR_TO
                      , c.LMT_CURR_CD
                      , acur.BE_NAME AS LMT_CURR_NAME
                      , c.PLCY_SRC
                      , c.CNTRCT_REF AS CONTRACT_REFERENCE
                      , c.FIN_LOB AS FINANCIAL_LOB
                      , c.LMT_EXCHANGE_RATE
                      , '$NOOID' AS CNTRCT_SEC  -- not set at this level
                      , 'Not classified at this level' AS SECTION_STATUS
                      , 'Not classified at this level' AS SECTION_REFERENCE
                      --, ade.be_name AS CONTRACT_NAME
                      , ade.old_be_id AS DEPT
                      , ade.be_name AS DEPT_NAME
                      , c.DEPT_CD
                      , '$NOOID' AS BRCH_GRP_PARENT
                      , '$NOOID' AS BRKRGRP_PARENT
                        ,1 AS source_key  -- openbox
            FROM edw_staging.openbox.Contract c
            JOIN EDW_PREPROD.cognos.ATT_CONTRACT ac
             ON ac.CONTRACT_NBR = c.CONTRACT_NBR
             AND ac.end_date > @run_date
             AND ac.start_date <= @run_date
             --LEFT JOIN edw_staging.dbo.TIRS_STG_CBE_ContractSection_LLYDS cs
            --ON c.SUB_DEPT_CD = cs.SUB_DEPT_CD
            --LEFT JOIN edw_staging.dbo.TIRS_STG_CBE_SubDepartment_LLYDS sd
            LEFT JOIN EDW_PREPROD.cognos.[ATT_SUB_DEPT] sd
            ON c.SUB_DEPT_CD = sd.SUB_DEPT_CD
             AND sd.end_date > @run_date
             AND sd.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.[ATT_DIV] ad
            ON c.DIV_CD = ad.DIV_CD
             AND ad.end_date > @run_date
             AND ad.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.[ATT_COMPANY_DOMICILE] cd
            ON c.CTRY_CD = cd.CTRY_CD
             AND cd.end_date > @run_date
             AND cd.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.att_bill_company bc
            ON c.BILL_COMPANY_CD = bc.BILL_COMPANY_CD
             AND bc.end_date > @run_date
             AND bc.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_CEDNG_COMPANY cc
            ON c.CEDNG_COMPANY_CD = cc.CEDNG_COMPANY_CD
             AND cc.end_date > @run_date
             AND cc.start_date <= @run_date

            --LEFT JOIN EDW_PREPROD.[dbo].ATT_TRTY_FAC tc  -- very simple dim - could do without?
            --ON c.TRTY_FAC_CD = tc.TRTY_FAC_CD
            -- AND tc.end_date > @run_date
            -- AND tc.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_RPT_OFF ro
            ON c.RPT_OFF_CD = ro.RPT_OFF_CD
             AND ro.end_date > @run_date
             AND ro.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_EXPOS e
            ON c.EXPOS_CD = e.EXPOS_CD
             AND e.end_date > @run_date
             AND e.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_CUR_UW cu
            ON c.CUR_UW_CD = cu.CUR_UW_CD
             AND cu.end_date > @run_date
             AND cu.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_ORIG_UW ou
            ON c.ORIG_UW_CD = ou.ORIG_UW_CD
             AND ou.end_date > @run_date
             AND ou.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_CNTRCT_STATUS cs
            ON c.CNTRCT_STATUS_CD = cs.CNTRCT_STATUS_CD
             AND cs.end_date > @run_date
             AND cs.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_BRKR_COMPANY abc
            ON c.BRKR_COMPANY_CD = abc.BRKR_COMPANY_CD
             AND abc.end_date > @run_date
             AND abc.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_TIRS_ORIG_CURR acur
            ON c.LMT_CURR_CD COLLATE DATABASE_DEFAULT = acur.TIRS_ORIG_CURR_CD
             AND acur.end_date > @run_date
             AND acur.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_DEPT ade
            ON c.DEPT_CD = ade.DEPT_CD
             AND ade.end_date > @run_date
             AND ade.start_date <= @run_date
  
            --WHERE c.CONTRACT_NBR = 'P28426KB2021'
            --ORDER BY c.CONTRACT_NBR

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



