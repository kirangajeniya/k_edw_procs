
CREATE VIEW V_AT_TIRS_Ceded_CASH
AS
SELECT W.contract_NBR,
	W.L01,
	W.L02,
	W.L03,
	W.L04,
	W.L05,
	W.L06,
	W.L07,
	W.L08,
	W.L09,
	W.L10,
	W.MBU,
	W.GD1,
	IIF(W.l01 = 'ASC', 'OTHERS', '') AS GD8,
	W.RPTCURR1_CD,
	W.RPTCURR2_CD,
	W.RPTCURR1,
	W.RPTCURR2,
	W.Bank_RPTCURR1,
	W.Bank_RPTCURR2,
	W.reg_date,
	V6.V6_AccountCode AS [account_number],
	-- [account_number], 
	ISNULL(desc_txt, '') AS desc_txt,
	W.rpt_ofc_nm,
	W.Insurercode,
	W.[Orig_Currency_Code],
	W.[Bank_Currency_Code],
	COALESCE(W.und_yr, '') AS Anal_t0,
	COALESCE(BM.BranchCode, '') AS SunBranchCode,
	CASE 
		WHEN W.insurercode IN ('LSL', 'AUR', 'ARL')
			THEN ''
		WHEN W.insurercode = 'LSS'
			AND SIF_OIF = 'OFSG'
			THEN 'OFGTF'
		WHEN W.insurercode = 'ALB'
			AND SIF_OIF = 'SGTF'
			THEN 'MYTF'
		WHEN W.insurercode = 'ALB'
			AND SIF_OIF = 'OFSG'
			THEN 'OFGTF'
		WHEN W.insurercode = 'ASP'
			AND SIF_OIF = 'OFSG'
			THEN 'OFGTF'
		WHEN SIF_OIF = 'Uncoded'
			THEN ''
		ELSE isnull(SIF_OIF, '')
		END AS T8_CODE,
	COALESCE(M.t9_code, '') AS t9_code,
	SUM([Ceded_orig_applied_amt]) AS Ceded_AMT_ORIG_CURR,
	SUM([Ceded_bank_applied_amt]) AS Ceded_AMT_BANK_CURR,
	SUM([Ceded_applied_amt_USD]) AS Ceded_AMT_USD,
	Convert(VARCHAR(4), Year(reg_date)) + '0' + Convert(VARCHAR(2), RIGHT('0' + Convert(VARCHAR(2), Month(reg_date)), 2)) AS Period,
	W.rpt_ofc_nm AS [Description],
	'R' AS Anal_T1,
	ICP.premiumICP
FROM EDW_PREPROD.dbo.RS_TIRS_PAYMENTS_PART W
LEFT JOIN EDW_PREPROD.dbo.map_contract_EDW M ON M.contract_NBR = W.contract_NBR
	AND M.cntrct_Sec = '$NOOID'
LEFT JOIN EDW_Staging.dbo.TIRS_BranchCodeMapping BM ON BM.rpt_ofc_nm = W.rpt_ofc_nm
LEFT JOIN Accounting.[dbo].[CASH_Accounts_Map_V6] V6 ON V6.V4_AccountCode COLLATE DATABASE_DEFAULT = [account_number] COLLATE DATABASE_DEFAULT
	AND ISNULL(v6.L_01_Entity, '') COLLATE DATABASE_DEFAULT = IIF(V6.L_01_Entity IS NOT NULL, W.L01, '') COLLATE DATABASE_DEFAULT
LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON W.RPT_OFC_NM = L.rpt_ofc_nm
OUTER APPLY GET_TIRS_ICP(L.insurercode, W.rpt_ofc_nm, M.UNDERWRITING_YEAR, M.ICPFLAG) ICP
--WHERE W.Insurercode ='AUR'
GROUP BY W.contract_NBR,
	W.L01,
	W.L02,
	W.L03,
	W.L04,
	W.L05,
	W.L06,
	W.L07,
	W.L08,
	W.L09,
	W.L10,
	W.MBU,
	W.GD1,
	W.RPTCURR1_CD,
	W.RPTCURR2_CD,
	W.RPTCURR1,
	W.RPTCURR2,
	W.Bank_RPTCURR1,
	W.Bank_RPTCURR2,
	W.reg_date,
	V6.V6_AccountCode,
	W.Insurercode,
	W.[Orig_Currency_Code],
	W.[Bank_Currency_Code],
	W.rpt_ofc_nm,
	W.desc_txt,
	SIF_OIF,
	W.und_yr,
	Bm.BranchCode,
	M.t9_code,
	ICP.premiumICP
HAVING SUM([Ceded_orig_applied_amt]) <> 0
	OR SUM([Ceded_applied_amt_USD]) <> 0
	OR SUM([Ceded_bank_applied_amt]) <> 0
