
CREATE VIEW V_ATT_CNTRCT_SEC_EDW
AS 
/**********************************************************************************
        **             Name:   dbo.CONTRCT_SECT_VW
        **             Desc:   converting Amounts, Percentage fields to numeric for reporting.
        **
        **             Date:                  Author:                Description:
        **             ----------             -----------            --------------------------------------
        **                             
        **********************************************************************************/
SELECT [BE_ID]
      ,[START_DATE]
      ,[END_DATE]
      ,[BE_NAME]
      ,[CNTRCT_SEC_NBR]
      ,[SECTION_STATUS]
      ,[SECTION_REFERENCE]
      ,[PLCY_RETRO_DT_AVG]
      ,[CMN_PLCY_EXPR_MAX]
      ,ISNULL(CASE     WHEN ISNUMERIC([PREM_CLMS_PCT]) = 1
                                      THEN CONVERT(DECIMAL(18,2),[PREM_CLMS_PCT])
                                      ELSE NULL END,0) AS [PREM_CLMS_PCT]
      ,ISNULL(CASE     WHEN ISNUMERIC([PREM_OCC_PCT]) = 1
                                      THEN CONVERT(DECIMAL(18,2),[PREM_OCC_PCT])
                                      ELSE NULL END,0) AS [PREM_OCC_PCT]
      ,ISNULL(CASE     WHEN ISNUMERIC([MAX_PLCY_LMT_CLM]) = 1
                                   THEN CONVERT(DECIMAL(38,0),[MAX_PLCY_LMT_CLM])
                                   ELSE NULL END,0) AS [MAX_PLCY_LMT_CLM]
      ,ISNULL(CASE     WHEN ISNUMERIC([MAX_PLCY_LMT_OCC]) = 1
                                   THEN CONVERT(DECIMAL(38,0),[MAX_PLCY_LMT_OCC])
                                   ELSE NULL END,0) AS [MAX_PLCY_LMT_OCC]
      ,ISNULL(CASE     WHEN ISNUMERIC([APP_LMT]) = 1
                                   THEN CONVERT(DECIMAL(38,0),[APP_LMT])
                                   ELSE NULL END,0) AS [APP_LMT]
      ,ISNULL(CASE     WHEN ISNUMERIC([ACTL_SGN_LN_PCT]) = 1
                                      THEN CONVERT(DECIMAL(18,2),[ACTL_SGN_LN_PCT])
                                      ELSE NULL END,0) AS [ACTL_SGN_LN_PCT]
      ,[EST_LOSS]
      ,[STD_DEV]
      ,[SEC_NAME]
      ,[RELCT_FCT]
      ,[SEC_INDXN_CLSE_TYP]
      ,[REINSTMT_NBR_ALLWD]
      ,[REINSTMT_FREE]
      ,[REINSTMT_PRO_RATA_TIME]
      ,ISNULL(CASE     WHEN ISNUMERIC([REINSTMT_TIME_SUB_MIN_PCT]) = 1
                                      THEN CONVERT(DECIMAL(18,2),[REINSTMT_TIME_SUB_MIN_PCT])
                                      ELSE NULL END,0) AS [REINSTMT_TIME_SUB_MIN_PCT]
      ,REINSTMT_PRO_RATA_AMT
      ,ISNULL(CASE     WHEN ISNUMERIC([REINSTMT_PREM_PCT]) = 1
                                      THEN CONVERT(DECIMAL(18,2),[REINSTMT_PREM_PCT])
                                      ELSE NULL END,0) AS [REINSTMT_PREM_PCT]
      ,ISNULL(CASE     WHEN ISNUMERIC([REINSTMT_BRKR_PCT]) = 1
                                      THEN CONVERT(DECIMAL(18,2),[REINSTMT_BRKR_PCT])
                                      ELSE NULL END,0) AS [REINSTMT_BRKR_PCT]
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
      ,ISNULL(CASE     WHEN ISNUMERIC([MIN_COMM]) = 1
                                  THEN CONVERT(DECIMAL(38,0),[MIN_COMM])
                                  ELSE NULL END,0) as [MIN_COMM]
      ,[REINSTMT_PYBL_AS]
      ,ISNULL(case     when ISNUMERIC([REINSTMT_PYBL_AMT]) = 1
                                   Then CONVERT(DECIMAL(38,0),[REINSTMT_PYBL_AMT])
                                   else null end,0) as [REINSTMT_PYBL_AMT]
      ,ISNULL(case     when ISNUMERIC([REINSTMT_PYBL_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[REINSTMT_PYBL_PCT])
                                      else null end,0) as [REINSTMT_PYBL_PCT]
      ,[REINSTMT_EXTRA_COND]
      ,[SEC_PROFIT_COMM_TYPE]
      ,ISNULL(case     when ISNUMERIC([SEC_LC_LOSS_RATIO_BGN_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_LC_LOSS_RATIO_BGN_PCT])
                                      else null end,0) as [SEC_LC_LOSS_RATIO_BGN_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_LC_LOSS_RATIO_END_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_LC_LOSS_RATIO_END_PCT])
                                      else null end,0) as [SEC_LC_LOSS_RATIO_END_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_COMM_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_COMM_PCT])
                                      else null end,0) as [SEC_COMM_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_LC_EXCSS_RT_BGN_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_LC_EXCSS_RT_BGN_PCT])
                                      else null end,0) as [SEC_LC_EXCSS_RT_BGN_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_LC_EXCSS_RT_END_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_LC_EXCSS_RT_END_PCT])
                                      else null end,0) as [SEC_LC_EXCSS_RT_END_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_LC_CC_TKBK_BEG_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_LC_CC_TKBK_BEG_PCT])
                                      else null end,0) as [SEC_LC_CC_TKBK_BEG_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_LP_LOSS_RATIO_BGN_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_LP_LOSS_RATIO_BGN_PCT])
                                      else null end,0) as [SEC_LP_LOSS_RATIO_BGN_PCT]
	  ,ISNULL(case     when ISNUMERIC([SEC_LP_LOSS_RATIO_END]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_LP_LOSS_RATIO_END])
                                      else null end,0) as [SEC_LP_LOSS_RATIO_END]
      ,ISNULL(case     when ISNUMERIC([SEC_LP_CC_TKBK_BGN_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_LP_CC_TKBK_BGN_PCT])
                                      else null end,0) as [SEC_LP_CC_TKBK_BGN_PCT]
      ,[SEC_XPL_DESC]
          ,ISNULL(case when ISNUMERIC(SEC_XPL_OCC_LMT) = 1
                                  Then CONVERT(DECIMAL(38,0),SEC_XPL_OCC_LMT)
                                  else null end,0)  as  SEC_XPL_OCC_LMT
      ,[SEC_MGMT_EXPNS_AFTR]
      ,[SEC_MGMT_BASE]
      ,[REM_DAYS]
      ,ISNULL(case     when ISNUMERIC([DEPOSIT_PREMIUM]) = 1
                                      Then CONVERT(DECIMAL(38,0),[DEPOSIT_PREMIUM])
                                      else null end,0) as [DEPOSIT_PREMIUM]
      ,[NBR_INSTL]
      ,ISNULL(case     when ISNUMERIC([MIN_PREM]) = 1
                                      Then CONVERT(DECIMAL(38,0),[MIN_PREM])
                                      else null end,0) as [MIN_PREM]
      ,[CNFRM_DAYS]
      ,[PREM_WRRNT_DAYS]
      ,[SUB_PREM_TYPE]
      ,ISNULL(case     when ISNUMERIC([GRSS_UP_PREM_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[GRSS_UP_PREM_PCT])
                                      else null end,0) as [GRSS_UP_PREM_PCT]
      ,[SEC_AGG_LMT_DESC]
      ,ISNULL(case     when ISNUMERIC([SEC_AGG_LMT_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_AGG_LMT_AMT])
                                      else null end,0) as [SEC_AGG_LMT_AMT]
      ,[MIN_COMM_AT]
      ,[PREM_BASIS_SLDNG_COMM]
      ,[PREM_BASIS_SLDNG_EVERY]
      ,[PROVISIONAL_COMM_]
      ,[EXT_RPT_PRD_MONTH_MAX]
      ,[EXT_RPT_PRD_MONTH_AVG]
      ,[CMN_PLCY_INCEPT_MAX]
      ,[PREM_BASIS]
      ,ISNULL(case     when ISNUMERIC([SLDG_SCLE_MAX_COMM]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SLDG_SCLE_MAX_COMM])
                                      else null end,0) as [SLDG_SCLE_MAX_COMM]
      ,[DEFCT_ATTACH_PT]
      ,[CRDT_ATTACH_PT]
      ,[PAYBACK]
      ,[RT_LN]
	  ,ISNULL(case     when ISNUMERIC([CEDNG_COMM_FLAT_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[CEDNG_COMM_FLAT_PCT])
                                      else null end,0) as [CEDNG_COMM_FLAT_PCT]
	  ,ISNULL(case     when ISNUMERIC([CEDNG_COMM_OVRRD_ORIG_PLS]) = 1
                                      Then CONVERT(DECIMAL(18,2),[CEDNG_COMM_OVRRD_ORIG_PLS])
                                      else null end,0) as [CEDNG_COMM_OVRRD_ORIG_PLS]
      ,ISNULL(case     when ISNUMERIC([SEC_OCC_LMT_PCT_PREM]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_OCC_LMT_PCT_PREM])
                                      else null end,0) as [SEC_OCC_LMT_PCT_PREM]
      ,ISNULL(case     when ISNUMERIC([SEC_OCC_LMT_AMT_CENT_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_OCC_LMT_AMT_CENT_PCT])
                                      else null end,0) as [SEC_OCC_LMT_AMT_CENT_PCT]
      ,[FXD_RT_EXCH]
      ,ISNULL(case     when ISNUMERIC([ACCM_LMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[ACCM_LMT])
                                      else null end,0) as [ACCM_LMT]
      ,ISNULL(case     when ISNUMERIC([TRTY_LMT_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[TRTY_LMT_AMT])
                                      else null end,0) as [TRTY_LMT_AMT]
      ,ISNULL(case     when ISNUMERIC([RTN_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[RTN_AMT])
                                      else null end,0) as [RTN_AMT]
      ,ISNULL(case     when ISNUMERIC([AWAC_LMT_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[AWAC_LMT_AMT])
                                      else null end,0) as [AWAC_LMT_AMT]
      ,[CO_INSR_FCT]
      ,ISNULL(case     when ISNUMERIC([APPLY_LMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[APPLY_LMT])
                                      else null end,0) as [APPLY_LMT]
      ,[ADJ_DT_FROM]
      ,[ADJ_DT_TO]
      ,[RT]
      ,[EXPCT_LOSS_RATIO]
      ,[EXPCT_MRGN]
      ,[CAT_MOD_TYPE]
      ,[CAT_MOD_VER]
      ,[INIT_BASE_CURR]
      ,ISNULL(case     when ISNUMERIC([SEC_OCC_LMT_AWAC_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_OCC_LMT_AWAC_AMT])
                                      else null end,0) as [SEC_OCC_LMT_AWAC_AMT]
      ,CEDNG_COMM_OVRRD_OF
      ,ISNULL(case     when ISNUMERIC([CEDNG_COMM_OVRRD_NOT_EXCD]) = 1
                                      Then CONVERT(DECIMAL(38,0),[CEDNG_COMM_OVRRD_NOT_EXCD])
                                      else null end,0) as [CEDNG_COMM_OVRRD_NOT_EXCD]
      ,CEDNG_COMM_OVRRD_PCT_OF
      ,ISNULL(case     when ISNUMERIC([CEDNG_COMM_PREM_TAX]) = 1
                                      Then CONVERT(DECIMAL(38,0),[CEDNG_COMM_PREM_TAX])
                                      else null end,0) as [CEDNG_COMM_PREM_TAX]
      ,ISNULL(case     when ISNUMERIC([CEDNG_COMM_SURVEY_FEE_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[CEDNG_COMM_SURVEY_FEE_PCT])
                                      else null end,0) as [CEDNG_COMM_SURVEY_FEE_PCT]
      ,ISNULL(case     when ISNUMERIC([BRKRG_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[BRKRG_PCT])
                                      else null end,0) as [BRKRG_PCT]
      ,[BRKRG_OF]
      ,[BRKRG_CURR]
      ,ISNULL(case     when ISNUMERIC([NO_CLM_BONUS_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[NO_CLM_BONUS_PCT])
                                      else null end,0) as [NO_CLM_BONUS_PCT]
      ,[NO_CLAIM_BONUS_DATE]
      ,ISNULL(case     when ISNUMERIC([SEC_AGG_LMT_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_AGG_LMT_PCT])
                                     else null end,0) as [SEC_AGG_LMT_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_AGG_LMT_PCT_PREM]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_AGG_LMT_PCT_PREM])
                                      else null end,0) as [SEC_AGG_LMT_PCT_PREM]
      ,ISNULL(case     when ISNUMERIC([SEC_AGG_LMT_AMT_CENT_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_AGG_LMT_AMT_CENT_PCT])
                                      else null end,0) as [SEC_AGG_LMT_AMT_CENT_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_AGG_LMT_AWAC_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_AGG_LMT_AWAC_AMT])
                                      else null end,0) as [SEC_AGG_LMT_AWAC_AMT]
      ,[SEC_OCC_LMT_DESC]
      ,ISNULL(case     when ISNUMERIC([SEC_OCC_LMT_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_OCC_LMT_AMT])
                                      else null end,0) as [SEC_OCC_LMT_AMT]
      ,ISNULL(case     when ISNUMERIC([SEC_OCC_LMT_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_OCC_LMT_PCT])
                                      else null end,0) as [SEC_OCC_LMT_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_ANN_AGG_LMT_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_ANN_AGG_LMT_AMT])
                                      else null end,0) as [SEC_ANN_AGG_LMT_AMT]
      ,ISNULL(case     when ISNUMERIC([SEC_ANN_AGG_LMT_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_ANN_AGG_LMT_PCT])
                                      else null end,0) as [SEC_ANN_AGG_LMT_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_ANN_AGG_LMT_PCT_PREM]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_ANN_AGG_LMT_PCT_PREM])
                                      else null end,0) as [SEC_ANN_AGG_LMT_PCT_PREM]
      ,ISNULL(case     when ISNUMERIC([SEC_ANN_AGG_AMT_CENT_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_ANN_AGG_AMT_CENT_PCT])
                                      else null end,0) as [SEC_ANN_AGG_AMT_CENT_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_ANN_AGG_AWAC_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_ANN_AGG_AWAC_AMT])
                                      else null end,0) as [SEC_ANN_AGG_AWAC_AMT]
      ,[SEC_CUR_LOSS_CAP_LMT_DESC]
     ,ISNULL(case     when ISNUMERIC([SEC_CUR_LOSS_CAP_LMT_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_CUR_LOSS_CAP_LMT_AMT])
                                      else null end,0) as [SEC_CUR_LOSS_CAP_LMT_AMT]
      ,ISNULL(case     when ISNUMERIC([SEC_CUR_LOSS_CAP_LMT_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_CUR_LOSS_CAP_LMT_PCT])
                                      else null end,0) as [SEC_CUR_LOSS_CAP_LMT_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_CUR_LOSS_CAP_LMT_PCTP]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_CUR_LOSS_CAP_LMT_PCTP])
                                      else null end,0) as [SEC_CUR_LOSS_CAP_LMT_PCTP]
      ,ISNULL(case     when ISNUMERIC([SEC_CUR_LOSS_AMT_CENT_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_CUR_LOSS_AMT_CENT_PCT])
                                      else null end,0) as [SEC_CUR_LOSS_AMT_CENT_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_CUR_LOSS_AWAC_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_CUR_LOSS_AWAC_AMT])
                                      else null end,0) as [SEC_CUR_LOSS_AWAC_AMT]
      ,ISNULL(case     when ISNUMERIC([SEC_FRNCHS_MIN_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_FRNCHS_MIN_AMT])
                                      else NULL end,0) as [SEC_FRNCHS_MIN_AMT]
      ,ISNULL(case     when ISNUMERIC([SEC_FRNCHS_MAX_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_FRNCHS_MAX_AMT])
                                      else NULL end,0) as [SEC_FRNCHS_MAX_AMT]
      ,ISNULL(case     when ISNUMERIC([SEC_FRNCHS_EST_AMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_FRNCHS_EST_AMT])
                                      else null end,0) as [SEC_FRNCHS_EST_AMT]
      ,[SEC_WRRNT_RSK_PRG]
      ,[SEC_WRRNT_INDSTR_LOSS]
      ,[SEC_ANN_AGG_LMT_DESC]
      ,ISNULL(case when ISNUMERIC(SEC_XPL_PCT) = 1
                                      Then CONVERT(DECIMAL(18,2),SEC_XPL_PCT)
                                      else NULL end,0) as  SEC_XPL_PCT
       ,ISNULL(case    when ISNUMERIC(SEC_XPL_ANN_AGG) = 1
                                   Then CONVERT(DECIMAL(38,0),SEC_XPL_ANN_AGG)
                                   else NULL end,0)  as  SEC_XPL_ANN_AGG
      ,[SEC_ECO_DESC]
      ,ISNULL(case     when ISNUMERIC([SEC_ECO_OCC_LMT]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_ECO_OCC_LMT]) 
                               else NULL end,0) as [SEC_ECO_OCC_LMT]
      ,ISNULL(case     when ISNUMERIC([SEC_ECO_PCT]) = 1
                                      Then CONVERT(DECIMAL(18,2),[SEC_ECO_PCT])
                                      else NULL end,0) as  [SEC_ECO_PCT]
      ,ISNULL(case     when ISNUMERIC([SEC_ECO_ANN_AGG]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SEC_ECO_ANN_AGG]) 
                               else NULL end,0) as [SEC_ECO_ANN_AGG]
      ,[SEC_INDXN_CLSE_INDX]
      ,[SEC_INDXN_CLSE_DT]
      ,[SEC_INDXN_CLSE_MRGN]
      ,[SEC_INDXN_CLSE_INDX_NM]
      ,[SEC_INDXN_CLSE_CURR]
      ,[CNTRCT_SEC_TYPE]
      ,[TRTY_TYP]
      ,[SUNST]
      ,[SUNST_MO]
      ,ISNULL(case     when ISNUMERIC([SUBJECT_PREMIUM__]) = 1
                                      Then CONVERT(DECIMAL(38,0),[SUBJECT_PREMIUM__]) 
                               else NULL end,0) as [SUBJECT_PREMIUM__]
      ,ISNULL(case     when ISNUMERIC([MAX_PLCY_LMT_AMT]) = 1
                               Then CONVERT(DECIMAL(38,0),[MAX_PLCY_LMT_AMT])  
                                      else NULL end,0) as  [MAX_PLCY_LMT_AMT]
      ,[PLCY_LEN_MAX]
      ,[PLCY_LEN_AVG]
      ,[PLCY_RETRO_DT_MAX]
      ,[LIMIT_CURR_CD]
      ,[LIMIT_CURR_NM]
  FROM [EDW_PREPROD].[dbo].[ATT_CNTRCT_SEC]

