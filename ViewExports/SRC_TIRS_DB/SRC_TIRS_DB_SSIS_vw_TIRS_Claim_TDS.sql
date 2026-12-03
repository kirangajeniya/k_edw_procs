


CREATE VIEW [SSIS].[vw_TIRS_Claim_TDS]
AS



SELECT
CASE WHEN pol_frm_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),pol_frm_dt,20),4) + 'M' + SUBSTRING(convert(char(16),pol_frm_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),pol_frm_dt,20),9,2) END AS PLCY_PRD_FRM,
CASE WHEN pol_to_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),pol_to_dt,20),4) + 'M' + SUBSTRING(convert(char(16),pol_to_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),pol_to_dt,20),9,2) END AS PLCY_PRD_TO,
CASE WHEN loss_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),loss_dt,20),4) + 'M' + SUBSTRING(convert(char(16),loss_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),loss_dt,20),9,2) END AS LOSS_DT,
CASE WHEN rpt_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),rpt_dt,20),4) + 'M' + SUBSTRING(convert(char(16),rpt_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),rpt_dt,20),9,2) END AS RPRT_DT,
CASE WHEN LEN(ISNULL(clm.curr_cd,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.curr_cd))END AS CLM_CURR_CD,
CASE WHEN ced_close_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),ced_close_dt,20),4) + 'M' + SUBSTRING(convert(char(16),ced_close_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),ced_close_dt,20),9,2) END AS CDNT_CLSD_DT,
ISNULL(clm.recovery_amt,0) AS REC_AMT,
CASE WHEN lastmod_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),lastmod_dt,20),4) + 'M' + SUBSTRING(convert(char(16),lastmod_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),lastmod_dt,20),9,2) END AS LAST_MOD_DT,
CASE WHEN disputed_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),disputed_dt,20),4) + 'M' + SUBSTRING(convert(char(16),disputed_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),disputed_dt,20),9,2) END AS DSP_DT,
ISNULL(CONVERT(VARCHAR(200),clm.acct_yr),'1900') AS ACCNT_YR,
CASE WHEN trx_entry_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),trx_entry_dt,20),4) + 'M' + SUBSTRING(convert(char(16),trx_entry_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),trx_entry_dt,20),9,2) END AS ENTR_DT,
CASE WHEN LEN(ISNULL(clm.trx_curr_cd,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.trx_curr_cd))END AS TXN_CURR_CD,
ISNULL(clm.indmnty_amt,0) AS IDMNT_AMT,
ISNULL(clm.xpns_amt,0) AS EXPNS_AMT,
ISNULL(clm.delta_rsrvs,0) AS CHNG_RESRV,
ISNULL(clm.delta_ac_rsrvs,0) AS CHNG_AC_RESRV,
ISNULL(clm.delta_lae_rsrvs,0) AS CHNG_LAE,
ISNULL(clm.trc_xpns,0) AS AWAC_EXPNS,
ISNULL(clm.settl_amt,0) AS STLMT_AMT,
ISNULL(clm.reinstmt_amt,0) AS RINST_PREM,
ISNULL(clm.brokerage,0) AS BRKRG,
ISNULL(clm.tax_on_prem,0) AS TAX,
ISNULL(clm.indmnty_amt_fgu,0) AS IDMNT_FGU,
ISNULL(clm.xpns_amt_fgu,0) AS EXP_FGU,
ISNULL(clm.delta_lae_rsrv_fgu,0) AS CHNG_RES_FGU,
CASE WHEN LEN(ISNULL(clm.settl_curr_cd,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.settl_curr_cd))END AS STLMT_CURR_CD,
CASE WHEN reg_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),reg_dt,20),4) + 'M' + SUBSTRING(convert(char(16),reg_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),reg_dt,20),9,2) END AS REGT_DT,
CASE WHEN pymt_rqst_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),pymt_rqst_dt,20),4) + 'M' + SUBSTRING(convert(char(16),pymt_rqst_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),pymt_rqst_dt,20),9,2) END AS PYMNT_REQ_DT,
CASE WHEN touch_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),touch_dt,20),4) + 'M' + SUBSTRING(convert(char(16),touch_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),touch_dt,20),9,2) END AS LAST_MOD_TCH_DT,
ISNULL(CONVERT(VARCHAR(200),clm.trans_key),'-9999') AS CLM_TXN_CD,
CASE WHEN gl_export_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),gl_export_dt,20),4) + 'M' + SUBSTRING(convert(char(16),gl_export_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),gl_export_dt,20),9,2) END AS SUN_EXPRT_DT,
ISNULL(clm.chg_tot_incurred,0) AS CHG_TOT_INCURRED,
ISNULL(clm.tot_paid,0) AS TOT_PAID,
CASE WHEN LEN(ISNULL(clm.clm_key,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.clm_key))END AS CLM_CD,
CONVERT(VARCHAR,clm.trty_no) + CONVERT(VARCHAR,und_yr) AS CNTRCT_SEC_NBR,
trty_key,---these would be matched with LKP in SSIS
und_yr,
trty_no,
section_key,
lastmod_dt,
touch_dt
FROM SRC_TIRS_DB.dbo.EDW_CLM_Master clm where trans_key is not null



