



CREATE VIEW [SSIS].[vw_LKP_TIRS_UW_ContractSection_ProfitComm]

AS

SELECT
und_yr,
trty_no,
section_no,
COMM_PCT,
MGMT_BASE,
MGMT_EXP_AFTR,
PROFIT_COMM_ADJ_FNL_DT,
PROFIT_COMM_ADJ_FREQ,
PROFIT_COMM_ADJ_FRST_DT,
PROFIT_COMM_TYP
FROM
(
SELECT
und_yr,
trty_no,
section_no,
ROW_NUMBER() OVER(PARTITION BY trty_no,und_yr,section_no ORDER BY trty_key DESC,section_key DESC) AS ROW_NUM, ---largest trty_no, lowest section_no---max trty_key--can also use acq_key
CONVERT(VARCHAR,pft_comm1_pct) AS COMM_PCT,
CONVERT(VARCHAR,mgt_xpns1_base_cd) AS MGMT_BASE,
CONVERT(VARCHAR,mgt_xpns1_pct) AS MGMT_EXP_AFTR,
CONVERT(VARCHAR,pft_final_adj_dt,101) AS PROFIT_COMM_ADJ_FNL_DT,
CONVERT(VARCHAR,pft_adj_freq_cd) AS PROFIT_COMM_ADJ_FREQ,
CONVERT(VARCHAR,pft_first_adj_dt,101) AS PROFIT_COMM_ADJ_FRST_DT,
CONVERT(VARCHAR,pft_comm_type_flg) AS PROFIT_COMM_TYP
FROM SRC_TIRS_DB.dbo.EDW_UW_ProfitCommission
)v
WHERE ROW_NUM=1

UNION

SELECT
'1900' AS und_yr,
-9999 AS trty_no,
-9999 AS section_no,
'Uncoded' AS COMM_PCT,
'Uncoded' AS MGMT_BASE,
'Uncoded' AS MGMT_EXP_AFTR,
'01/01/1900' AS PROFIT_COMM_ADJ_FNL_DT,
'Uncoded' AS PROFIT_COMM_ADJ_FREQ,
'01/01/1900' AS PROFIT_COMM_ADJ_FRST_DT,
'Uncoded' AS PROFIT_COMM_TYP





