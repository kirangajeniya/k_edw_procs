-- Database: AW_STG
-- Schema: cognos
-- Procedure: usp_stage_map_contract_tirs_level_1




-- exec cognos.[usp_stage_map_contract_tirs_level_1]
-- select * from cognos.map_contract

CREATE PROCEDURE cognos.[usp_stage_map_contract_tirs_level_1]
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
	                DEPT ,
	                DEPT_NAME ,
	                DEPT_CD ,
	                DIV ,
	                DIV_NAME ,
	                DIV_CD ,
	                BRKR_PARENT_COMP ,
	                BRKR_PARENT_CD ,
	                BRKR_PARENT_COMP_NAME ,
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

	                FRNCHS_EST_AMT ,
	                FRNCHS_MIN_AMT ,
	                FRNCHS_MAX_AMT ,

	                STOP_PYMNT_FLG ,
	                STOP_PYMNT_TXT ,
	                STOP_PYMNT_DT ,
	                WRRNT_RSK_PRG ,
	                WRRNT_INDSTR_LOSS ,
	                CANCELED_DT ,
	                CANCELED_BY ,
	                CANCELED_RSN ,
	                CANCELBLE_DAYS ,
	                CANCELBLE_FREQ ,
	                LC_LOSS_RATIO_BGN_PCT ,
	                LC_LOSS_RATIO_END_PCT ,
	                LC_EXCSS_RT_BGN_PCT ,
	                LC_EXCSS_RT_END_PCT ,
                  PROFIT_COMM_TYP ,
                  PROFIT_COMM_ADJ_FRST_DT ,
                  PROFIT_COMM_ADJ_FNL_DT ,
                  PROFIT_COMM_ADJ_FREQ ,
	                MGMT_EXP_AFTR ,
	                MGMT_BASE ,

                  OCC_LMT_DESC ,
	                OCC_LMT_AMT ,
	                OCC_LMT_PCT ,
	                OCC_LMT_PCT_PREM ,
	                OCC_LMT_AMT_CENT_PCT ,
	                OCC_LMT_AWAC_AMT ,

                  ANN_AGG_DED_LMT_DESC ,
	                ANN_AGG_DED_LMT_AMT ,
	                ANN_AGG_DED_LMT_PCT ,
	                ANN_AGG_DED_LMT_PCT_PREM,
	                ANN_AGG_DED_AMT_CENT_PCT  ,
	                ANN_AGG_DED_AWAC_AMT  ,

                  CUR_LR_CAP_LMT_DESC ,
	                CUR_LR_CAP_LMT_AMT ,
	                CUR_LR_CAP_LMT_PCT ,
	                CUR_LR_CAP_LMT_PCT_PREM  ,
	                CUR_LR_AMT_CENT_PCT ,
                  CUR_LR_AWAC_AMT ,

	                AGG_LMT_DESC ,
	                AGG_LMT_AMT ,
	                AGG_LMT_PCT ,
                  AGG_LMT_PCT_PREM ,
	                AGG_LMT_AMT_CENT_PCT ,
	                AGG_LMT_AWAC_AMT ,

	                XPL_DESC ,
	                XPL_OCC_LMT ,
	                XPL_PCT ,
	                XPL_ANN_AGG,

	                ECO_DESC ,
	                ECO_OCC_LMT,
	                ECO_PCT ,
	                ECO_ANN_AGG ,


	                INDXN_CLSE_TYPE ,
	                INDXN_CLSE_MRGN ,
	                INDXN_CLSE_INDX ,
                  INDXN_CLSE_DT ,
                  INDXN_CLSE_INDX_NM ,
	                INDXN_CLSE_CURR ,
	                

                  COMM_PCT  ,
	                ACTIVE_DT ,
	                REACTIVE_DT ,
	                TERM_CONTNS ,
	                PNOC_BY ,
	                GRP_NAME ,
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
	                INRNG_RI ,
	                AUTO_CALC_UNERND_PREM ,
	                ASSM_LIAB_CUT ,
	                REV_QUAL_CNTRL ,
	                ACCMD_BUS ,
	                UNUSL_LOSS_LMTNS ,
	                AWAC_LEAD ,
                  SOB_TRTY_PCT ,
                  SOB_DIRECT_PRM_PCT ,
                  SOB_TOTAL_PCT ,
                  SOB_RETRO_PCT ,
                  SOB_RETRO_FAC_PCT ,
	                UNDERWRITING_YEAR,
	                TIRS_UW_VER_NBR ,
	                RENEW_SUBMSS ,
	                CRTD ,
	                LAST_UPDT ,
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
	                BRCH_GRP_PARENT ,
	                BRKRGRP_PARENT
                  --,ActuarialLob
                  ,source_key
                )

--DECLARE @run_date AS DATETIME  = GETDATE();

                SELECT  1 AS contract_level ,
                        ac.old_be_id AS be_id ,
                        ac.start_date AS START_DATE ,
                        '12/31/9999' AS END_DATE
                      , sd.old_be_id AS SUB_DEPT
                      , sd.be_name AS SUB_DEPT_NAME
                      , c.SUB_DEPT_CD AS SUB_DEPT_CD
                      , ade.old_be_id AS DEPT
                      , ade.be_name AS DEPT_NAME
                      , ade.DEPT_CD
                      , ad.old_be_id AS DIV
                      , ad.be_name AS DIV_NAME
                      , c.DIV_CD AS DIV_CD

                      , bp.old_be_id AS BRKR_PARENT_COMP
                      , c.BRKR_PARENT_CD AS BRKR_PARENT_CD
                      , bp.be_name AS BRKR_PARENT_COMP_NAME

                      , '12245604' AS ACCML_RSK 
                      , 'Uncoded' AS ACCML_RSK_NAME
                      , '-9999' AS ACCML_RSK_CD -- trty_master.accum_risk_cd always NULL

                      , usr.old_be_id AS LAST_UPDT_USER
                      , usr.be_name AS LAST_UPDT_USER_NAME
                      , c.LAST_UPDT_USER_CD 

                      , '12261289' AS VAT
                      , 'Uncoded' AS VAT_NAME
                      , '-9999' AS VAT_CD -- trty_master.vat_cd always NULL

                      , prty.old_be_id AS CNTRCT_PRTY
                      , prty.BE_NAME AS CNTRCT_PRTY_NAME
                      , c.CNTRCT_PRTY_CD 

                      , cd.old_be_id AS COMPANY_DOMICILE
                      , cd.BE_NAME AS COMPANY_DOMICILE_NAME
                      , c.CTRY_CD 

                      , mc.old_be_id AS MG_COMPANY
                      , mc.be_name AS MGA_COMPANY_NAME
                      , c.MGA_COMPANY_CD
                      , mc.MGA_PROD_KEY
                      , mc.MGA_ADDR_2
                      , mc.MGA_TAX_ID
                      , mc.MGA_CITY
                      , mc.MGA_ADDR_3
                      , mc.MGA_NAIC
                      , mc.MGA_ADDR_1
                      , mc.MGA_ZIP
                      , mc.MGA_PHONE
                      , mc.MGA_STATUS_FLG
                      , mc.MGA_PROD_NBR
                      , mc.MGA_PARENT_KEY

                      , bc.old_be_id AS BILL_COMPANY
                      , bc.be_name AS BILL_COMPANY_NAME
                      , c.BILLING_COMPANY_CD AS BILL_COMPANY_CD  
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

                      , CASE WHEN c.TRTY_FAC_CD = 'T' THEN '12261192' WHEN c.TRTY_FAC_CD = 'F' THEN '12261188' ELSE '$NOOID' END AS TRTY_FAC
                      , CASE WHEN c.TRTY_FAC_CD = 'T' THEN 'Treaty' WHEN c.TRTY_FAC_CD = 'F' THEN 'FAC' ELSE 'Not classified at this level' END AS TRTY_FAC_NAME
                      , c.TRTY_FAC_CD  

                      , CASE WHEN c.ASSM_CEDED_CD = 'A' THEN '12261158' WHEN c.ASSM_CEDED_CD = 'C' THEN '12261162' ELSE '$NOOID' END AS TIRS_UW_ASSM_CEDED
                      , CASE WHEN c.ASSM_CEDED_CD = 'A' THEN 'Assumed' WHEN c.ASSM_CEDED_CD = 'C' THEN 'Ceded' ELSE 'Not classified at this level' END AS TIRS_UW_ASSM_CEDED_NAME  -- trty_master.assumed_ceded_flg = periods.assumed
                      , ISNULL(c.ASSM_CEDED_CD,'-9999') AS TIRS_UW_ASSM_CEDED_CD  

                      , CASE WHEN c.PRO_RATA_XOL_NAME = 'XOL' THEN '12256087' WHEN c.PRO_RATA_XOL_NAME = 'Pro Rata' THEN '12256083' ELSE '$NOOID' END AS PRO_RATA_XOL
                      , c.PRO_RATA_XOL_NAME AS PRO_RATA_XOL_NAME
                      , CASE WHEN c.PRO_RATA_XOL_NAME = 'XOL' THEN 'X' WHEN c.PRO_RATA_XOL_NAME = 'Pro Rata' THEN 'P' ELSE '-9999' END AS PRO_RATA_XOL_CD

                      , dae.old_be_id AS DFND_ACT_EXPOS
                      , dae.be_name AS DFND_ACT_EXPOS_NAME
                      , c.DFND_ACT_EXPOS_CD AS DFND_ACT_EXPOS_CD  

                      , sc.old_be_id AS SCHDL_COMPANY
                      , sc.be_name AS SCHDL_COMPANY_NAME
                      , c.SCHDL_COMPANY_CD 
                      , sc.SCHDL_PARENT_KEY AS SCHDL_PARENT_KEY
                      , sc.SCHDL_STATUS_FLG AS SCHDL_STATUS_FLG
                      , sc.SCHDL_ZIP AS SCHDL_ZIP
                      , sc.SCHDL_NAIC AS SCHDL_NAIC
                      , sc.SCHDL_TAX_ID AS SCHDL_TAX_ID
                      , sc.SCHDL_PROD_NBR AS SCHDL_PROD_NBR
                      , sc.SCHDL_ADDR_1 AS SCHDL_ADDR_1
                      , sc.SCHDL_PHONE AS SCHDL_PHONE
                      , sc.SCHDL_PROD_KEY AS SCHDL_PROD_KEY
                      , sc.SCHDL_CITY AS SCHDL_CITY
                      , sc.SCHDL_ADDR_3 AS SCHDL_ADDR_3
                      , sc.SCHDL_ADDR_2 AS SCHDL_ADDR_2

                      , te.old_be_id AS TRROR_EXPOS
                      , te.be_name AS TRROR_EXPOS_NAME
                      , c.TRROR_EXPOS_CD

                      , '12252214' AS CLM_TPA_COMPANY
                      , 'Uncoded' AS CLM_TPA_COMPANY_NAME
                      , '-9999' AS CLM_TPA_COMPANY_CD -- Not Used by TIRS
                      , '-9999' AS CLM_TPA_PROD_KEY
                      , '-9999' AS CLM_TPA_NAIC
                      , '-9999' AS CLM_TPA_PARENT_KEY
                      , 'Uncoded' AS CLM_TPA_CITY
                      , 'Uncoded' AS CLM_TPA_ADDR_2
                      , '-9999' AS CLM_TPA_ZIP
                      , '-9999' AS CLM_TPA_TAX_ID
                      , 'Uncoded' AS CLM_TPA_ADDR_3
                      , '-9999' AS CLM_TPA_STATUS_FLG
                      , '-9999' AS CLM_TPA_PROD_NBR
                      , '-9999' AS CLM_TPA_PHONE
                      , 'Uncoded' AS CLM_TPA_ADDR_1

                      , ro.old_be_id AS RPT_OFF
                      , ro.be_name AS RPT_OFF_NAME
                      , c.RPT_OFF_CD 

					  --note dbo table being used here...
			          -- do we need to maintain a cognos version of this table? Y2K was a long time ago...
					  --Only TIRS has this field
                      , y2k.BE_ID AS Y2K_EXPOS
                      , y2k.BE_NAME AS Y2K_EXPOS_NAME
                      , c.Y2K_EXPOS_CD

                      , e.old_be_id AS EXPOS
                      , e.be_name AS EXPOS_NAME
                      , c.EXPOS_TERR_CD AS EXPOS_CD

                      , ne.old_be_id AS NBC_EXPOS
                      , ne.be_name AS NBC_EXPOS_NAME
                      , c.NBC_EXPOS_CD AS NBC_EXPOS_CD

                      , et.old_be_id AS EXPOS_TERR
                      , et.be_name AS EXPOS_TERR_NAME
                      , c.EXPOS_TERR_CD 

                      , cu.old_be_id AS CUR_UW
                      , cu.be_name AS CUR_UW_NAME
                      , c.CUR_UW_CD

                      , origcu.old_be_id AS ORIG_UW
                      , origcu.be_name AS ORIG_UW_NAME
                      , c.ORIG_UW_CD AS ORIG_UW_CD  

                      , CASE WHEN c.TRTY_FAC_CD = 'T' THEN '12254462' WHEN c.TRTY_FAC_CD = 'F' THEN '12254458' ELSE '$NOOID' END AS CNTRCT_TYP
                      , CASE WHEN c.TRTY_FAC_CD = 'T' THEN 'Treaty' WHEN c.TRTY_FAC_CD = 'F' THEN 'FAC' ELSE 'Not classified at this level' END AS CNTRCT_TYP_NAME
                      , c.TRTY_FAC_CD AS CNTRCT_TYP_CD 

                      
                      , cs.old_be_id AS CNTRCT_STATUS
                      , cs.be_name AS CNTRCT_STATUS_NAME
                      , cs.CNTRCT_STATUS_CD

                      , CASE WHEN c.NEW_RENW_CD = 'N' THEN '12255908' WHEN c.NEW_RENW_CD = 'R' THEN '12255912' ELSE '$NOOID' END AS NEW_RENW
                      , CASE WHEN c.NEW_RENW_CD = 'N' THEN 'New' WHEN c.NEW_RENW_CD = 'R' THEN 'Renewal' ELSE 'Not classified at this level' END AS NEW_RENW_NAME
                      , c.NEW_RENW_CD

                      , '$NOOID' AS LYR
                      , 'Not classified at this level' AS LYR_NAME
                      , 'Not classified at this level' AS LYR_CD  -- SECTION LEVEL

                      , '$NOOID' AS SIR
                      , 'Not classified at this level' AS SIR_NAME
                      , 'Not classified at this level' AS SIR_CD  -- SECTION LEVEL

                      , '$NOOID' AS TIRS_UW_ALAE
                      , 'Not classified at this level' AS TIRS_UW_ALAE_NAME
                      , 'Not classified at this level' AS TIRS_UW_ALAE_CD -- SECTION LEVEL

                      ,  '$NOOID' AS RT_BASIS
                      , 'Not classified at this level' AS RT_BASIS_NAME
                      , 'Not classified at this level' AS RT_BASIS_CD -- SECTION LEVEL

                      , '$NOOID' AS SUNST_CLSE
                      , 'Not classified at this level' AS SUNST_CLSE_NAME
                      , 'Not classified at this level' AS SUNST_CLSE_CD  -- SECTION LEVEL

                      , '$NOOID' AS LOSS_PRD
                      , 'Not classified at this level' AS LOSS_PRD_NAME
                      , 'Not classified at this level' AS LOSS_PRD_CD -- SECTION LEVEL

                      , '$NOOID' AS LOSS_BASIS
                      , 'Not classified at this level' AS LOSS_BASIS_NAME
                      , 'Not classified at this level' AS LOSS_BASIS_CD -- SECTION LEVEL

                      , '$NOOID' AS ATTACH_BASIS
                      , 'Not classified at this level' AS ATTACH_BASIS_NAME
                      , 'Not classified at this level' AS ATTACH_BASIS_CD

                      , '$NOOID' AS PREM_ADJ_FREQ
                      , 'Not classified at this level' AS PREM_ADJ_FREQ_NAME
                      , 'Not classified at this level' AS PREM_ADJ_FREQ_CD

                      , '$NOOID' AS TRTY_TYPE
                      , 'Not classified at this level' AS TRTY_TYPE_NAME
                      , 'Not classified at this level' AS TRTY_TYPE_CD

                      , '$NOOID' AS RI_COV
                      , 'Not classified at this level' AS RI_COV_NAME
                      , 'Not classified at this level' AS RI_COV_CD

                      , brc.old_be_id AS BRKR_COMPANY
                      , brc.be_name AS BRKR_COMPANY_NAME
                      , c.BRKR_COMPANY_CD
                      , brc.BRKR_PARENT_KEY AS BRKR_PARENT_KEY
                      , brc.BRKR_ADDR_1 AS BRKR_ADDR_1
                      , brc.BRKR_STATUS_FLG AS BRKR_STATUS_FLG
                      , brc.BRKR_ADDR_3 AS BRKR_ADDR_3
                      , brc.BROKER_NAIC AS BROKER_NAIC
                      , brc.BRKR_PHONE AS BRKR_PHONE
                      , brc.BRKR_CITY AS BRKR_CITY
                      , brc.BRKR_PROD_KEY AS BRKR_PROD_KEY
                      , brc.BRKR_TAX_ID AS BRKR_TAX_ID
                      , brc.BRKR_PROD_NBR
                      , brc.BRKR_ZIP AS BRKR_ZIP
                      , brc.BRKR_ADDR_2 AS BRKR_ADDR_2
                      , brc.BROKER_COUNTRY 
                      , brc.BROKER_STATE

                      , ac.old_be_id AS CONTRACT
                      , ac.be_name AS CONTRACT_NAME
                      , c.CONTRACT_NBR

                      , c.FRNCHS_EST_AMT
                      , c.FRNCHS_MIN_AMT AS SEC_FRNCHS_MIN_AMT 
                      , c.FRNCHS_MAX_AMT AS SEC_FRNCHS_MAX_AMT 

                      , c.STOP_PYMNT_FLG  
                      , c.STOP_PYMNT_TXT  
                      , c.STOP_PYMNT_DT  
                      , ac.WRRNT_RSK_PRG AS WRRNT_RSK_PRG
                      , ac.WRRNT_INDSTR_LOSS AS WRRNT_INDSTR_LOSS
                      , ac.CANCELED_DT AS CANCELED_DT
                      , c.CANCELED_BY
                      , c.CANCELED_RSN 
                      , c.CANCELBLE_DAYS
                      , c.CANCELBLE_FREQ  

                      , c.LC_LOSS_RATIO_BGN_PCT AS LC_LOSS_RATIO_BGN_PCT
                      , c.LC_LOSS_RATIO_END_PCT  
                      , c.LC_EXCSS_RT_BGN_PCT   
                      , c.LC_EXCSS_RT_END_PCT   
                      , c.PROFIT_COMM_TYP   
                      , c.PROFIT_COMM_ADJ_FRST_DT 
                      , c.PROFIT_COMM_ADJ_FNL_DT  
                      , c.PROFIT_COMM_ADJ_FREQ

                      , c.MGMT_EXP_AFTR
                      , c.MGMT_BASE

                      , c.OCC_LMT_DESC 
                      , c.OCC_LMT_AMT
                      , c.OCC_LMT_PCT
                      , c.OCC_LMT_PCT_PREM
                      , c.OCC_LMT_AMT_CENT_PCT
                      , c.OCC_LMT_AWAC_AMT


                      , c.ANN_AGG_DED_LMT_DESC 
                      , c.ANN_AGG_DED_LMT_AMT 
                      , c.ANN_AGG_DED_LMT_PCT 
                      , c.ANN_AGG_DED_LMT_PCT_PREM
                      , c.ANN_AGG_DED_AMT_CENT_PCT
                      , c.ANN_AGG_DED_AWAC_AMT                     

                      , c.CUR_LR_CAP_LMT_DESC
                      , c.CUR_LR_CAP_LMT_AMT
                      , c.CUR_LR_CAP_LMT_PCT
                      , c.CUR_LR_CAP_LMT_PCT_PREM
                      , c.CUR_LR_AMT_CENT_PCT
                      , c.CUR_LR_AWAC_AMT

                      , c.AGG_LMT_DESC
                      , c.AGG_LMT_AMT
                      , c.AGG_LMT_PCT
                      , c.AGG_LMT_PCT_PREM
                      , c.AGG_LMT_AMT_CENT_PCT
                      , c.AGG_LMT_AWAC_AMT

                      , c.XPL_DESC 
                      , c.XPL_OCC_LMT
                      , c.XPL_PCT
                      , c.XPL_ANN_AGG

                      , c.ECO_DESC
                      , c.ECO_OCC_LMT
                      , c.ECO_PCT
                      , c.ECO_ANN_AGG

                      , c.INDXN_CLSE_TYPE
                      , c.INDXN_CLSE_MRGN  
                      , c.INDXN_CLSE_INDX
                      , c.INDXN_CLSE_DT
                      , c.INDXN_CLSE_INDX_NM
                      , c.INDXN_CLSE_CURR

                      , c.COMM_PCT
                      , c.ACTIVE_DT
                      , c.REACTIVE_DT 
                      , c.TERM_CONTNS
                      , c.PNOC_BY  
                      , c.GRP_NAME 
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
                      , c.INRNG_RI  
                      , c.AUTO_CALC_UNERND_PREM
                      , c.ASSM_LIAB_CUT 
                      , c.REV_QUAL_CNTRL 
                      , c.ACCMD_BUS
                      , c.UNUSL_LOSS_LMTNS  
                      , c.AWAC_LEAD 
                      , c.SOB_TRTY_PCT  
                      , c.SOB_DIRECT_PRM_PCT  
                      , c.SOB_TOTAL_PCT  
                      , c.SOB_RETRO_PCT  
                      , c.SOB_RETRO_FAC_PCT 
                      , c.UNDERWRITING_YEAR
                      , c.TIRS_UW_VER_NBR
                      , c.RENEW_SUBMSS
                      , c.CRTD
                      , FORMAT(CONVERT(DATE,c.LAST_UPDT),'MM/dd/yyy') AS LAST_UPDT 
                      , c.LC_CDNG_CMP_TKBK_BEG  
                      , c.LP_LOSS_RATIO_BEG_PCT 
                      , c.LP_LOSS_RATIO_END
                      , c.LLOYDS_BOX  
                      , c.SGND_LN_SLIP_ORD_PCT
                      , c.SLIP_ORDR_PCT
                      , c.DWNGRD_CLSE
                      , c.RTNG_AGNCY_TRIG
                      , C.TWO_WAY_TRIG  
                      , c.THRSH
                      , c.TIME_PRD
                      , c.CDNG_COMPANY_REF
                      , c.CDNG_COMPANY_CONT
                      , c.BRKR_REF  
                      , c.BRKR_CONT 
                      , c.BILL_COMPANY_REF  
                      , c.BILL_COMPANY_CONT
                      , c.INCEPT_DT AS INCEPT_DT
                      , c.EFF_DT
                      , c.EXP_DT 
                      , c.LP_CDNG_CMP_TKBK_BEG_PCT

                      , c.TERMS_TRD_DT AS TERMS_TRD_DT
                      , c.LAST_UW_AUDIT_DT AS LAST_UW_AUDIT_DT
                      , c.MULTI_YR_FROM
                      , c.MULTI_YR_TO
                      , c.LMT_CURR_CD 
                      , c.LMT_CURR_NAME
                      , 'TIRS' AS PLCY_SRC
                      , c.CONTRACT_REFERENCE AS CONTRACT_REFERENCE 
                      , c.FINANCIAL_LOB    --xrf_sun_tcode_mappings.t2_code
                      , c.LMT_EXCHANGE_RATE  -- all NULL or zero in TIRS
                      , '$NOOID' AS CNTRCT_SEC  -- not set at this level
                      , 'Not classified at this level' AS SECTION_STATUS
                      , 'Not classified at this level' AS SECTION_REFERENCE
                      , '7217018' AS BRCH_GRP_PARENT  -- only set for TIRS, but can't find a TIRS source for it... All set to 'Bermuda' in prod so matching that
                      , ISNULL(abg.old_be_id, '$NOOID') AS BRKRGRP_PARENT  -- BRKR_PARENT_CD
                      --, c.ActuarialLob  -- this field is added in map_contract_edw
                      , 4 AS source_key  -- tirs
-- , ad.old_be_id
-- , ade.old_be_id
-- , sd.old_be_id
			FROM edw_staging.tirs.contract c
            JOIN EDW_PREPROD.cognos.ATT_CONTRACT ac
             ON ac.CONTRACT_NBR = c.CONTRACT_NBR
             AND ac.end_date > @run_date
             AND ac.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.att_brkr_parent bp
            ON c.BRKR_PARENT_CD = bp.BRKR_PARENT_CD  
             AND bp.end_date > @run_date
             AND bp.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.[ATT_DIV] ad
            ON c.DIV_CD = ad.DIV_CD  
             AND ad.end_date > @run_date
             AND ad.start_date <= @run_date

            LEFT JOIN edw_staging.[tirs].[departments] d
            ON c.DEPT_CD = d.DEPT_NAME
			AND c.DIV_CD = d.DIV_CD

            LEFT JOIN EDW_PREPROD.cognos.ATT_DEPT ade
            ON d.DEPT_CD = ade.DEPT_CD
             AND d.DEPT_NAME = ade.BE_NAME
             AND ade.end_date > @run_date
             AND ade.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.[ATT_SUB_DEPT] sd
            ON c.SUB_DEPT_CD = sd.SUB_DEPT_CD  
             AND sd.end_date > @run_date
             AND sd.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.[ATT_COMPANY_DOMICILE] cd
            ON c.CTRY_CD = cd.CTRY_CD
             AND cd.end_date > @run_date
             AND cd.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.att_bill_company bc
            ON c.BILLING_COMPANY_CD = bc.BILL_COMPANY_CD
             AND bc.end_date > @run_date
             AND bc.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.att_brkr_company brc
            ON c.BRKR_COMPANY_CD = brc.BRKR_COMPANY_CD
             AND brc.end_date > @run_date
             AND brc.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_CEDNG_COMPANY cc
            ON c.CEDNG_COMPANY_CD = cc.CEDNG_COMPANY_CD
             AND cc.end_date > @run_date
             AND cc.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_MGA_COMPANY mc
            ON c.MGA_COMPANY_CD = mc.MGA_COMPANY_CD
             AND mc.end_date > @run_date
             AND mc.start_date <= @run_date

            --although tirs does not differientiate between ceding and schedule companies, we need to maintain an ATT_SCHDL_COMPANY table
            -- (with tirs ceding companies) as the legacy (dbo) ATT tables have different IDs...
            --LEFT JOIN EDW_PREPROD.cognos.ATT_CEDNG_COMPANY sc  -- ATT_SCHDL_COMPANY and ATT_CEDNG_COMPANY are the same for TIRS/tirs
            LEFT JOIN EDW_PREPROD.cognos.ATT_SCHDL_COMPANY sc  -- ATT_SCHDL_COMPANY and ATT_CEDNG_COMPANY are the same for TIRS/tirs
            ON c.SCHDL_COMPANY_CD = sc.SCHDL_COMPANY_CD
             AND sc.end_date > @run_date
             AND sc.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.att_trror_expos te
            ON c.TRROR_EXPOS_CD = te.TRROR_EXPOS_CD
             AND te.end_date > @run_date
             AND te.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_RPT_OFF ro
            ON c.RPT_OFF_CD = ro.RPT_OFF_CD
             AND ro.end_date > @run_date
             AND ro.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_EXPOS e
            ON c.EXPOS_TERR_CD = e.EXPOS_CD
             AND e.end_date > @run_date
             AND e.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_EXPOS_TERR et
            ON c.EXPOS_TERR_CD = et.EXPOS_TERR_CD
             AND et.end_date > @run_date
             AND et.start_date <= @run_date

            LEFT JOIN EDW_PREPROD.cognos.ATT_NBC_EXPOS ne
            ON c.NBC_EXPOS_CD = ne.NBC_EXPOS_CD
             AND ne.end_date > @run_date
             AND ne.start_date <= @run_date


            LEFT JOIN EDW_PREPROD.cognos.ATT_CUR_UW cu
            ON c.CUR_UW_CD = cu.CUR_UW_CD
             AND cu.end_date > @run_date
             AND cu.start_date <= @run_date

			LEFT JOIN EDW_PREPROD.cognos.ATT_ORIG_UW origcu
            ON c.ORIG_UW_CD = origcu.ORIG_UW_CD
             AND origcu.end_date > @run_date
             AND origcu.start_date <= @run_date
			 
			LEFT JOIN EDW_PREPROD.cognos.ATT_CNTRCT_STATUS cs
            ON c.CNTRCT_STATUS_NAME = cs.CNTRCT_STATUS_CD -- c.CNTRCT_STATUS_NAME is actually the code
             AND cs.end_date > @run_date
             AND cs.start_date <= @run_date
			 
			LEFT JOIN EDW_PREPROD.cognos.ATT_CNTRCT_PRTY prty
            ON c.CNTRCT_PRTY_CD = prty.CNTRCT_PRTY_CD 
             AND prty.end_date > @run_date
             AND prty.start_date <= @run_date
			 
			LEFT JOIN EDW_PREPROD.cognos.ATT_LAST_UPDT_USER usr
			ON c.LAST_UPDT_USER_CD COLLATE DATABASE_DEFAULT = usr.LAST_UPDT_USER_CD COLLATE DATABASE_DEFAULT
             AND usr.end_date > @run_date
             AND usr.start_date <= @run_date					  
			 
			LEFT JOIN EDW_PREPROD.cognos.ATT_DFND_ACT_EXPOS dae
			ON c.DFND_ACT_EXPOS_CD COLLATE DATABASE_DEFAULT = dae.DFND_ACT_EXPOS_CD COLLATE DATABASE_DEFAULT
             AND dae.end_date > @run_date
             AND dae.start_date <= @run_date	
			
			--note dbo table being used here...
			LEFT JOIN EDW_PREPROD.dbo.ATT_Y2K_EXPOS y2k  -- do we need to maintain a cognos version of this table? Y2K was a long time ago...
			ON c.Y2K_EXPOS_CD COLLATE DATABASE_DEFAULT = y2k.Y2K_EXPOS_CD COLLATE DATABASE_DEFAULT
             AND y2k.end_date > @run_date
             AND y2k.start_date <= @run_date	

			LEFT JOIN EDW_PREPROD.cognos.ATT_BRKRGRP abg  
			ON c.BRKR_PARENT_CD COLLATE DATABASE_DEFAULT = abg.BRKRGRP_CD COLLATE DATABASE_DEFAULT
             AND abg.end_date > @run_date
             AND abg.start_date <= @run_date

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



