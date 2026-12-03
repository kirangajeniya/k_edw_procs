





CREATE VIEW [SSIS].[vw_TIRS_UW_TDS_Contract]
AS



SELECT
ISNULL(CONVERT(VARCHAR,trty_no) + CONVERT(VARCHAR,und_yr) + CONVERT(VARCHAR,section_no),'-9999')AS CNTRCT_SEC_NBR,
CAST(ISNULL(NULLIF(LTRIM(RTRIM(curr_cd)),''),'-9999') AS VARCHAR) AS PREM_CURR_CD,

CASE WHEN prem_adj_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16), prem_adj_dt, 20),4) + 'M' + SUBSTRING(convert(char(16), prem_adj_dt, 20),6,2) + 'D' 
+ SUBSTRING(convert(char(16), prem_adj_dt, 20),9,2) END AS ADJ_DT_FROM,

CASE WHEN prem_adj_dt_final IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16), prem_adj_dt_final, 20),4) + 'M' + SUBSTRING(convert(char(16), prem_adj_dt_final, 20),6,2) + 'D' 
+ SUBSTRING(convert(char(16), prem_adj_dt_final, 20),9,2) END AS ADJ_DT_TO,
ISNULL(subject_prem_amt,0) AS SUBJ_PREM,
ISNULL(estim_prem_amt,0) AS EST_PREM,
ISNULL(deposit_prem_amt,0) AS DPST_PREM,
ISNULL(flat_min_prem_amt,0) AS FLAT_MIN_PREM,
ISNULL(trc_estim_prem,0) AS AWAC_EST_PREM,
ISNULL(init_epi_base,0) AS INIT_EST_PREM,
ISNULL(brkr_fee_amt,0) AS BRKRG_FEE,
ISNULL(subject_prem_amt_usd,0) AS SUBJ_PREM_USD,
ISNULL(estim_prem_amt_usd,0) AS EST_PREM_USD,
ISNULL(deposit_prem_amt_usd,0) AS DPST_PREM_USD,
ISNULL(flat_min_prem_amt_usd,0) AS FLAT_MIN_PREM_USD,
ISNULL(trc_estim_prem_us,0) AS AWAC_EST_PREM_USD,
ISNULL(init_epi_usd,0) AS INIT_EST_PREM_USD,
ISNULL(brkr_fee_amt_usd,0) AS BRKRG_FEE_USD,
touch_dt--FOR CDC


FROM EDW_Staging.dbo.TIRS_TDS_UW






