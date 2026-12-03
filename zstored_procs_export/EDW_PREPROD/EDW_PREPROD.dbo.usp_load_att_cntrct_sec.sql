-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_att_cntrct_sec


 
CREATE  PROCEDURE dbo.usp_load_att_cntrct_sec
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
	
	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='ri_att_date' AND  is_active = 1
    
	BEGIN

        BEGIN TRY 
 

/******************************************************************************************************************************************************************/
            BEGIN TRANSACTION; 

            MERGE dbo.att_cntrct_sec t
            USING
                ( SELECT    old_be_id AS be_id ,
                            [start_date] ,
                            [end_date] ,
                            [be_name]
                           ,[CNTRCT_SEC_NBR]
                           ,[SECTION_STATUS]
                           ,[SECTION_REFERENCE]
                           ,[PLCY_RETRO_DT_AVG]
                           ,[CMN_PLCY_EXPR_MAX]
                           ,[PREM_CLMS_PCT]
                           ,[PREM_OCC_PCT]
                           ,[MAX_PLCY_LMT_CLM]
                           ,[MAX_PLCY_LMT_OCC]
                           ,[APP_LMT]
                           ,[ACTL_SGN_LN_PCT]
                           ,[EST_LOSS]
                           ,[STD_DEV]
                           ,[SEC_NAME]
                           ,[RELCT_FCT]
                           ,[SEC_INDXN_CLSE_TYP]
                           ,[REINSTMT_NBR_ALLWD]
                           ,[REINSTMT_FREE]
                           ,[REINSTMT_PRO_RATA_TIME]
                           ,[REINSTMT_TIME_SUB_MIN_PCT]
                           ,[REINSTMT_PRO_RATA_AMT]
                           ,[REINSTMT_PREM_PCT]
                           ,[REINSTMT_BRKR_PCT]
                           ,[REINSTMT_ADDN_PREM_ID]
                           ,[RPRT_FREQ_CD]
                           ,[RPRT_FREQ_TXT]
                           ,[ANN_RPTD_LOSS_RES]
                           ,[PREM_ADJ_DT]
                           ,[RPRT_DAYS]
                           ,[PREM_CURR]
                           ,[SEC_PC_ADJ_FRST_DT]
                           ,[SEC_PC_ADJ_FNL_DT]
                           ,[SEC_PC_ADJ_FREQ]
                           ,[NBR_SLIDES]
                           ,[MIN_COMM]
                           ,[REINSTMT_PYBL_AS]
                           ,[REINSTMT_PYBL_AMT]
                           ,[REINSTMT_PYBL_PCT]
                           ,[REINSTMT_EXTRA_COND]
                           ,[SEC_PROFIT_COMM_TYPE]
                           ,[SEC_LC_LOSS_RATIO_BGN_PCT]
                           ,[SEC_LC_LOSS_RATIO_END_PCT]
                           ,[SEC_COMM_PCT]
                           ,[SEC_LC_EXCSS_RT_BGN_PCT]
                           ,[SEC_LC_EXCSS_RT_END_PCT]
                           ,[SEC_LC_CC_TKBK_BEG_PCT]
                           ,[SEC_LP_LOSS_RATIO_BGN_PCT]
                           ,[SEC_LP_LOSS_RATIO_END]
                           ,[SEC_LP_CC_TKBK_BGN_PCT]
                           ,[SEC_XPL_DESC]
                           ,[SEC_XPL_OCC_LMT]
                           ,[SEC_MGMT_EXPNS_AFTR]
                           ,[SEC_MGMT_BASE]
                           ,[REM_DAYS]
                           ,[DEPOSIT_PREMIUM]
                           ,[NBR_INSTL]
                           ,[MIN_PREM]
                           ,[CNFRM_DAYS]
                           ,[PREM_WRRNT_DAYS]
                           ,[SUB_PREM_TYPE]
                           ,[GRSS_UP_PREM_PCT]
                           ,[SEC_AGG_LMT_DESC]
                           ,[SEC_AGG_LMT_AMT]
                           ,[MIN_COMM_AT]
                           ,[PREM_BASIS_SLDNG_COMM]
                           ,[PREM_BASIS_SLDNG_EVERY]
                           ,[PROVISIONAL_COMM_]
                           ,[EXT_RPT_PRD_MONTH_MAX]
                           ,[EXT_RPT_PRD_MONTH_AVG]
                           ,[CMN_PLCY_INCEPT_MAX]
                           ,[PREM_BASIS]
                           ,[SLDG_SCLE_MAX_COMM]
                           ,[DEFCT_ATTACH_PT]
                           ,[CRDT_ATTACH_PT]
                           ,[PAYBACK]
                           ,[RT_LN]
                           ,[CEDNG_COMM_FLAT_PCT]
                           ,[CEDNG_COMM_OVRRD_ORIG_PLS]
                           ,[SEC_OCC_LMT_PCT_PREM]
                           ,[SEC_OCC_LMT_AMT_CENT_PCT]
                           ,[FXD_RT_EXCH]
                           ,[ACCM_LMT]
                           ,[TRTY_LMT_AMT]
                           ,[RTN_AMT]
                           ,[AWAC_LMT_AMT]
                           ,[CO_INSR_FCT]
                           ,[APPLY_LMT]
                           ,[ADJ_DT_FROM]
                           ,[ADJ_DT_TO]
                           ,[RT]
                           ,[EXPCT_LOSS_RATIO]
                           ,[EXPCT_MRGN]
                           ,[CAT_MOD_TYPE]
                           ,[CAT_MOD_VER]
                           ,[INIT_BASE_CURR]
                           ,[SEC_OCC_LMT_AWAC_AMT]
                           ,[CEDNG_COMM_OVRRD_OF]
                           ,[CEDNG_COMM_OVRRD_NOT_EXCD]
                           ,[CEDNG_COMM_OVRRD_PCT_OF]
                           ,[CEDNG_COMM_PREM_TAX]
                           ,[CEDNG_COMM_SURVEY_FEE_PCT]
                           ,[BRKRG_PCT]
                           ,[BRKRG_OF]
                           ,[BRKRG_CURR]
                           ,[NO_CLM_BONUS_PCT]
                           ,[NO_CLAIM_BONUS_DATE]
                           ,[SEC_AGG_LMT_PCT]
                           ,[SEC_AGG_LMT_PCT_PREM]
                           ,[SEC_AGG_LMT_AMT_CENT_PCT]
                           ,[SEC_AGG_LMT_AWAC_AMT]
                           ,[SEC_OCC_LMT_DESC]
                           ,[SEC_OCC_LMT_AMT]
                           ,[SEC_OCC_LMT_PCT]
                           ,[SEC_ANN_AGG_LMT_AMT]
                           ,[SEC_ANN_AGG_LMT_PCT]
                           ,[SEC_ANN_AGG_LMT_PCT_PREM]
                           ,[SEC_ANN_AGG_AMT_CENT_PCT]
                           ,[SEC_ANN_AGG_AWAC_AMT]
                           ,[SEC_CUR_LOSS_CAP_LMT_DESC]
                           ,[SEC_CUR_LOSS_CAP_LMT_AMT]
                           ,[SEC_CUR_LOSS_CAP_LMT_PCT]
                           ,[SEC_CUR_LOSS_CAP_LMT_PCTP]
                           ,[SEC_CUR_LOSS_AMT_CENT_PCT]
                           ,[SEC_CUR_LOSS_AWAC_AMT]
                           ,[SEC_FRNCHS_MIN_AMT]
                           ,[SEC_FRNCHS_MAX_AMT]
                           ,[SEC_FRNCHS_EST_AMT]
                           ,[SEC_WRRNT_RSK_PRG]
                           ,[SEC_WRRNT_INDSTR_LOSS]
                           ,[SEC_ANN_AGG_LMT_DESC]
                           ,[SEC_XPL_PCT]
                           ,[SEC_XPL_ANN_AGG]
                           ,[SEC_ECO_DESC]
                           ,[SEC_ECO_OCC_LMT]
                           ,[SEC_ECO_PCT]
                           ,[SEC_ECO_ANN_AGG]
                           ,[SEC_INDXN_CLSE_INDX]
                           ,[SEC_INDXN_CLSE_DT]
                           ,[SEC_INDXN_CLSE_MRGN]
                           ,[SEC_INDXN_CLSE_INDX_NM]
                           ,[SEC_INDXN_CLSE_CURR]
                           ,[CNTRCT_SEC_TYPE]
                           ,[TRTY_TYP]
                           ,[SUNST]
                           ,[SUNST_MO]
                           ,[SUBJECT_PREMIUM__]
                           ,[MAX_PLCY_LMT_AMT]
                           ,[PLCY_LEN_MAX]
                           ,[PLCY_LEN_AVG]
                           ,[PLCY_RETRO_DT_MAX]
                           ,[LIMIT_CURR_CD]
                           ,[LIMIT_CURR_NM]
                           ,old_be_id
                  FROM      cognos.att_cntrct_sec
                  WHERE     end_date = '12-31-9999'-- AND source_key > 1
				  AND       START_DATE >= @v_last_good_build_date-2
                ) AS s
            ON t.BE_ID COLLATE DATABASE_DEFAULT = s.old_be_id 
            WHEN MATCHED AND s.START_DATE >= @v_last_good_build_date 
			AND t.end_date = '12-31-9999'
                --AND (t.BE_ID LIKE 'D%' or t.BE_ID LIKE 'P%') 
				THEN
                UPDATE SET
                         START_DATE = s.START_DATE ,
                         END_DATE = s.END_DATE ,
                         BE_NAME = s.BE_NAME ,
						             CNTRCT_SEC_NBR = s.CNTRCT_SEC_NBR
                        ,SECTION_STATUS = s.SECTION_STATUS
                        ,SECTION_REFERENCE = s.SECTION_REFERENCE
                        ,PLCY_RETRO_DT_AVG = s.PLCY_RETRO_DT_AVG
                        ,CMN_PLCY_EXPR_MAX = s.CMN_PLCY_EXPR_MAX
                        ,PREM_CLMS_PCT = s.PREM_CLMS_PCT
                        ,PREM_OCC_PCT = s.PREM_OCC_PCT
                        ,MAX_PLCY_LMT_CLM = s.MAX_PLCY_LMT_CLM
                        ,MAX_PLCY_LMT_OCC = s.MAX_PLCY_LMT_OCC
                        ,APP_LMT = s.APP_LMT
                        ,ACTL_SGN_LN_PCT = s.ACTL_SGN_LN_PCT
                        ,EST_LOSS = s.EST_LOSS
                        ,STD_DEV = s.STD_DEV
                        ,SEC_NAME = s.SEC_NAME
                        ,RELCT_FCT = s.RELCT_FCT
                        ,SEC_INDXN_CLSE_TYP = s.SEC_INDXN_CLSE_TYP
                        ,REINSTMT_NBR_ALLWD = s.REINSTMT_NBR_ALLWD
                        ,REINSTMT_FREE = s.REINSTMT_FREE
                        ,REINSTMT_PRO_RATA_TIME = s.REINSTMT_PRO_RATA_TIME
                        ,REINSTMT_TIME_SUB_MIN_PCT = s.REINSTMT_TIME_SUB_MIN_PCT
                        ,REINSTMT_PRO_RATA_AMT = s.REINSTMT_PRO_RATA_AMT
                        ,REINSTMT_PREM_PCT = s.REINSTMT_PREM_PCT
                        ,REINSTMT_BRKR_PCT = s.REINSTMT_BRKR_PCT
                        ,REINSTMT_ADDN_PREM_ID = s.REINSTMT_ADDN_PREM_ID
                        ,RPRT_FREQ_CD = s.RPRT_FREQ_CD
                        ,RPRT_FREQ_TXT = s.RPRT_FREQ_TXT
                        ,ANN_RPTD_LOSS_RES = s.ANN_RPTD_LOSS_RES
                        ,PREM_ADJ_DT = s.PREM_ADJ_DT
                        ,RPRT_DAYS = s.RPRT_DAYS
                        ,PREM_CURR = s.PREM_CURR
                        ,SEC_PC_ADJ_FRST_DT = s.SEC_PC_ADJ_FRST_DT
                        ,SEC_PC_ADJ_FNL_DT = s.SEC_PC_ADJ_FNL_DT
                        ,SEC_PC_ADJ_FREQ = s.SEC_PC_ADJ_FREQ
                        ,NBR_SLIDES = s.NBR_SLIDES
                        ,MIN_COMM = s.MIN_COMM
                        ,REINSTMT_PYBL_AS = s.REINSTMT_PYBL_AS
                        ,REINSTMT_PYBL_AMT = s.REINSTMT_PYBL_AMT
                        ,REINSTMT_PYBL_PCT = s.REINSTMT_PYBL_PCT
                        ,REINSTMT_EXTRA_COND = s.REINSTMT_EXTRA_COND
                        ,SEC_PROFIT_COMM_TYPE = s.SEC_PROFIT_COMM_TYPE
                        ,SEC_LC_LOSS_RATIO_BGN_PCT = s.SEC_LC_LOSS_RATIO_BGN_PCT
                        ,SEC_LC_LOSS_RATIO_END_PCT = s.SEC_LC_LOSS_RATIO_END_PCT
                        ,SEC_COMM_PCT = s.SEC_COMM_PCT
                        ,SEC_LC_EXCSS_RT_BGN_PCT = s.SEC_LC_EXCSS_RT_BGN_PCT
                        ,SEC_LC_EXCSS_RT_END_PCT = s.SEC_LC_EXCSS_RT_END_PCT
                        ,SEC_LC_CC_TKBK_BEG_PCT = s.SEC_LC_CC_TKBK_BEG_PCT
                        ,SEC_LP_LOSS_RATIO_BGN_PCT = s.SEC_LP_LOSS_RATIO_BGN_PCT
                        ,SEC_LP_LOSS_RATIO_END = s.SEC_LP_LOSS_RATIO_END
                        ,SEC_LP_CC_TKBK_BGN_PCT = s.SEC_LP_CC_TKBK_BGN_PCT
                        ,SEC_XPL_DESC = s.SEC_XPL_DESC
                        ,SEC_XPL_OCC_LMT = s.SEC_XPL_OCC_LMT
                        ,SEC_MGMT_EXPNS_AFTR = s.SEC_MGMT_EXPNS_AFTR
                        ,SEC_MGMT_BASE = s.SEC_MGMT_BASE
                        ,REM_DAYS = s.REM_DAYS
                        ,DEPOSIT_PREMIUM = s.DEPOSIT_PREMIUM
                        ,NBR_INSTL = s.NBR_INSTL
                        ,MIN_PREM = s.MIN_PREM
                        ,CNFRM_DAYS = s.CNFRM_DAYS
                        ,PREM_WRRNT_DAYS = s.PREM_WRRNT_DAYS
                        ,SUB_PREM_TYPE = s.SUB_PREM_TYPE
                        ,GRSS_UP_PREM_PCT = s.GRSS_UP_PREM_PCT
                        ,SEC_AGG_LMT_DESC = s.SEC_AGG_LMT_DESC
                        ,SEC_AGG_LMT_AMT = s.SEC_AGG_LMT_AMT
                        ,MIN_COMM_AT = s.MIN_COMM_AT
                        ,PREM_BASIS_SLDNG_COMM = s.PREM_BASIS_SLDNG_COMM
                        ,PREM_BASIS_SLDNG_EVERY = s.PREM_BASIS_SLDNG_EVERY
                        ,PROVISIONAL_COMM_ = s.PROVISIONAL_COMM_
                        ,EXT_RPT_PRD_MONTH_MAX = s.EXT_RPT_PRD_MONTH_MAX
                        ,EXT_RPT_PRD_MONTH_AVG = s.EXT_RPT_PRD_MONTH_AVG
                        ,CMN_PLCY_INCEPT_MAX = s.CMN_PLCY_INCEPT_MAX
                        ,PREM_BASIS = s.PREM_BASIS
                        ,SLDG_SCLE_MAX_COMM = s.SLDG_SCLE_MAX_COMM
                        ,DEFCT_ATTACH_PT = s.DEFCT_ATTACH_PT
                        ,CRDT_ATTACH_PT = s.CRDT_ATTACH_PT
                        ,PAYBACK = s.PAYBACK
                        ,RT_LN = s.RT_LN
                        ,CEDNG_COMM_FLAT_PCT = s.CEDNG_COMM_FLAT_PCT
                        ,CEDNG_COMM_OVRRD_ORIG_PLS = s.CEDNG_COMM_OVRRD_ORIG_PLS
                        ,SEC_OCC_LMT_PCT_PREM = s.SEC_OCC_LMT_PCT_PREM
                        ,SEC_OCC_LMT_AMT_CENT_PCT = s.SEC_OCC_LMT_AMT_CENT_PCT
                        ,FXD_RT_EXCH = s.FXD_RT_EXCH
                        ,ACCM_LMT = s.ACCM_LMT
                        ,TRTY_LMT_AMT = s.TRTY_LMT_AMT
                        ,RTN_AMT = s.RTN_AMT
                        ,AWAC_LMT_AMT = s.AWAC_LMT_AMT
                        ,CO_INSR_FCT = s.CO_INSR_FCT
                        ,APPLY_LMT = s.APPLY_LMT
                        ,ADJ_DT_FROM = s.ADJ_DT_FROM
                        ,ADJ_DT_TO = s.ADJ_DT_TO
                        ,RT = s.RT
                        ,EXPCT_LOSS_RATIO = s.EXPCT_LOSS_RATIO
                        ,EXPCT_MRGN = s.EXPCT_MRGN
                        ,CAT_MOD_TYPE = s.CAT_MOD_TYPE
                        ,CAT_MOD_VER = s.CAT_MOD_VER
                        ,INIT_BASE_CURR = s.INIT_BASE_CURR
                        ,SEC_OCC_LMT_AWAC_AMT = s.SEC_OCC_LMT_AWAC_AMT
                        ,CEDNG_COMM_OVRRD_OF = s.CEDNG_COMM_OVRRD_OF
                        ,CEDNG_COMM_OVRRD_NOT_EXCD = s.CEDNG_COMM_OVRRD_NOT_EXCD
                        ,CEDNG_COMM_OVRRD_PCT_OF = s.CEDNG_COMM_OVRRD_PCT_OF
                        ,CEDNG_COMM_PREM_TAX = s.CEDNG_COMM_PREM_TAX
                        ,CEDNG_COMM_SURVEY_FEE_PCT = s.CEDNG_COMM_SURVEY_FEE_PCT
                        ,BRKRG_PCT = s.BRKRG_PCT
                        ,BRKRG_OF = s.BRKRG_OF
                        ,BRKRG_CURR = s.BRKRG_CURR
                        ,NO_CLM_BONUS_PCT = s.NO_CLM_BONUS_PCT
                        ,NO_CLAIM_BONUS_DATE = s.NO_CLAIM_BONUS_DATE
                        ,SEC_AGG_LMT_PCT = s.SEC_AGG_LMT_PCT
                        ,SEC_AGG_LMT_PCT_PREM = s.SEC_AGG_LMT_PCT_PREM
                        ,SEC_AGG_LMT_AMT_CENT_PCT = s.SEC_AGG_LMT_AMT_CENT_PCT
                        ,SEC_AGG_LMT_AWAC_AMT = s.SEC_AGG_LMT_AWAC_AMT
                        ,SEC_OCC_LMT_DESC = s.SEC_OCC_LMT_DESC
                        ,SEC_OCC_LMT_AMT = s.SEC_OCC_LMT_AMT
                        ,SEC_OCC_LMT_PCT = s.SEC_OCC_LMT_PCT
                        ,SEC_ANN_AGG_LMT_AMT = s.SEC_ANN_AGG_LMT_AMT
                        ,SEC_ANN_AGG_LMT_PCT = s.SEC_ANN_AGG_LMT_PCT
                        ,SEC_ANN_AGG_LMT_PCT_PREM = s.SEC_ANN_AGG_LMT_PCT_PREM
                        ,SEC_ANN_AGG_AMT_CENT_PCT = s.SEC_ANN_AGG_AMT_CENT_PCT
                        ,SEC_ANN_AGG_AWAC_AMT = s.SEC_ANN_AGG_AWAC_AMT
                        ,SEC_CUR_LOSS_CAP_LMT_DESC = s.SEC_CUR_LOSS_CAP_LMT_DESC
                        ,SEC_CUR_LOSS_CAP_LMT_AMT = s.SEC_CUR_LOSS_CAP_LMT_AMT
                        ,SEC_CUR_LOSS_CAP_LMT_PCT = s.SEC_CUR_LOSS_CAP_LMT_PCT
                        ,SEC_CUR_LOSS_CAP_LMT_PCTP = s.SEC_CUR_LOSS_CAP_LMT_PCTP
                        ,SEC_CUR_LOSS_AMT_CENT_PCT = s.SEC_CUR_LOSS_AMT_CENT_PCT
                        ,SEC_CUR_LOSS_AWAC_AMT = s.SEC_CUR_LOSS_AWAC_AMT
                        ,SEC_FRNCHS_MIN_AMT = s.SEC_FRNCHS_MIN_AMT
                        ,SEC_FRNCHS_MAX_AMT = s.SEC_FRNCHS_MAX_AMT
                        ,SEC_FRNCHS_EST_AMT = s.SEC_FRNCHS_EST_AMT
                        ,SEC_WRRNT_RSK_PRG = s.SEC_WRRNT_RSK_PRG
                        ,SEC_WRRNT_INDSTR_LOSS = s.SEC_WRRNT_INDSTR_LOSS
                        ,SEC_ANN_AGG_LMT_DESC = s.SEC_ANN_AGG_LMT_DESC
                        ,SEC_XPL_PCT = s.SEC_XPL_PCT
                        ,SEC_XPL_ANN_AGG = s.SEC_XPL_ANN_AGG
                        ,SEC_ECO_DESC = s.SEC_ECO_DESC
                        ,SEC_ECO_OCC_LMT = s.SEC_ECO_OCC_LMT
                        ,SEC_ECO_PCT = s.SEC_ECO_PCT
                        ,SEC_ECO_ANN_AGG = s.SEC_ECO_ANN_AGG
                        ,SEC_INDXN_CLSE_INDX = s.SEC_INDXN_CLSE_INDX
                        ,SEC_INDXN_CLSE_DT = s.SEC_INDXN_CLSE_DT
                        ,SEC_INDXN_CLSE_MRGN = s.SEC_INDXN_CLSE_MRGN
                        ,SEC_INDXN_CLSE_INDX_NM = s.SEC_INDXN_CLSE_INDX_NM
                        ,SEC_INDXN_CLSE_CURR = s.SEC_INDXN_CLSE_CURR
                        ,CNTRCT_SEC_TYPE = s.CNTRCT_SEC_TYPE
                        ,TRTY_TYP = s.TRTY_TYP
                        ,SUNST = s.SUNST
                        ,SUNST_MO = s.SUNST_MO
                        ,SUBJECT_PREMIUM__ = s.SUBJECT_PREMIUM__
                        ,MAX_PLCY_LMT_AMT = s.MAX_PLCY_LMT_AMT
                        ,PLCY_LEN_MAX = s.PLCY_LEN_MAX
                        ,PLCY_LEN_AVG = s.PLCY_LEN_AVG
                        ,PLCY_RETRO_DT_MAX = s.PLCY_RETRO_DT_MAX
                        ,LIMIT_CURR_CD = s.LIMIT_CURR_CD
                        ,LIMIT_CURR_NM = s.LIMIT_CURR_NM
            WHEN NOT MATCHED THEN
                INSERT ( BE_ID ,
                         START_DATE ,
                         END_DATE ,
                         BE_NAME ,
                         [CNTRCT_SEC_NBR]
                        ,[SECTION_STATUS]
                        ,[SECTION_REFERENCE]
                        ,[PLCY_RETRO_DT_AVG]
                        ,[CMN_PLCY_EXPR_MAX]
                        ,[PREM_CLMS_PCT]
                        ,[PREM_OCC_PCT]
                        ,[MAX_PLCY_LMT_CLM]
                        ,[MAX_PLCY_LMT_OCC]
                        ,[APP_LMT]
                        ,[ACTL_SGN_LN_PCT]
                        ,[EST_LOSS]
                        ,[STD_DEV]
                        ,[SEC_NAME]
                        ,[RELCT_FCT]
                        ,[SEC_INDXN_CLSE_TYP]
                        ,[REINSTMT_NBR_ALLWD]
                        ,[REINSTMT_FREE]
                        ,[REINSTMT_PRO_RATA_TIME]
                        ,[REINSTMT_TIME_SUB_MIN_PCT]
                        ,[REINSTMT_PRO_RATA_AMT]
                        ,[REINSTMT_PREM_PCT]
                        ,[REINSTMT_BRKR_PCT]
                        ,[REINSTMT_ADDN_PREM_ID]
                        ,[RPRT_FREQ_CD]
                        ,[RPRT_FREQ_TXT]
                        ,[ANN_RPTD_LOSS_RES]
                        ,[PREM_ADJ_DT]
                        ,[RPRT_DAYS]
                        ,[PREM_CURR]
                        ,[SEC_PC_ADJ_FRST_DT]
                        ,[SEC_PC_ADJ_FNL_DT]
                        ,[SEC_PC_ADJ_FREQ]
                        ,[NBR_SLIDES]
                        ,[MIN_COMM]
                        ,[REINSTMT_PYBL_AS]
                        ,[REINSTMT_PYBL_AMT]
                        ,[REINSTMT_PYBL_PCT]
                        ,[REINSTMT_EXTRA_COND]
                        ,[SEC_PROFIT_COMM_TYPE]
                        ,[SEC_LC_LOSS_RATIO_BGN_PCT]
                        ,[SEC_LC_LOSS_RATIO_END_PCT]
                        ,[SEC_COMM_PCT]
                        ,[SEC_LC_EXCSS_RT_BGN_PCT]
                        ,[SEC_LC_EXCSS_RT_END_PCT]
                        ,[SEC_LC_CC_TKBK_BEG_PCT]
                        ,[SEC_LP_LOSS_RATIO_BGN_PCT]
                        ,[SEC_LP_LOSS_RATIO_END]
                        ,[SEC_LP_CC_TKBK_BGN_PCT]
                        ,[SEC_XPL_DESC]
                        ,[SEC_XPL_OCC_LMT]
                        ,[SEC_MGMT_EXPNS_AFTR]
                        ,[SEC_MGMT_BASE]
                        ,[REM_DAYS]
                        ,[DEPOSIT_PREMIUM]
                        ,[NBR_INSTL]
                        ,[MIN_PREM]
                        ,[CNFRM_DAYS]
                        ,[PREM_WRRNT_DAYS]
                        ,[SUB_PREM_TYPE]
                        ,[GRSS_UP_PREM_PCT]
                        ,[SEC_AGG_LMT_DESC]
                        ,[SEC_AGG_LMT_AMT]
                        ,[MIN_COMM_AT]
                        ,[PREM_BASIS_SLDNG_COMM]
                        ,[PREM_BASIS_SLDNG_EVERY]
                        ,[PROVISIONAL_COMM_]
                        ,[EXT_RPT_PRD_MONTH_MAX]
                        ,[EXT_RPT_PRD_MONTH_AVG]
                        ,[CMN_PLCY_INCEPT_MAX]
                        ,[PREM_BASIS]
                        ,[SLDG_SCLE_MAX_COMM]
                        ,[DEFCT_ATTACH_PT]
                        ,[CRDT_ATTACH_PT]
                        ,[PAYBACK]
                        ,[RT_LN]
                        ,[CEDNG_COMM_FLAT_PCT]
                        ,[CEDNG_COMM_OVRRD_ORIG_PLS]
                        ,[SEC_OCC_LMT_PCT_PREM]
                        ,[SEC_OCC_LMT_AMT_CENT_PCT]
                        ,[FXD_RT_EXCH]
                        ,[ACCM_LMT]
                        ,[TRTY_LMT_AMT]
                        ,[RTN_AMT]
                        ,[AWAC_LMT_AMT]
                        ,[CO_INSR_FCT]
                        ,[APPLY_LMT]
                        ,[ADJ_DT_FROM]
                        ,[ADJ_DT_TO]
                        ,[RT]
                        ,[EXPCT_LOSS_RATIO]
                        ,[EXPCT_MRGN]
                        ,[CAT_MOD_TYPE]
                        ,[CAT_MOD_VER]
                        ,[INIT_BASE_CURR]
                        ,[SEC_OCC_LMT_AWAC_AMT]
                        ,[CEDNG_COMM_OVRRD_OF]
                        ,[CEDNG_COMM_OVRRD_NOT_EXCD]
                        ,[CEDNG_COMM_OVRRD_PCT_OF]
                        ,[CEDNG_COMM_PREM_TAX]
                        ,[CEDNG_COMM_SURVEY_FEE_PCT]
                        ,[BRKRG_PCT]
                        ,[BRKRG_OF]
                        ,[BRKRG_CURR]
                        ,[NO_CLM_BONUS_PCT]
                        ,[NO_CLAIM_BONUS_DATE]
                        ,[SEC_AGG_LMT_PCT]
                        ,[SEC_AGG_LMT_PCT_PREM]
                        ,[SEC_AGG_LMT_AMT_CENT_PCT]
                        ,[SEC_AGG_LMT_AWAC_AMT]
                        ,[SEC_OCC_LMT_DESC]
                        ,[SEC_OCC_LMT_AMT]
                        ,[SEC_OCC_LMT_PCT]
                        ,[SEC_ANN_AGG_LMT_AMT]
                        ,[SEC_ANN_AGG_LMT_PCT]
                        ,[SEC_ANN_AGG_LMT_PCT_PREM]
                        ,[SEC_ANN_AGG_AMT_CENT_PCT]
                        ,[SEC_ANN_AGG_AWAC_AMT]
                        ,[SEC_CUR_LOSS_CAP_LMT_DESC]
                        ,[SEC_CUR_LOSS_CAP_LMT_AMT]
                        ,[SEC_CUR_LOSS_CAP_LMT_PCT]
                        ,[SEC_CUR_LOSS_CAP_LMT_PCTP]
                        ,[SEC_CUR_LOSS_AMT_CENT_PCT]
                        ,[SEC_CUR_LOSS_AWAC_AMT]
                        ,[SEC_FRNCHS_MIN_AMT]
                        ,[SEC_FRNCHS_MAX_AMT]
                        ,[SEC_FRNCHS_EST_AMT]
                        ,[SEC_WRRNT_RSK_PRG]
                        ,[SEC_WRRNT_INDSTR_LOSS]
                        ,[SEC_ANN_AGG_LMT_DESC]
                        ,[SEC_XPL_PCT]
                        ,[SEC_XPL_ANN_AGG]
                        ,[SEC_ECO_DESC]
                        ,[SEC_ECO_OCC_LMT]
                        ,[SEC_ECO_PCT]
                        ,[SEC_ECO_ANN_AGG]
                        ,[SEC_INDXN_CLSE_INDX]
                        ,[SEC_INDXN_CLSE_DT]
                        ,[SEC_INDXN_CLSE_MRGN]
                        ,[SEC_INDXN_CLSE_INDX_NM]
                        ,[SEC_INDXN_CLSE_CURR]
                        ,[CNTRCT_SEC_TYPE]
                        ,[TRTY_TYP]
                        ,[SUNST]
                        ,[SUNST_MO]
                        ,[SUBJECT_PREMIUM__]
                        ,[MAX_PLCY_LMT_AMT]
                        ,[PLCY_LEN_MAX]
                        ,[PLCY_LEN_AVG]
                        ,[PLCY_RETRO_DT_MAX]
                        ,[LIMIT_CURR_CD]
                        ,[LIMIT_CURR_NM]
                       )
                VALUES ( s.be_id ,
                         s.START_DATE ,
                         s.END_DATE ,
                         s.BE_NAME ,
                           s.CNTRCT_SEC_NBR
                         , s.SECTION_STATUS
                         , s.SECTION_REFERENCE
                         , s.PLCY_RETRO_DT_AVG
                         , s.CMN_PLCY_EXPR_MAX
                         , s.PREM_CLMS_PCT
                         , s.PREM_OCC_PCT
                         , s.MAX_PLCY_LMT_CLM
                         , s.MAX_PLCY_LMT_OCC
                         , s.APP_LMT
                         , s.ACTL_SGN_LN_PCT
                         , s.EST_LOSS
                         , s.STD_DEV
                         , s.SEC_NAME
                         , s.RELCT_FCT
                         , s.SEC_INDXN_CLSE_TYP
                         , s.REINSTMT_NBR_ALLWD
                         , s.REINSTMT_FREE
                         , s.REINSTMT_PRO_RATA_TIME
                         , s.REINSTMT_TIME_SUB_MIN_PCT
                         , s.REINSTMT_PRO_RATA_AMT
                         , s.REINSTMT_PREM_PCT
                         , s.REINSTMT_BRKR_PCT
                         , s.REINSTMT_ADDN_PREM_ID
                         , s.RPRT_FREQ_CD
                         , s.RPRT_FREQ_TXT
                         , s.ANN_RPTD_LOSS_RES
                         , s.PREM_ADJ_DT
                         , s.RPRT_DAYS
                         , s.PREM_CURR
                         , s.SEC_PC_ADJ_FRST_DT
                         , s.SEC_PC_ADJ_FNL_DT
                         , s.SEC_PC_ADJ_FREQ
                         , s.NBR_SLIDES
                         , s.MIN_COMM
                         , s.REINSTMT_PYBL_AS
                         , s.REINSTMT_PYBL_AMT
                         , s.REINSTMT_PYBL_PCT
                         , s.REINSTMT_EXTRA_COND
                         , s.SEC_PROFIT_COMM_TYPE
                         , s.SEC_LC_LOSS_RATIO_BGN_PCT
                         , s.SEC_LC_LOSS_RATIO_END_PCT
                         , s.SEC_COMM_PCT
                         , s.SEC_LC_EXCSS_RT_BGN_PCT
                         , s.SEC_LC_EXCSS_RT_END_PCT
                         , s.SEC_LC_CC_TKBK_BEG_PCT
                         , s.SEC_LP_LOSS_RATIO_BGN_PCT
                         , s.SEC_LP_LOSS_RATIO_END
                         , s.SEC_LP_CC_TKBK_BGN_PCT
                         , s.SEC_XPL_DESC
                         , s.SEC_XPL_OCC_LMT
                         , s.SEC_MGMT_EXPNS_AFTR
                         , s.SEC_MGMT_BASE
                         , s.REM_DAYS
                         , s.DEPOSIT_PREMIUM
                         , s.NBR_INSTL
                         , s.MIN_PREM
                         , s.CNFRM_DAYS
                         , s.PREM_WRRNT_DAYS
                         , s.SUB_PREM_TYPE
                         , s.GRSS_UP_PREM_PCT
                         , s.SEC_AGG_LMT_DESC
                         , s.SEC_AGG_LMT_AMT
                         , s.MIN_COMM_AT
                         , s.PREM_BASIS_SLDNG_COMM
                         , s.PREM_BASIS_SLDNG_EVERY
                         , s.PROVISIONAL_COMM_
                         , s.EXT_RPT_PRD_MONTH_MAX
                         , s.EXT_RPT_PRD_MONTH_AVG
                         , s.CMN_PLCY_INCEPT_MAX
                         , s.PREM_BASIS
                         , s.SLDG_SCLE_MAX_COMM
                         , s.DEFCT_ATTACH_PT
                         , s.CRDT_ATTACH_PT
                         , s.PAYBACK
                         , s.RT_LN
                         , s.CEDNG_COMM_FLAT_PCT
                         , s.CEDNG_COMM_OVRRD_ORIG_PLS
                         , s.SEC_OCC_LMT_PCT_PREM
                         , s.SEC_OCC_LMT_AMT_CENT_PCT
                         , s.FXD_RT_EXCH
                         , s.ACCM_LMT
                         , s.TRTY_LMT_AMT
                         , s.RTN_AMT
                         , s.AWAC_LMT_AMT
                         , s.CO_INSR_FCT
                         , s.APPLY_LMT
                         , s.ADJ_DT_FROM
                         , s.ADJ_DT_TO
                         , s.RT
                         , s.EXPCT_LOSS_RATIO
                         , s.EXPCT_MRGN
                         , s.CAT_MOD_TYPE
                         , s.CAT_MOD_VER
                         , s.INIT_BASE_CURR
                         , s.SEC_OCC_LMT_AWAC_AMT
                         , s.CEDNG_COMM_OVRRD_OF
                         , s.CEDNG_COMM_OVRRD_NOT_EXCD
                         , s.CEDNG_COMM_OVRRD_PCT_OF
                         , s.CEDNG_COMM_PREM_TAX
                         , s.CEDNG_COMM_SURVEY_FEE_PCT
                         , s.BRKRG_PCT
                         , s.BRKRG_OF
                         , s.BRKRG_CURR
                         , s.NO_CLM_BONUS_PCT
                         , s.NO_CLAIM_BONUS_DATE
                         , s.SEC_AGG_LMT_PCT
                         , s.SEC_AGG_LMT_PCT_PREM
                         , s.SEC_AGG_LMT_AMT_CENT_PCT
                         , s.SEC_AGG_LMT_AWAC_AMT
                         , s.SEC_OCC_LMT_DESC
                         , s.SEC_OCC_LMT_AMT
                         , s.SEC_OCC_LMT_PCT
                         , s.SEC_ANN_AGG_LMT_AMT
                         , s.SEC_ANN_AGG_LMT_PCT
                         , s.SEC_ANN_AGG_LMT_PCT_PREM
                         , s.SEC_ANN_AGG_AMT_CENT_PCT
                         , s.SEC_ANN_AGG_AWAC_AMT
                         , s.SEC_CUR_LOSS_CAP_LMT_DESC
                         , s.SEC_CUR_LOSS_CAP_LMT_AMT
                         , s.SEC_CUR_LOSS_CAP_LMT_PCT
                         , s.SEC_CUR_LOSS_CAP_LMT_PCTP
                         , s.SEC_CUR_LOSS_AMT_CENT_PCT
                         , s.SEC_CUR_LOSS_AWAC_AMT
                         , s.SEC_FRNCHS_MIN_AMT
                         , s.SEC_FRNCHS_MAX_AMT
                         , s.SEC_FRNCHS_EST_AMT
                         , s.SEC_WRRNT_RSK_PRG
                         , s.SEC_WRRNT_INDSTR_LOSS
                         , s.SEC_ANN_AGG_LMT_DESC
                         , s.SEC_XPL_PCT
                         , s.SEC_XPL_ANN_AGG
                         , s.SEC_ECO_DESC
                         , s.SEC_ECO_OCC_LMT
                         , s.SEC_ECO_PCT
                         , s.SEC_ECO_ANN_AGG
                         , s.SEC_INDXN_CLSE_INDX
                         , s.SEC_INDXN_CLSE_DT
                         , s.SEC_INDXN_CLSE_MRGN
                         , s.SEC_INDXN_CLSE_INDX_NM
                         , s.SEC_INDXN_CLSE_CURR
                         , s.CNTRCT_SEC_TYPE
                         , s.TRTY_TYP
                         , s.SUNST
                         , s.SUNST_MO
                         , s.SUBJECT_PREMIUM__
                         , s.MAX_PLCY_LMT_AMT
                         , s.PLCY_LEN_MAX
                         , s.PLCY_LEN_AVG
                         , s.PLCY_RETRO_DT_MAX
                         , s.LIMIT_CURR_CD
                         , s.LIMIT_CURR_NM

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

            SET @v_user_message = 'Error: Loading dbo.att_cntrct_sec failed';
                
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
	
