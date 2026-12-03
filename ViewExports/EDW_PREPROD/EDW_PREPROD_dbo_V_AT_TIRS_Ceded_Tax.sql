
CREATE VIEW V_AT_TIRS_Ceded_Tax
AS
SELECT H.CONTRACT_NBR,
	H.L01,
	H.L02,
	H.L03,
	H.L04,
	H.L05,
	H.L06,
	H.L07,
	H.L08,
	H.L09,
	H.L10,
	H.MBU,
	H.GD1,
	IIF(H.InsurerCode = 'ASP', 'OTHERS', '') AS GD8,
	H.RPTCURR1_CD,
	H.RPTCURR2_CD,
	H.RPTCURR1,
	H.RPTCURR2,
	H.insurercode,
	H.reg_date,
	H.UNDERWRITING_YEAR,
	R.K1CURRENCY_CODE,
	H.FINANCIAL_LOB,
	CASE 
		WHEN H.InsurerCode IN ('LSS', 'LSL')
			THEN 1
		ELSE 0
		END AS Lloydsflag,
	H.T9_CODE,
	CASE 
		WHEN H.insurercode IN ('LSL', 'AUR', 'ARL')
			THEN ''
		WHEN H.insurercode = 'LSS'
			AND T8_CODE = 'OFSG'
			THEN 'OFGTF'
		WHEN H.insurercode = 'ALB'
			AND T8_CODE = 'SGTF'
			THEN 'MYTF'
		WHEN H.insurercode = 'ALB'
			AND T8_CODE = 'OFSG'
			THEN 'OFGTF'
		WHEN H.insurercode = 'ASP'
			AND T8_CODE = 'OFSG'
			THEN 'OFGTF'
		WHEN T8_CODE = 'Uncoded'
			THEN ''
		ELSE ISNULL(T8_CODE, '')
		END AS T8_CODE,
	H.T7_CODE AS SunBranchCode,
	H.RPT_OFC_NM AS [Description],
	icp.premiumICP,
	'R' AS Anal_T1,
	ISNULL(aslob.aslobcode, '') AS ASLOB,
	H.AdjustmentType,
	SUM((ISNULL(SUMMABLE_CEDED_tax_on_prem_USD, 0) + ISNULL(H.SUMMABLE_CEDED_Tax_refund_USD, 0) + ISNULL(H.SUMMABLE_CEDED_tax_nonrefund_USD, 0))) AS Ceded_Tax_USD,
	SUM((ISNULL(SUMMABLE_CEDED_tax_on_prem, 0) + ISNULL(H.SUMMABLE_CEDED_Tax_refund, 0) + ISNULL(H.SUMMABLE_CEDED_tax_nonrefund, 0))) AS Ceded_Tax_OC,
	CONVERT(VARCHAR(4), Year(REG_DATE)) + '0' + CONVERT(VARCHAR(2), RIGHT('0' + CONVERT(VARCHAR(2), Month(REG_DATE)), 2)) AS Period
FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING_PART H
LEFT JOIN (
	SELECT DISTINCT TIRS_CURRENCY_CODE,
		K1CURRENCY_CODE
	FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
	) R ON H.TIRS_ORIG_CURR_CD = R.TIRS_CURRENCY_CODE
LEFT JOIN DM_DataStandard.SunGL.ASLOBMap aslob ON H.Aslob = aslob.edwASLOBCode COLLATE SQL_Latin1_General_CP1_CI_AS
LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON H.RPT_OFC_NM = L.rpt_ofc_nm	AND H.Source = 'TIRS'
OUTER APPLY GET_TIRS_ICP(IIF(source = 'openbox', 'AWAL', L.insurercode), H.RPT_OFC_NM, H.UNDERWRITING_YEAR, H.ICP_CEDED_FLG) ICP
WHERE 1 = 1
GROUP BY H.CONTRACT_NBR,
	H.L01,
	H.L02,
	H.L03,
	H.L04,
	H.L05,
	H.L06,
	H.L07,
	H.L08,
	H.L09,
	H.L10,
	H.MBU,
	H.GD1,
	H.RPTCURR1_CD,
	H.RPTCURR2_CD,
	H.RPTCURR1,
	H.RPTCURR2,
	H.RPT_OFC_NM,
	H.AdjustmentType,
	H.insurercode,
	H.reg_date,
	H.UNDERWRITING_YEAR,
	R.K1CURRENCY_CODE,
	H.FINANCIAL_LOB,
	H.T9_CODE,
	CASE 
		WHEN H.insurercode IN ('LSL', 'AUR', 'ARL')
			THEN ''
		WHEN H.insurercode = 'LSS'
			AND T8_CODE = 'OFSG'
			THEN 'OFGTF'
		WHEN H.insurercode = 'ALB'
			AND T8_CODE = 'SGTF'
			THEN 'MYTF'
		WHEN H.insurercode = 'ALB'
			AND T8_CODE = 'OFSG'
			THEN 'OFGTF'
		WHEN H.insurercode = 'ASP'
			AND T8_CODE = 'OFSG'
			THEN 'OFGTF'
		WHEN T8_CODE = 'Uncoded'
			THEN ''
		ELSE ISNULL(T8_CODE, '')
		END,
	H.T7_CODE,
	ISNULL(aslob.aslobcode, ''),
	icp.premiumICP
HAVING SUM(ISNULL(SUMMABLE_CEDED_tax_on_prem_USD, 0) + ISNULL(H.SUMMABLE_CEDED_Tax_refund_USD, 0) + ISNULL(H.SUMMABLE_CEDED_tax_nonrefund, 0)) <> 0


