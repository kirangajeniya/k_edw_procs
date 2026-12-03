


CREATE VIEW [SSIS].[vw_LKP_TIRS_UW_ContractSection_04Acct]

AS

SELECT
trty_no,
und_yr,
section_no,
ANN_RPTD_LOSS_RES,
CNFRM_DAYS,
DPST_PREM,
GRSS_UP_PREM_PCT,
LMT_CURR_CD,
MIN_PREM,
NBR_INSTL,
PREM_WRRNT_DAYS,
REM_DAYS,
RPRT_DAYS,
RPRT_FREQ_CD,
RPRT_FREQ_TXT,
SUB_PREM_TYPE

FROM


(

SELECT
trty_no,
und_yr,
section_no,
ROW_NUMBER() OVER(PARTITION BY trty_no,und_yr,section_no ORDER BY trty_key DESC,section_key DESC) AS ROW_NUM,---lowest section_no
CONVERT(VARCHAR,annl_loss_rsrv_flg) AS ANN_RPTD_LOSS_RES,
CONVERT(VARCHAR,confirm_days) AS CNFRM_DAYS,
CONVERT(VARCHAR,deposit_prem_amt) AS DPST_PREM,
CONVERT(VARCHAR,gross_up_prem_pct) AS GRSS_UP_PREM_PCT,
CONVERT(VARCHAR,curr_cd_limit) AS LMT_CURR_CD,
CONVERT(VARCHAR,flat_min_prem_amt) AS MIN_PREM,
CONVERT(VARCHAR,num_of_installs) AS NBR_INSTL,
CONVERT(VARCHAR,premium_warranty) AS PREM_WRRNT_DAYS,
CONVERT(VARCHAR,remit_days) AS REM_DAYS,
CONVERT(VARCHAR,report_days) AS RPRT_DAYS,
CONVERT(VARCHAR,deposit_freq_cd) AS RPRT_FREQ_CD,
CONVERT(VARCHAR,deposit_freq_text) AS RPRT_FREQ_TXT,
CONVERT(VARCHAR,subject_premium_text) AS SUB_PREM_TYPE
FROM SRC_TIRS_DB.dbo.EDW_UW_04Acct(nolock)
)v
WHERE ROW_NUM=1


UNION

SELECT 
-9999 AS trty_no,
'1900' AS und_yr,
-9999 AS section_no,
'Uncoded' AS ANN_RPTD_LOSS_RES,
' Uncoded' AS CNFRM_DAYS,
' Uncoded' AS DPST_PREM,
'0' AS GRSS_UP_PREM_PCT,
'Uncoded' AS LMT_CURR_CD,
'Uncoded' AS MIN_PREM,
'Uncoded' AS NBR_INSTL,
'Uncoded' AS PREM_WRRNT_DAYS,
'Uncoded' AS REM_DAYS,
'Uncoded' AS RPRT_DAYS,
'-9999' AS RPRT_FREQ_CD,
'Uncoded' AS RPRT_FREQ_TXT,
'Uncoded' AS SUB_PREM_TYPE

















