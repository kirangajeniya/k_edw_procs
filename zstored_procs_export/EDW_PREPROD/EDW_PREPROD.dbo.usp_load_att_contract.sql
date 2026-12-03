-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_att_contract


 
CREATE  PROCEDURE dbo.usp_load_att_contract
AS
			                      
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50),
		@v_last_good_build_date DATETIME;

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP; 	
	
  --this is set in EDW2 SSIS package edw2_master, container edw2_build_alerts, task build control update script
  --we may need a new one for ri tables...
	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='ri_att_date' AND is_active = 1
  --SELECT * FROM EDW_PREPROD.edw2.build_control
    
	BEGIN

        BEGIN TRY 
 

/******************************************************************************************************************************************************************/
            BEGIN TRANSACTION; 

            MERGE dbo.att_contract t
            USING
                ( SELECT    old_be_id AS be_id ,
                            [start_date] ,
                            [end_date] ,
                            [be_name]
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
                           ,ACTIVE_DT
                           ,old_be_id
                  FROM      cognos.att_contract
                  WHERE     end_date = '12-31-9999'-- AND source_key > 1
                  AND       START_DATE >= @v_last_good_build_date-2
                ) AS s
            ON t.BE_ID COLLATE DATABASE_DEFAULT = s.old_be_id 
            WHEN MATCHED AND s.START_DATE >= @v_last_good_build_date 
            AND t.end_date = '12-31-9999'-- AND source_key > 1
                --AND (t.BE_ID LIKE 'D%' or t.BE_ID LIKE 'P%')
                THEN
                UPDATE SET
                         START_DATE = s.START_DATE ,
                         END_DATE = s.END_DATE ,
                         BE_NAME = s.BE_NAME ,
                         CONTRACT_NBR = s.CONTRACT_NBR
                        ,PLCY_SRC = s.PLCY_SRC
                        ,FINANCIAL_LOB = s.FINANCIAL_LOB
                        ,LMT_EXCHANGE_RATE = s.LMT_EXCHANGE_RATE
                        ,AGG_LMT_AMT = s.AGG_LMT_AMT
                        ,AGG_LMT_PCT_PREM = s.AGG_LMT_PCT_PREM
                        ,AGG_LMT_AMT_CENT_PCT = s.AGG_LMT_AMT_CENT_PCT
                        ,AGG_LMT_AWAC_AMT = s.AGG_LMT_AWAC_AMT
                        ,OCC_LMT_PCT_PREM = s.OCC_LMT_PCT_PREM
                        ,OCC_LMT_AMT_CENT_PCT = s.OCC_LMT_AMT_CENT_PCT
                        ,ANN_AGG_DED_LMT_PCT = s.ANN_AGG_DED_LMT_PCT
                        ,CUR_LR_CAP_LMT_DESC = s.CUR_LR_CAP_LMT_DESC
                        ,CUR_LR_CAP_LMT_PCT = s.CUR_LR_CAP_LMT_PCT
                        ,CUR_LR_CAP_LMT_PCT_PREM = s.CUR_LR_CAP_LMT_PCT_PREM
                        ,CUR_LR_AMT_CENT_PCT = s.CUR_LR_AMT_CENT_PCT
                        ,CUR_LR_AWAC_AMT = s.CUR_LR_AWAC_AMT
                        ,WRRNT_RSK_PRG = s.WRRNT_RSK_PRG
                        ,LC_LOSS_RATIO_BGN_PCT = s.LC_LOSS_RATIO_BGN_PCT
                        ,LC_EXCSS_RT_END_PCT = s.LC_EXCSS_RT_END_PCT
                        ,LC_CDNG_CMP_TKBK_BEG = s.LC_CDNG_CMP_TKBK_BEG
                        ,LP_LOSS_RATIO_BEG_PCT = s.LP_LOSS_RATIO_BEG_PCT
                        ,LP_LOSS_RATIO_END = s.LP_LOSS_RATIO_END
                        ,INDXN_CLSE_INDX_NM = s.INDXN_CLSE_INDX_NM
                        ,INDXN_CLSE_CURR = s.INDXN_CLSE_CURR
                        ,PROFIT_COMM_TYP = s.PROFIT_COMM_TYP
                        ,COMM_PCT = s.COMM_PCT
                        ,PROFIT_COMM_ADJ_FNL_DT = s.PROFIT_COMM_ADJ_FNL_DT
                        ,PROFIT_COMM_ADJ_FREQ = s.PROFIT_COMM_ADJ_FREQ
                        ,MGMT_BASE = s.MGMT_BASE
                        ,LAST_UPDT = s.LAST_UPDT
                        ,CLMS_PROCSS_CLM_DEPT = s.CLMS_PROCSS_CLM_DEPT
                        ,INRNG_RI = s.INRNG_RI
                        ,ASSM_LIAB_CUT = s.ASSM_LIAB_CUT
                        ,REV_QUAL_CNTRL = s.REV_QUAL_CNTRL
                        ,ACCMD_BUS = s.ACCMD_BUS
                        ,UNUSL_LOSS_LMTNS = s.UNUSL_LOSS_LMTNS
                        ,AWAC_LEAD = s.AWAC_LEAD
                        ,SOB_RETRO_FAC_PCT = s.SOB_RETRO_FAC_PCT
                        ,AWAC_LND_REFR = s.AWAC_LND_REFR
                        ,PSAC_NBR = s.PSAC_NBR
                        ,LLOYDS_BOX = s.LLOYDS_BOX
                        ,SGND_LN_SLIP_ORD_PCT = s.SGND_LN_SLIP_ORD_PCT
                        ,SLIP_ORDR_PCT = s.SLIP_ORDR_PCT
                        ,TIME_PRD = s.TIME_PRD
                        ,BRKR_CONT = s.BRKR_CONT
                        ,BILL_COMPANY_REF = s.BILL_COMPANY_REF
                        ,EFF_DT = s.EFF_DT
                        ,LP_CDNG_CMP_TKBK_BEG_PCT = s.LP_CDNG_CMP_TKBK_BEG_PCT
                        ,XPL_OCC_LMT = s.XPL_OCC_LMT
                        ,XPL_ANN_AGG = s.XPL_ANN_AGG
                        ,ECO_OCC_LMT = s.ECO_OCC_LMT
                        ,TERMS_TRD_DT = s.TERMS_TRD_DT
                        ,MULTI_YR_FROM = s.MULTI_YR_FROM
                        ,STOP_PYMNT_FLG = s.STOP_PYMNT_FLG
                        ,STOP_PYMNT_DT = s.STOP_PYMNT_DT
                        ,CANCELED_DT = s.CANCELED_DT
                        ,CANCELED_BY = s.CANCELED_BY
                        ,CANCELED_RSN = s.CANCELED_RSN
                        ,REACTIVE_DT = s.REACTIVE_DT
                        ,TERM_CONTNS = s.TERM_CONTNS
                        ,CANCELBLE_DAYS = s.CANCELBLE_DAYS
                        ,CANCELBLE_FREQ = s.CANCELBLE_FREQ
                        ,CONTRACT_REFERENCE = s.CONTRACT_REFERENCE
                        ,GRP_NAME = s.GRP_NAME
                        ,AGG_LMT_PCT = s.AGG_LMT_PCT
                        ,OCC_LMT_DESC = s.OCC_LMT_DESC
                        ,OCC_LMT_AMT = s.OCC_LMT_AMT
                        ,OCC_LMT_PCT = s.OCC_LMT_PCT
                        ,OCC_LMT_AWAC_AMT = s.OCC_LMT_AWAC_AMT
                        ,ANN_AGG_DED_LMT_DESC = s.ANN_AGG_DED_LMT_DESC
                        ,ANN_AGG_DED_LMT_AMT = s.ANN_AGG_DED_LMT_AMT
                        ,ANN_AGG_DED_LMT_PCT_PREM = s.ANN_AGG_DED_LMT_PCT_PREM
                        ,ANN_AGG_DED_AMT_CENT_PCT = s.ANN_AGG_DED_AMT_CENT_PCT
                        ,ANN_AGG_DED_AWAC_AMT = s.ANN_AGG_DED_AWAC_AMT
                        ,CUR_LR_CAP_LMT_AMT = s.CUR_LR_CAP_LMT_AMT
                        ,FRNCHS_MIN_AMT = s.FRNCHS_MIN_AMT
                        ,FRNCHS_MAX_AMT = s.FRNCHS_MAX_AMT
                        ,FRNCHS_EST_AMT = s.FRNCHS_EST_AMT
                        ,WRRNT_INDSTR_LOSS = s.WRRNT_INDSTR_LOSS
                        ,LC_LOSS_RATIO_END_PCT = s.LC_LOSS_RATIO_END_PCT
                        ,LC_EXCSS_RT_BGN_PCT = s.LC_EXCSS_RT_BGN_PCT
                        ,INDXN_CLSE_MRGN = s.INDXN_CLSE_MRGN
                        ,INDXN_CLSE_TYPE = s.INDXN_CLSE_TYPE
                        ,PROFIT_COMM_ADJ_FRST_DT = s.PROFIT_COMM_ADJ_FRST_DT
                        ,MGMT_EXP_AFTR = s.MGMT_EXP_AFTR
                        ,UNDERWRITING_YEAR = s.UNDERWRITING_YEAR
                        ,TIRS_UW_VER_NBR = s.TIRS_UW_VER_NBR
                        ,RENEW_SUBMSS = s.RENEW_SUBMSS
                        ,CRTD = s.CRTD
                        ,AUTHRZD_LN_PCT = s.AUTHRZD_LN_PCT
                        ,EST_SGND_LN_PCT = s.EST_SGND_LN_PCT
                        ,ACTL_SGND_LN = s.ACTL_SGND_LN
                        ,ASSTD_TRTY_NBR = s.ASSTD_TRTY_NBR
                        ,US_COAST = s.US_COAST
                        ,INCL_WORKERS_COMP = s.INCL_WORKERS_COMP
                        ,ACTL_REV = s.ACTL_REV
                        ,AUTO_CALC_UNERND_PREM = s.AUTO_CALC_UNERND_PREM
                        ,SOB_RETRO_PCT = s.SOB_RETRO_PCT
                        ,SOB_TRTY_PCT = s.SOB_TRTY_PCT
                        ,SOB_DIRECT_PRM_PCT = s.SOB_DIRECT_PRM_PCT
                        ,SOB_TOTAL_PCT = s.SOB_TOTAL_PCT
                        ,LIRMA_BUS = s.LIRMA_BUS
                        ,DWNGRD_CLSE = s.DWNGRD_CLSE
                        ,RTNG_AGNCY_TRIG = s.RTNG_AGNCY_TRIG
                        ,TWO_WAY_TRIG = s.TWO_WAY_TRIG
                        ,THRSH = s.THRSH
                        ,CDNG_COMPANY_REF = s.CDNG_COMPANY_REF
                        ,CDNG_COMPANY_CONT = s.CDNG_COMPANY_CONT
                        ,BRKR_REF = s.BRKR_REF
                        ,BILL_COMPANY_CONT = s.BILL_COMPANY_CONT
                        ,INCEPT_DT = s.INCEPT_DT
                        ,EXP_DT = s.EXP_DT
                        ,XPL_DESC = s.XPL_DESC
                        ,XPL_PCT = s.XPL_PCT
                        ,ECO_DESC = s.ECO_DESC
                        ,ECO_PCT = s.ECO_PCT
                        ,ECO_ANN_AGG = s.ECO_ANN_AGG
                        ,INDXN_CLSE_INDX = s.INDXN_CLSE_INDX
                        ,INDXN_CLSE_DT = s.INDXN_CLSE_DT
                        ,MULTI_YR_TO = s.MULTI_YR_TO
                        ,STOP_PYMNT_TXT = s.STOP_PYMNT_TXT
                        ,PNOC_BY = s.PNOC_BY
                        ,AGG_LMT_DESC = s.AGG_LMT_DESC
                        ,LMT_CURR_CD = s.LMT_CURR_CD
                        ,LMT_CURR_NAME = s.LMT_CURR_NAME
                        ,LAST_UW_AUDIT_DT = s.LAST_UW_AUDIT_DT
                        ,ACTIVE_DT = s.ACTIVE_DT
            WHEN NOT MATCHED THEN
                INSERT ( BE_ID ,
                         START_DATE ,
                         END_DATE ,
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
                        ,ACTIVE_DT
                       )
                VALUES ( s.be_id ,
                         s.START_DATE ,
                         s.END_DATE ,
                         s.BE_NAME
                        , s.CONTRACT_NBR
                        , s.PLCY_SRC
                        , s.FINANCIAL_LOB
                        , s.LMT_EXCHANGE_RATE
                        , s.AGG_LMT_AMT
                        , s.AGG_LMT_PCT_PREM
                        , s.AGG_LMT_AMT_CENT_PCT
                        , s.AGG_LMT_AWAC_AMT
                        , s.OCC_LMT_PCT_PREM
                        , s.OCC_LMT_AMT_CENT_PCT
                        , s.ANN_AGG_DED_LMT_PCT
                        , s.CUR_LR_CAP_LMT_DESC
                        , s.CUR_LR_CAP_LMT_PCT
                        , s.CUR_LR_CAP_LMT_PCT_PREM
                        , s.CUR_LR_AMT_CENT_PCT
                        , s.CUR_LR_AWAC_AMT
                        , s.WRRNT_RSK_PRG
                        , s.LC_LOSS_RATIO_BGN_PCT
                        , s.LC_EXCSS_RT_END_PCT
                        , s.LC_CDNG_CMP_TKBK_BEG
                        , s.LP_LOSS_RATIO_BEG_PCT
                        , s.LP_LOSS_RATIO_END
                        , s.INDXN_CLSE_INDX_NM
                        , s.INDXN_CLSE_CURR
                        , s.PROFIT_COMM_TYP
                        , s.COMM_PCT
                        , s.PROFIT_COMM_ADJ_FNL_DT
                        , s.PROFIT_COMM_ADJ_FREQ
                        , s.MGMT_BASE
                        , s.LAST_UPDT
                        , s.CLMS_PROCSS_CLM_DEPT
                        , s.INRNG_RI
                        , s.ASSM_LIAB_CUT
                        , s.REV_QUAL_CNTRL
                        , s.ACCMD_BUS
                        , s.UNUSL_LOSS_LMTNS
                        , s.AWAC_LEAD
                        , s.SOB_RETRO_FAC_PCT
                        , s.AWAC_LND_REFR
                        , s.PSAC_NBR
                        , s.LLOYDS_BOX
                        , s.SGND_LN_SLIP_ORD_PCT
                        , s.SLIP_ORDR_PCT
                        , s.TIME_PRD
                        , s.BRKR_CONT
                        , s.BILL_COMPANY_REF
                        , s.EFF_DT
                        , s.LP_CDNG_CMP_TKBK_BEG_PCT
                        , s.XPL_OCC_LMT
                        , s.XPL_ANN_AGG
                        , s.ECO_OCC_LMT
                        , s.TERMS_TRD_DT
                        , s.MULTI_YR_FROM
                        , s.STOP_PYMNT_FLG
                        , s.STOP_PYMNT_DT
                        , s.CANCELED_DT
                        , s.CANCELED_BY
                        , s.CANCELED_RSN
                        , s.REACTIVE_DT
                        , s.TERM_CONTNS
                        , s.CANCELBLE_DAYS
                        , s.CANCELBLE_FREQ
                        , s.CONTRACT_REFERENCE
                        , s.GRP_NAME
                        , s.AGG_LMT_PCT
                        , s.OCC_LMT_DESC
                        , s.OCC_LMT_AMT
                        , s.OCC_LMT_PCT
                        , s.OCC_LMT_AWAC_AMT
                        , s.ANN_AGG_DED_LMT_DESC
                        , s.ANN_AGG_DED_LMT_AMT
                        , s.ANN_AGG_DED_LMT_PCT_PREM
                        , s.ANN_AGG_DED_AMT_CENT_PCT
                        , s.ANN_AGG_DED_AWAC_AMT
                        , s.CUR_LR_CAP_LMT_AMT
                        , s.FRNCHS_MIN_AMT
                        , s.FRNCHS_MAX_AMT
                        , s.FRNCHS_EST_AMT
                        , s.WRRNT_INDSTR_LOSS
                        , s.LC_LOSS_RATIO_END_PCT
                        , s.LC_EXCSS_RT_BGN_PCT
                        , s.INDXN_CLSE_MRGN
                        , s.INDXN_CLSE_TYPE
                        , s.PROFIT_COMM_ADJ_FRST_DT
                        , s.MGMT_EXP_AFTR
                        , s.UNDERWRITING_YEAR
                        , s.TIRS_UW_VER_NBR
                        , s.RENEW_SUBMSS
                        , s.CRTD
                        , s.AUTHRZD_LN_PCT
                        , s.EST_SGND_LN_PCT
                        , s.ACTL_SGND_LN
                        , s.ASSTD_TRTY_NBR
                        , s.US_COAST
                        , s.INCL_WORKERS_COMP
                        , s.ACTL_REV
                        , s.AUTO_CALC_UNERND_PREM
                        , s.SOB_RETRO_PCT
                        , s.SOB_TRTY_PCT
                        , s.SOB_DIRECT_PRM_PCT
                        , s.SOB_TOTAL_PCT
                        , s.LIRMA_BUS
                        , s.DWNGRD_CLSE
                        , s.RTNG_AGNCY_TRIG
                        , s.TWO_WAY_TRIG
                        , s.THRSH
                        , s.CDNG_COMPANY_REF
                        , s.CDNG_COMPANY_CONT
                        , s.BRKR_REF
                        , s.BILL_COMPANY_CONT
                        , s.INCEPT_DT
                        , s.EXP_DT
                        , s.XPL_DESC
                        , s.XPL_PCT
                        , s.ECO_DESC
                        , s.ECO_PCT
                        , s.ECO_ANN_AGG
                        , s.INDXN_CLSE_INDX
                        , s.INDXN_CLSE_DT
                        , s.MULTI_YR_TO
                        , s.STOP_PYMNT_TXT
                        , s.PNOC_BY
                        , s.AGG_LMT_DESC
                        , s.LMT_CURR_CD
                        , s.LMT_CURR_NAME
                        , s.LAST_UW_AUDIT_DT
                        , s.ACTIVE_DT
                       );

        -- COMMIT TRANSACTION  -- being the last insert statement , it has been added after etl proc execution

/******************************************************************************************************************************************************************/
        
		/*Gather info for etl_controller*/
            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id);                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;	
							
            COMMIT TRANSACTION;
  
        END TRY


        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message = 'Error: Loading dbo.att_contract failed';
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team';
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );

        END CATCH;

    END;
	
