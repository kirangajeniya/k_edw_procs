
--SELECT COUNT(*) from [SSIS].[vw_TIRS_ACCT_TDS] -- 1888424

--drop view [SSIS].[vw_TIRS_ACCT_TDS]
CREATE VIEW [SSIS].[vw_TIRS_ACCT_TDS]
AS

--DATES
SELECT 
CASE WHEN reg_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),reg_dt,20),4) + 'M' + 
SUBSTRING(convert(char(16),reg_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),reg_dt,20),9,2) END AS REGT_DT,

CASE WHEN acct_from_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),acct_from_dt,20),4) + 'M' + 
SUBSTRING(convert(char(16),acct_from_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),acct_from_dt,20),9,2) END AS ACCNT_FRM_DT,

CASE WHEN acct_to_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),acct_to_dt,20),4) + 'M' +
 SUBSTRING(convert(char(16),acct_to_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),acct_to_dt,20),9,2) END AS ACCNT_TO_DT,
 
CASE WHEN due_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),due_dt,20),4) + 'M' + 
SUBSTRING(convert(char(16),due_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),due_dt,20),9,2) END AS DUE_DT,

CASE WHEN receive_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),receive_dt,20),4) + 'M' + 
SUBSTRING(convert(char(16),receive_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),receive_dt,20),9,2) END AS RECV_DT,

CASE WHEN mv.create_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),mv.create_dt,20),4) + 'M' + 
SUBSTRING(convert(char(16),mv.create_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),mv.create_dt,20),9,2) END AS CRTD_DT,

CASE WHEN perm_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),perm_dt,20),4) + 'M' + 
SUBSTRING(convert(char(16),perm_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),perm_dt,20),9,2) END AS PERM_DT,

CASE WHEN lastmod_dt IS NULL THEN '1900M01D01' ELSE LEFT(convert(char(16),lastmod_dt,20),4) + 'M' + 
SUBSTRING(convert(char(16),lastmod_dt,20),6,2) + 'D' + SUBSTRING(convert(char(16),lastmod_dt,20),9,2) END AS LAST_MOD_DT,

ISNULL(NULLIF(LTRIM(RTRIM(invoice_no)),''),'-9999') AS INV_NBR,
ISNULL(perm_id,-9999) AS PERM_USR_ID,
doc_no AS DOC_NBR,

LTRIM(RTRIM(orig_curr_cd))AS ORG_CURR_CD,
LTRIM(RTRIM(settl_curr_cd))AS STLMT_CURR_CD,
LTRIM(RTRIM(doc_type_cd))AS DOC_TYP_CD,
create_id AS CRTD_USR_ID,
lastmod_id AS LAST_MOD_USR_ID,

CONVERT(VARCHAR,mv.trty_no) + LTRIM(RTRIM(underwriting_year)) AS CNTRCT_NBR,
CONVERT(VARCHAR,cedtrty.trty_no) + LTRIM(RTRIM(underwriting_year)) AS CNTRCT_NBR_CEDED,
CASE WHEN mv.assumed_ceded_flg = 'C' THEN NULL
	 ELSE CONVERT(VARCHAR,mv.trty_no) + LTRIM(RTRIM(underwriting_year)) 
END AS CNTRCT_NBR_ASSUMED,

0 AS COM_TOT,
0 AS LOB_TOT,
0 AS EARNED_PREM,
0 AS ULT_PREM,
0 AS BEG_IBNR,
0 AS END_IBNR,
0 AS COM_TOT_USD,
0 AS LOB_TOT_USD,
0 AS ULT_PREM_USD,
0 AS BEG_IBNR_USD,
0 AS END_IBNR_USD,
0 AS EARNED_PREM_USD,

net_bal_amt AS NET_BAL_AMT_ORIG,
net_bal_us AS NET_BAL_AMT_USD,
unpaid_amt AS UNPD_AMT_ORIG,
unpaid_amt_us AS UNPD_AMT_USD,
settl_bal AS STLMT_BAL,
prem_wr AS WRTN_PREM,
brokerage AS BRKRG,
cash_loss_adv_amt AS CASH_LOSS_ADV_AMT,
cash_loss_refund AS CASH_LOSS_REFUND,
comm AS COMM,
dac_assets AS DAC_ASST,
xpns_amt AS OTHR_EXPNS,
prov_comm_amt AS PROV_COMM,
sldg_comm_amt AS SLDNG_SCL_COMM,
overrider_comm_amt AS OVR_COMM,
deferred_comm_amt AS DEFRD_COMM,
pft_comm_pd AS PROFIT_COMM_PAID,
no_clm_rebate AS NO_CLM_RBT,
math_reserve AS MATH_RESRV,
annuities_reserve AS ANUT_RESRV,
funds_wth_prem AS FND_HELD_PREM,
funds_wth_loss AS FND_HELP_LOSS,
funds_rel_prem AS FND_RLSD_PREM,
funds_rel_loss AS FND_RLSD_LOSS,
int_funds_gross AS INTR_FND_GRSS,
int_funds_wth AS INTR_FND_NET,
tax_refund AS TAX_REFUND,
tax_nonrefund AS TAX_NON_REFUND,
def_prem_wth AS DEFRD_WTHLD,
def_prem_rel AS DEFRD_RELSD,
port_prem_in_amt AS PREM_PORT_IN,
port_prem_out_amt AS PREM_PORT_OUT,
port_loss_in_amt AS LOSS_PORT_IN,
port_loss_out_amt AS LOSS_PORT_OUT,
loss_refund AS COM_ACCT_LOSS_REFUND,
xch_diff AS EXCH_DIFF,
zur_ibnr AS ZRCH_IBNR,
zur_cont_fund AS ZRCH_CONTG_FND,
lae AS LAE,
loss_pd AS LOSS_PAID,
loss_refund AS LOSS_EXP_PAID,
os_losses AS OS_LOSS,
os_lae AS OS_LOSS_EXP,
rpt_ibnr AS RPRT_IBNR,
tax_on_prem AS PREM_TAX,
unearned_prem AS UNERND_PREM,
byline_key AS BYLINE_KEY,
prem_wr_usd AS WRTN_PREM_USD,
brokerage_usd AS BRKRG_USD,
cash_loss_adv_amt_usd AS CASH_LOSS_ADV_AMT_USD,
cash_loss_refund_usd AS CASH_LOSS_REFUND_USD,
comm_usd AS COMM_USD,
dac_assets_usd AS DAC_ASST_USD,
xpns_amt_usd AS OTHR_EXPNS_USD,
prov_comm_amt_usd AS PROV_COMM_USD,
sldg_comm_amt_usd AS SLDNG_SCL_COMM_USD,
overrrider_comm_amt_usd AS OVR_COMM_USD,
deferred_comm_amt_usd AS DEFRD_COMM_USD,
pft_comm_pd_usd AS PROFIT_COMM_PAID_USD,
no_clm_rebate_usd AS NO_CLM_RBT_USD,
math_reserve_usd AS MATH_RESRV_USD,
annuities_reserve_usd AS ANUT_RESRV_USD,
funds_wth_prem_usd AS FND_HELD_PREM_USD,
funds_wth_loss_usd AS FND_HELP_LOSS_USD,
funds_rel_prem_usd AS FND_RLSD_PREM_USD,
funds_rel_loss_usd AS FND_RLSD_LOSS_USD,
int_funds_gross_usd AS INTR_FND_GRSS_USD,
int_funds_wth_usd AS INTR_FND_NET_USD,
tax_refund_usd AS TAX_REFUND_USD,
tax_nonrefund_usd AS TAX_NON_REFUND_USD,
set_defprem_h_key_usd AS DEFRD_WTHLD_USD,
set_defprem_r_key_usd AS DEFRD_RELSD_USD,
port_prem_in_amt_usd AS PREM_PORT_IN_USD,
port_prem_out_amt_usd AS PREM_PORT_OUT_USD,
port_loss_in_amt_usd AS LOSS_PORT_IN_USD,
port_loss_out_amt_usd AS LOSS_PORT_OUT_USD,
loss_refund_usd AS COM_ACCT_LOSS_REFUND_USD,
xch_diff_usd AS EXCH_DIFF_USD,
zur_ibnr_usd AS ZRCH_IBNR_USD,
zur_cont_fund_usd AS ZRCH_CONTG_FND_USD,
lae * orig_xch_rt AS LAE_USD,
-- here 
-- wrong = os_losses_usd AS LOSS_PAID_USD,
-- correct below
loss_pd * orig_xch_rt AS LOSS_PAID_USD,
-- xxxx
loss_refund_usd AS LOSS_EXP_PAID_USD,
os_losses_usd AS OS_LOSS_USD,
os_lae_usd AS OS_LOSS_EXP_USD,
rpt_ibnr_usd AS RPRT_IBNR_USD,
tax_on_prem_usd AS PREM_TAX_USD,
unearned_prem_usd AS UNERND_PREM_USD,
settl_bal_usd AS STLMT_BAL_USD
,mv.lob
,mv.lob_cd


FROM SRC_TIRS_DB.dbo.EDW_ACCTS_MasterView mv
LEFT JOIN SRC_TIRS_DB.dbo.trty_master cedtrty ON mv.ceded_trty_key = cedtrty.trty_key






