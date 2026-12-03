
--SELECT * FROM AW_STG.cognos.stage_att_contract
--SELECT hash_value, COUNT(*) FROM cognos.stage_att_contract GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value


CREATE VIEW cognos.stage_att_contract
AS
/*
SELECT TOP 10 * FROM      AW_STG.kalido.att_branch
SELECT TOP 10 * FROM      AW_STG.kalido.att_cov s
SELECT TOP 10 * FROM      AW_STG.kalido.att_contract s
SELECT TOP 10 * FROM      edw_preprod.dbo.att_contract s
SELECT TOP 10 * FROM      edw_preprod.cognos.att_cov
SELECT COLUMN_NAME + ', ' FROM aw_stg.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'kalido' AND TABLE_NAME = 'att_contract' ORDER BY ORDINAL_POSITION

SELECT '+  CAST(ISNULL(' + COLUMN_NAME + ', 0) AS VARCHAR(255))' FROM aw_stg.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'kalido' AND TABLE_NAME = 'att_contract' ORDER BY ORDINAL_POSITION
SELECT ', s.' + COLUMN_NAME FROM aw_stg.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'kalido' AND TABLE_NAME = 'att_contract' ORDER BY ORDINAL_POSITION
*/

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					BE_CD
         ,BE_NAME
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
          lower(convert(varchar(256),hashbytes('sha2_256',CONCAT_WS(char(7)
                                , isnull(be_name, char(2))
                                  , CAST(ISNULL(CONTRACT_NBR, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(PLCY_SRC, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(FINANCIAL_LOB, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LMT_EXCHANGE_RATE, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(AGG_LMT_AMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(AGG_LMT_PCT_PREM, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(AGG_LMT_AMT_CENT_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(AGG_LMT_AWAC_AMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(OCC_LMT_PCT_PREM, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(OCC_LMT_AMT_CENT_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ANN_AGG_DED_LMT_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CUR_LR_CAP_LMT_DESC, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CUR_LR_CAP_LMT_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CUR_LR_CAP_LMT_PCT_PREM, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CUR_LR_AMT_CENT_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CUR_LR_AWAC_AMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(WRRNT_RSK_PRG, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LC_LOSS_RATIO_BGN_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LC_EXCSS_RT_END_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LC_CDNG_CMP_TKBK_BEG, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LP_LOSS_RATIO_BEG_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LP_LOSS_RATIO_END, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(INDXN_CLSE_INDX_NM, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(INDXN_CLSE_CURR, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(PROFIT_COMM_TYP, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(COMM_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(PROFIT_COMM_ADJ_FNL_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(PROFIT_COMM_ADJ_FREQ, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(MGMT_BASE, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LAST_UPDT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CLMS_PROCSS_CLM_DEPT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(INRNG_RI, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ASSM_LIAB_CUT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(REV_QUAL_CNTRL, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ACCMD_BUS, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(UNUSL_LOSS_LMTNS, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(AWAC_LEAD, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(SOB_RETRO_FAC_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(AWAC_LND_REFR, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(PSAC_NBR, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LLOYDS_BOX, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(SGND_LN_SLIP_ORD_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(SLIP_ORDR_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(TIME_PRD, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(BRKR_CONT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(BILL_COMPANY_REF, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(EFF_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LP_CDNG_CMP_TKBK_BEG_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(XPL_OCC_LMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(XPL_ANN_AGG, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ECO_OCC_LMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(TERMS_TRD_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(MULTI_YR_FROM, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(STOP_PYMNT_FLG, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(STOP_PYMNT_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CANCELED_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CANCELED_BY, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CANCELED_RSN, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(REACTIVE_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(TERM_CONTNS, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CANCELBLE_DAYS, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CANCELBLE_FREQ, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CONTRACT_REFERENCE, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(GRP_NAME, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(AGG_LMT_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(OCC_LMT_DESC, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(OCC_LMT_AMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(OCC_LMT_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(OCC_LMT_AWAC_AMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ANN_AGG_DED_LMT_DESC, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ANN_AGG_DED_LMT_AMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ANN_AGG_DED_LMT_PCT_PREM, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ANN_AGG_DED_AMT_CENT_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ANN_AGG_DED_AWAC_AMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CUR_LR_CAP_LMT_AMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(FRNCHS_MIN_AMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(FRNCHS_MAX_AMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(FRNCHS_EST_AMT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(WRRNT_INDSTR_LOSS, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LC_LOSS_RATIO_END_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LC_EXCSS_RT_BGN_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(INDXN_CLSE_MRGN, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(INDXN_CLSE_TYPE, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(PROFIT_COMM_ADJ_FRST_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(MGMT_EXP_AFTR, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(UNDERWRITING_YEAR, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(TIRS_UW_VER_NBR, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(RENEW_SUBMSS, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CRTD, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(AUTHRZD_LN_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(EST_SGND_LN_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ACTL_SGND_LN, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ASSTD_TRTY_NBR, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(US_COAST, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(INCL_WORKERS_COMP, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ACTL_REV, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(AUTO_CALC_UNERND_PREM, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(SOB_RETRO_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(SOB_TRTY_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(SOB_DIRECT_PRM_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(SOB_TOTAL_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LIRMA_BUS, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(DWNGRD_CLSE, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(RTNG_AGNCY_TRIG, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(TWO_WAY_TRIG, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(THRSH, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CDNG_COMPANY_REF, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(CDNG_COMPANY_CONT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(BRKR_REF, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(BILL_COMPANY_CONT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(INCEPT_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(EXP_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(XPL_DESC, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(XPL_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ECO_DESC, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ECO_PCT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ECO_ANN_AGG, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(INDXN_CLSE_INDX, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(INDXN_CLSE_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(MULTI_YR_TO, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(STOP_PYMNT_TXT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(PNOC_BY, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(AGG_LMT_DESC, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LMT_CURR_CD, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LMT_CURR_NAME, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(LAST_UW_AUDIT_DT, char(2)) AS VARCHAR(255))
                                  , CAST(ISNULL(ACTIVE_DT, char(2)) AS VARCHAR(255))
														      ) ) ,2) ) AS hash_value,
														source_key
							FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
									tt.CONTRACT_NBR AS row_key,
                  s.BE_CD
                , s.BE_NAME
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
                , s.ACTIVE_DT,
									s.source_key
						  FROM      AW_STG.kalido.att_contract s
									LEFT JOIN EDW_PREPROD.cognos.att_contract tt ON s.be_cd = tt.CONTRACT_NBR
									AND s.source_key = tt.source_key  
									AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

