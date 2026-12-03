
--SELECT * FROM AW_STG.cognos.stage_att_cntrct_sec
--SELECT hash_value, COUNT(*) FROM cognos.stage_att_cntrct_sec GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value


CREATE VIEW cognos.stage_att_cntrct_sec
AS
/*
SELECT TOP 10 * FROM      AW_STG.kalido.att_branch
SELECT TOP 10 * FROM      AW_STG.kalido.att_cov s
SELECT TOP 10 * FROM      AW_STG.kalido.att_cntrct_sec s
SELECT TOP 10 * FROM      edw_preprod.dbo.att_cntrct_sec s
SELECT TOP 10 * FROM      edw_preprod.cognos.att_cov
SELECT COLUMN_NAME + ', ' FROM aw_stg.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'kalido' AND TABLE_NAME = 'att_cntrct_sec' ORDER BY ORDINAL_POSITION

SELECT '+  CAST(ISNULL(' + COLUMN_NAME + ', 0) AS VARCHAR(255))' FROM aw_stg.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'kalido' AND TABLE_NAME = 'att_cntrct_sec' ORDER BY ORDINAL_POSITION
SELECT ', s.' + COLUMN_NAME FROM aw_stg.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'kalido' AND TABLE_NAME = 'att_cntrct_sec' ORDER BY ORDINAL_POSITION
*/

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					BE_CD, 
          BE_NAME, 
          CNTRCT_SEC_NBR, 
          SECTION_STATUS, 
          SECTION_REFERENCE, 
          PLCY_RETRO_DT_AVG, 
          CMN_PLCY_EXPR_MAX, 
          PREM_CLMS_PCT, 
          PREM_OCC_PCT, 
          MAX_PLCY_LMT_CLM, 
          MAX_PLCY_LMT_OCC, 
          APP_LMT, 
          ACTL_SGN_LN_PCT, 
          EST_LOSS, 
          STD_DEV, 
          SEC_NAME, 
          RELCT_FCT, 
          SEC_INDXN_CLSE_TYP, 
          REINSTMT_NBR_ALLWD, 
          REINSTMT_FREE, 
          REINSTMT_PRO_RATA_TIME, 
          REINSTMT_TIME_SUB_MIN_PCT, 
          REINSTMT_PRO_RATA_AMT, 
          REINSTMT_PREM_PCT, 
          REINSTMT_BRKR_PCT, 
          REINSTMT_ADDN_PREM_ID, 
          RPRT_FREQ_CD, 
          RPRT_FREQ_TXT, 
          ANN_RPTD_LOSS_RES, 
          PREM_ADJ_DT, 
          RPRT_DAYS, 
          PREM_CURR, 
          SEC_PC_ADJ_FRST_DT, 
          SEC_PC_ADJ_FNL_DT, 
          SEC_PC_ADJ_FREQ, 
          NBR_SLIDES, 
          MIN_COMM, 
          REINSTMT_PYBL_AS, 
          REINSTMT_PYBL_AMT, 
          REINSTMT_PYBL_PCT, 
          REINSTMT_EXTRA_COND, 
          SEC_PROFIT_COMM_TYPE, 
          SEC_LC_LOSS_RATIO_BGN_PCT, 
          SEC_LC_LOSS_RATIO_END_PCT, 
          SEC_COMM_PCT, 
          SEC_LC_EXCSS_RT_BGN_PCT, 
          SEC_LC_EXCSS_RT_END_PCT, 
          SEC_LC_CC_TKBK_BEG_PCT, 
          SEC_LP_LOSS_RATIO_BGN_PCT, 
          SEC_LP_LOSS_RATIO_END, 
          SEC_LP_CC_TKBK_BGN_PCT, 
          SEC_XPL_DESC, 
          SEC_XPL_OCC_LMT, 
          SEC_MGMT_EXPNS_AFTR, 
          SEC_MGMT_BASE, 
          REM_DAYS, 
          DEPOSIT_PREMIUM, 
          NBR_INSTL, 
          MIN_PREM, 
          CNFRM_DAYS, 
          PREM_WRRNT_DAYS, 
          SUB_PREM_TYPE, 
          GRSS_UP_PREM_PCT, 
          SEC_AGG_LMT_DESC, 
          SEC_AGG_LMT_AMT, 
          MIN_COMM_AT, 
          PREM_BASIS_SLDNG_COMM, 
          PREM_BASIS_SLDNG_EVERY, 
          PROVISIONAL_COMM_, 
          EXT_RPT_PRD_MONTH_MAX, 
          EXT_RPT_PRD_MONTH_AVG, 
          CMN_PLCY_INCEPT_MAX, 
          PREM_BASIS, 
          SLDG_SCLE_MAX_COMM, 
          DEFCT_ATTACH_PT, 
          CRDT_ATTACH_PT, 
          PAYBACK, 
          RT_LN, 
          CEDNG_COMM_FLAT_PCT, 
          CEDNG_COMM_OVRRD_ORIG_PLS, 
          SEC_OCC_LMT_PCT_PREM, 
          SEC_OCC_LMT_AMT_CENT_PCT, 
          FXD_RT_EXCH, 
          ACCM_LMT, 
          TRTY_LMT_AMT, 
          RTN_AMT, 
          AWAC_LMT_AMT, 
          CO_INSR_FCT, 
          APPLY_LMT, 
          ADJ_DT_FROM, 
          ADJ_DT_TO, 
          RT, 
          EXPCT_LOSS_RATIO, 
          EXPCT_MRGN, 
          CAT_MOD_TYPE, 
          CAT_MOD_VER, 
          INIT_BASE_CURR, 
          SEC_OCC_LMT_AWAC_AMT, 
          CEDNG_COMM_OVRRD_OF, 
          CEDNG_COMM_OVRRD_NOT_EXCD, 
          CEDNG_COMM_OVRRD_PCT_OF, 
          CEDNG_COMM_PREM_TAX, 
          CEDNG_COMM_SURVEY_FEE_PCT, 
          BRKRG_PCT, 
          BRKRG_OF, 
          BRKRG_CURR, 
          NO_CLM_BONUS_PCT, 
          NO_CLAIM_BONUS_DATE, 
          SEC_AGG_LMT_PCT, 
          SEC_AGG_LMT_PCT_PREM, 
          SEC_AGG_LMT_AMT_CENT_PCT, 
          SEC_AGG_LMT_AWAC_AMT, 
          SEC_OCC_LMT_DESC, 
          SEC_OCC_LMT_AMT, 
          SEC_OCC_LMT_PCT, 
          SEC_ANN_AGG_LMT_AMT, 
          SEC_ANN_AGG_LMT_PCT, 
          SEC_ANN_AGG_LMT_PCT_PREM, 
          SEC_ANN_AGG_AMT_CENT_PCT, 
          SEC_ANN_AGG_AWAC_AMT, 
          SEC_CUR_LOSS_CAP_LMT_DESC, 
          SEC_CUR_LOSS_CAP_LMT_AMT, 
          SEC_CUR_LOSS_CAP_LMT_PCT, 
          SEC_CUR_LOSS_CAP_LMT_PCTP, 
          SEC_CUR_LOSS_AMT_CENT_PCT, 
          SEC_CUR_LOSS_AWAC_AMT, 
          SEC_FRNCHS_MIN_AMT, 
          SEC_FRNCHS_MAX_AMT, 
          SEC_FRNCHS_EST_AMT, 
          SEC_WRRNT_RSK_PRG, 
          SEC_WRRNT_INDSTR_LOSS, 
          SEC_ANN_AGG_LMT_DESC, 
          SEC_XPL_PCT, 
          SEC_XPL_ANN_AGG, 
          SEC_ECO_DESC, 
          SEC_ECO_OCC_LMT, 
          SEC_ECO_PCT, 
          SEC_ECO_ANN_AGG, 
          SEC_INDXN_CLSE_INDX, 
          SEC_INDXN_CLSE_DT, 
          SEC_INDXN_CLSE_MRGN, 
          SEC_INDXN_CLSE_INDX_NM, 
          SEC_INDXN_CLSE_CURR, 
          CNTRCT_SEC_TYPE, 
          TRTY_TYP, 
          SUNST, 
          SUNST_MO, 
          SUBJECT_PREMIUM__, 
          MAX_PLCY_LMT_AMT, 
          PLCY_LEN_MAX, 
          PLCY_LEN_AVG, 
          PLCY_RETRO_DT_MAX, 
          LIMIT_CURR_CD, 
          LIMIT_CURR_NM,
          lower(convert(varchar(256),hashbytes('sha2_256',CONCAT_WS(char(7)
                                , isnull(be_name, char(2))
																, isnull(CNTRCT_SEC_NBR, char(2))
																, isnull(SECTION_STATUS, char(2))
																, isnull(SECTION_REFERENCE, char(2))
																, isnull(PLCY_RETRO_DT_AVG, char(2))
																, isnull(CMN_PLCY_EXPR_MAX, char(2))
																, isnull(PREM_CLMS_PCT, char(2))
																, isnull(PREM_OCC_PCT, char(2))
																, isnull(MAX_PLCY_LMT_CLM, char(2))
																, isnull(MAX_PLCY_LMT_OCC, char(2))
																, isnull(APP_LMT, char(2))
																, isnull(ACTL_SGN_LN_PCT, char(2))
																, isnull(EST_LOSS, char(2))
																, isnull(STD_DEV, char(2))
																, isnull(SEC_NAME, char(2))
																, isnull(RELCT_FCT, char(2))
																, isnull(SEC_INDXN_CLSE_TYP, char(2))
																, isnull(REINSTMT_NBR_ALLWD, char(2))
																, isnull(REINSTMT_FREE, char(2))
																, isnull(REINSTMT_PRO_RATA_TIME, char(2))
																, isnull(REINSTMT_TIME_SUB_MIN_PCT, char(2))
																, isnull(REINSTMT_PRO_RATA_AMT, char(2))
																, isnull(REINSTMT_PREM_PCT, char(2))
																, isnull(REINSTMT_BRKR_PCT, char(2))
																, isnull(REINSTMT_ADDN_PREM_ID, char(2))
																, isnull(RPRT_FREQ_CD, char(2))
																, isnull(RPRT_FREQ_TXT, char(2))
																, isnull(ANN_RPTD_LOSS_RES, char(2))
																, isnull(PREM_ADJ_DT, char(2))
																, isnull(RPRT_DAYS, char(2))
																, isnull(PREM_CURR, char(2))
																, isnull(SEC_PC_ADJ_FRST_DT, char(2))
																, isnull(SEC_PC_ADJ_FNL_DT, char(2))
																, isnull(SEC_PC_ADJ_FREQ, char(2))
																, isnull(NBR_SLIDES, char(2))
																, isnull(MIN_COMM, char(2))
																, isnull(REINSTMT_PYBL_AS, char(2))
																, isnull(REINSTMT_PYBL_AMT, char(2))
																, isnull(REINSTMT_PYBL_PCT, char(2))
																, isnull(REINSTMT_EXTRA_COND, char(2))
																, isnull(SEC_PROFIT_COMM_TYPE, char(2))
																, isnull(SEC_LC_LOSS_RATIO_BGN_PCT, char(2))
																, isnull(SEC_LC_LOSS_RATIO_END_PCT, char(2))
																, isnull(SEC_COMM_PCT, char(2))
																, isnull(SEC_LC_EXCSS_RT_BGN_PCT, char(2))
																, isnull(SEC_LC_EXCSS_RT_END_PCT, char(2))
																, isnull(SEC_LC_CC_TKBK_BEG_PCT, char(2))
																, isnull(SEC_LP_LOSS_RATIO_BGN_PCT, char(2))
																, isnull(SEC_LP_LOSS_RATIO_END, char(2))
																, isnull(SEC_LP_CC_TKBK_BGN_PCT, char(2))
																, isnull(SEC_XPL_DESC, char(2))
																, isnull(SEC_XPL_OCC_LMT, char(2))
																, isnull(SEC_MGMT_EXPNS_AFTR, char(2))
																, isnull(SEC_MGMT_BASE, char(2))
																, isnull(REM_DAYS, char(2))
																, isnull(DEPOSIT_PREMIUM, char(2))
																, isnull(NBR_INSTL, char(2))
																, isnull(MIN_PREM, char(2))
																, isnull(CNFRM_DAYS, char(2))
																, isnull(PREM_WRRNT_DAYS, char(2))
																, isnull(SUB_PREM_TYPE, char(2))
																, isnull(GRSS_UP_PREM_PCT, char(2))
																, isnull(SEC_AGG_LMT_DESC, char(2))
																, isnull(SEC_AGG_LMT_AMT, char(2))
																, isnull(MIN_COMM_AT, char(2))
																, isnull(PREM_BASIS_SLDNG_COMM, char(2))
																, isnull(PREM_BASIS_SLDNG_EVERY, char(2))
																, isnull(PROVISIONAL_COMM_, char(2))
																, isnull(EXT_RPT_PRD_MONTH_MAX, char(2))
																, isnull(EXT_RPT_PRD_MONTH_AVG, char(2))
																, isnull(CMN_PLCY_INCEPT_MAX, char(2))
																, isnull(PREM_BASIS, char(2))
																, isnull(SLDG_SCLE_MAX_COMM, char(2))
																, isnull(DEFCT_ATTACH_PT, char(2))
																, isnull(CRDT_ATTACH_PT, char(2))
																, isnull(PAYBACK, char(2))
																, isnull(RT_LN, char(2))
																, isnull(CEDNG_COMM_FLAT_PCT, char(2))
																, isnull(CEDNG_COMM_OVRRD_ORIG_PLS, char(2))
																, isnull(SEC_OCC_LMT_PCT_PREM, char(2))
																, isnull(SEC_OCC_LMT_AMT_CENT_PCT, char(2))
																, isnull(FXD_RT_EXCH, char(2))
																, isnull(ACCM_LMT, char(2))
																, isnull(TRTY_LMT_AMT, char(2))
																, isnull(RTN_AMT, char(2))
																, isnull(AWAC_LMT_AMT, char(2))
																, isnull(CO_INSR_FCT, char(2))
																, isnull(APPLY_LMT, char(2))
																, isnull(ADJ_DT_FROM, char(2))
																, isnull(ADJ_DT_TO, char(2))
																, isnull(RT, char(2))
																, isnull(EXPCT_LOSS_RATIO, char(2))
																, isnull(EXPCT_MRGN, char(2))
																, isnull(CAT_MOD_TYPE, char(2))
																, isnull(CAT_MOD_VER, char(2))
																, isnull(INIT_BASE_CURR, char(2))
																, isnull(SEC_OCC_LMT_AWAC_AMT, char(2))
																, isnull(CEDNG_COMM_OVRRD_OF, char(2))
																, isnull(CEDNG_COMM_OVRRD_NOT_EXCD, char(2))
																, isnull(CEDNG_COMM_OVRRD_PCT_OF, char(2))
																, isnull(CEDNG_COMM_PREM_TAX, char(2))
																, isnull(CEDNG_COMM_SURVEY_FEE_PCT, char(2))
																, isnull(BRKRG_PCT, char(2))
																, isnull(BRKRG_OF, char(2))
																, isnull(BRKRG_CURR, char(2))
																, isnull(NO_CLM_BONUS_PCT, char(2))
																, isnull(NO_CLAIM_BONUS_DATE, char(2))
																, isnull(SEC_AGG_LMT_PCT, char(2))
																, isnull(SEC_AGG_LMT_PCT_PREM, char(2))
																, isnull(SEC_AGG_LMT_AMT_CENT_PCT, char(2))
																, isnull(SEC_AGG_LMT_AWAC_AMT, char(2))
																, isnull(SEC_OCC_LMT_DESC, char(2))
																, isnull(SEC_OCC_LMT_AMT, char(2))
																, isnull(SEC_OCC_LMT_PCT, char(2))
																, isnull(SEC_ANN_AGG_LMT_AMT, char(2))
																, isnull(SEC_ANN_AGG_LMT_PCT, char(2))
																, isnull(SEC_ANN_AGG_LMT_PCT_PREM, char(2))
																, isnull(SEC_ANN_AGG_AMT_CENT_PCT, char(2))
																, isnull(SEC_ANN_AGG_AWAC_AMT, char(2))
																, isnull(SEC_CUR_LOSS_CAP_LMT_DESC, char(2))
																, isnull(SEC_CUR_LOSS_CAP_LMT_AMT, char(2))
																, isnull(SEC_CUR_LOSS_CAP_LMT_PCT, char(2))
																, isnull(SEC_CUR_LOSS_CAP_LMT_PCTP, char(2))
																, isnull(SEC_CUR_LOSS_AMT_CENT_PCT, char(2))
																, isnull(SEC_CUR_LOSS_AWAC_AMT, char(2))
																, isnull(SEC_FRNCHS_MIN_AMT, char(2))
																, isnull(SEC_FRNCHS_MAX_AMT, char(2))
																, isnull(SEC_FRNCHS_EST_AMT, char(2))
																, isnull(SEC_WRRNT_RSK_PRG, char(2))
																, isnull(SEC_WRRNT_INDSTR_LOSS, char(2))
																, isnull(SEC_ANN_AGG_LMT_DESC, char(2))
																, isnull(SEC_XPL_PCT, char(2))
																, isnull(SEC_XPL_ANN_AGG, char(2))
																, isnull(SEC_ECO_DESC, char(2))
																, isnull(SEC_ECO_OCC_LMT, char(2))
																, isnull(SEC_ECO_PCT, char(2))
																, isnull(SEC_ECO_ANN_AGG, char(2))
																, isnull(SEC_INDXN_CLSE_INDX, char(2))
																, isnull(SEC_INDXN_CLSE_DT, char(2))
																, isnull(SEC_INDXN_CLSE_MRGN, char(2))
																, isnull(SEC_INDXN_CLSE_INDX_NM, char(2))
																, isnull(SEC_INDXN_CLSE_CURR, char(2))
																, isnull(CNTRCT_SEC_TYPE, char(2))
																, isnull(TRTY_TYP, char(2))
																, isnull(SUNST, char(2))
																, isnull(SUNST_MO, char(2))
																, isnull(SUBJECT_PREMIUM__, char(2))
																, isnull(MAX_PLCY_LMT_AMT, char(2))
																, isnull(PLCY_LEN_MAX, char(2))
																, isnull(PLCY_LEN_AVG, char(2))
																, isnull(PLCY_RETRO_DT_MAX, char(2))
																, isnull(LIMIT_CURR_CD, char(2))
																, isnull(LIMIT_CURR_NM, char(2))
                                ) ) ,2) ) AS hash_value
														, source_key
							FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
									tt.CNTRCT_SEC_NBR AS row_key,
                  s.BE_CD
                , s.BE_NAME
                , s.CNTRCT_SEC_NBR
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
                , s.LIMIT_CURR_NM,
									s.source_key
						  FROM      AW_STG.kalido.att_cntrct_sec s
									LEFT JOIN EDW_PREPROD.cognos.att_cntrct_sec tt ON s.be_cd = tt.CNTRCT_SEC_NBR
									AND s.source_key = tt.source_key  
									AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

