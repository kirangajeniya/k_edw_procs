
CREATE VIEW V_AT_TIRS_Ceded_Commission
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
	IIF(H.l01 = 'ASC', 'OTHERS', '') AS GD8,
	H.RPTCURR1_CD,
	H.RPTCURR2_CD,
	H.RPTCURR1,
	H.RPTCURR2,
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
		END AS T8_CODE,
	H.T7_CODE AS SunBranchCode,
	CASE 
		WHEN H.InsurerCode IN ('LSS', 'LSL')
			THEN 1
		ELSE 0
		END AS Lloydsflag,
	H.rpt_ofc_nm AS [Description],
	'R' AS Anal_T1,
	ISNULL(aslob.aslobcode, '') AS ASLOB,
	H.AdjustmentType,
	icp.premiumICP,
	SUM(ISNULL(SUMMABLE_CEDED_Commission, 0) + ISNULL(H.SUMMABLE_CEDED_Provisional_Commission, 0) + ISNULL(SUMMABLE_CEDED_Sliding_Scale_Commission, 0) + ISNULL(H.SUMMABLE_CEDED_Deferred_Commission, 0)) AS Ceded_Commission_OC,
	SUM(ISNULL(SUMMABLE_CEDED_Commission_USD, 0) + ISNULL(H.SUMMABLE_CEDED_Provisional_Commission_USD, 0) + ISNULL(SUMMABLE_CEDED_Sliding_Scale_Commission_USD, 0) + ISNULL(SUMMABLE_CEDED_Deferred_Commission_USD, 0)) AS Ceded_Commission_USD,
	CONVERT(VARCHAR(4), Year(REG_DATE)) + '0' + CONVERT(VARCHAR(2), RIGHT('0' + CONVERT(VARCHAR(2), Month(REG_DATE)), 2)) AS Period
FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING_PART H
LEFT JOIN EDW_PREPROD.dbo.MAP_CONTRACT_EDW M ON H.contracT_NBR = M.contract_NBR
	AND M.cntrct_Sec = '$NOOID'
LEFT JOIN (
	SELECT DISTINCT TIRS_CURRENCY_CODE,
		K1CURRENCY_CODE
	FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
	) R ON H.TIRS_ORIG_CURR_CD = R.TIRS_CURRENCY_CODE
LEFT JOIN DM_DataStandard.SunGL.ASLOBMap aslob ON H.Aslob = aslob.edwASLOBCode COLLATE SQL_Latin1_General_CP1_CI_AS
LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON H.RPT_OFC_NM = L.rpt_ofc_nm
	AND H.Source = 'TIRS'
OUTER APPLY GET_TIRS_ICP(IIF(H.source = 'openbox', 'AWAL', L.insurercode), H.RPT_OFC_NM, H.UNDERWRITING_YEAR, H.ICP_CEDED_FLG) ICP
WHERE 1 = 1
--and SOURCE = 'TIRS' 
--AND H.InsurerCode='AUR'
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
	H.rpt_ofc_nm,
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
HAVING SUM(ISNULL(H.SUMMABLE_CEDED_Provisional_Commission, 0) + ISNULL(SUMMABLE_CEDED_Commission, 0) + ISNULL(SUMMABLE_CEDED_Sliding_Scale_Commission, 0) + ISNULL(H.SUMMABLE_CEDED_Deferred_Commission, 0)) <> 0


