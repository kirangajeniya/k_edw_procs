-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_RI


CREATE PROC [dbo].sp_IBNR_QuarterlyAllocation_RI @Period VARCHAR(7), -- Expects format of 'YYYY0MM' as input
	@LloydsFlag BIT, -- Expects 0 for non lloyds and 1 for lloyds
	@TableOption VARCHAR(50), -- CAT, Non CAT
	@AdhocAllocationFlag SMALLINT = 0 -- 0 handles 2 as well which are forced allocations during the quarter close
AS
BEGIN
	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_RI
	**
	**		Date:		Author:						Description:
	**		----------	------------				------------------------------
	**		01/10/2014	Gray Eastaugh				Initial verstion
	**		2018-11-19	Maxwell Hill				US 2018 Zero ICP
	        2020-06-21	Sekhar Mandava				IBNR_History_RI_Quarter_Change to look back 6 months insted of 3
	******************************************************************************/
	--DECLARE @PERIOD VARCHAR(10) ='2013006'
	--DECLARE @LloydsFlag bit =0
	--DECLARE @TableOption VARCHAR(50) = 'CAT'
	DECLARE @Reg_Date SMALLDATETIME = CAST(LEFT(@Period, 4) AS VARCHAR(4)) + '-' + CAST(RIGHT(@Period, 2) AS VARCHAR(2)) + '-01'

	IF @TableOption = 'NON CAT'
	BEGIN
		DELETE
		FROM IBNR.dbo.IBNR_History_RI_Detail
		WHERE SunPeriod = @Period
			AND CatCode = ''
			AND lloydsflag = @LloydsFlag
			AND ISNULL(AdhocAllocationFlag, 0) IN (@AdhocAllocationFlag, IIF(@AdhocAllocationFlag = 0, 2, - 9999)) --also include forced adhoc;
	END

	IF @TableOption = 'CAT'
	BEGIN
		DELETE
		FROM IBNR.dbo.IBNR_History_RI_Detail
		WHERE SunPeriod = @Period
			AND CatCode <> ''
			AND lloydsflag = @LloydsFlag
			AND ISNULL(AdhocAllocationFlag, 0) IN (@AdhocAllocationFlag, IIF(@AdhocAllocationFlag = 0, 2, - 9999)) --also include forced adhoc;
	END;

	WITH Mapping
	AS (
		SELECT DISTINCT
			--[RPT_OFF_NAME] as ReportingOffice
			--,DIV_NAME
			--,DEPT_NAME
			--,SUB_DEPT_NAME
			CONTRACT_NBR
			--,isnull(actuarialLOB,'Uncoded') as actuariallob
			--,isnull(FINANCIAL_LOB,'Uncoded') as Sun_T2_Code
			--,isnull(InsurerCode,'Uncoded') as TransactionInsurerCode
			--,isnull(nullif(SunBranchCode,''),'Uncoded')  as TransactionBranchCode
			--,premiumICP
			--,lossICP
			,
			ISNULL(SIF_OIF, 'Uncoded') AS OnShoreFlag
		--,T9_CODE as T9_PropCasualtyFlag
		--,lloydsflag
		FROM EDW_PREPROD.dbo.MAP_CONTRACT_EDW
		WHERE DIV_NAME <> 'Not classified at this level'
		),
	EarningsQRY
	AS (
		SELECT RB.ActuarialLob,
			RB.ContractNumber,
			RB.TransactionInsurerCode,
			RB.TransactionBranchCode,
			RB.TIRS_ORIG_CURR_CD,
			RB.Sun_T2_Code,
			RB.AccidentYear,
			RB.YearOfAccount,
			RB.TransactionICP,
			RB.TransactionASLOB,
			RB.OnShoreFlag,
			RB.T9_PropCasualtyFlag,
			RB.ReportingOffice,
			RB.lloydsflag,
			RB.lob_name,
			RB.PolicySource,
			RB.solvency_II_regulatory_key,
			Rb.MBU,
			L01,
			L02,
			L03,
			L04,
			L05,
			L06,
			L07,
			L08,
			L09,
			L10,
			GD1,
			RPTCURR1_CD,
			RPTCURR2_CD,
			SUM(WrittenPremUSD) AS WrittenPremUSD,
			SUM(WrittenCededPremUSD) AS WrittenCededPremUSD,
			SUM(UeprUSD) AS UeprUSD,
			SUM(UeprCededUSD) AS UeprCededUSD,
			SUM(EarnedPremUSD) AS EarnedPremUSD,
			SUM(EarnedCededPremUSD) AS EarnedCededPremUSD,
			SUM(WrittenPremOrig) AS WrittenPremOrig,
			SUM(WrittenCededPremOrig) AS WrittenCededPremOrig,
			SUM(UeprOrig) AS UeprOrig,
			SUM(UeprCededOrig) AS UeprCededOrig,
			SUM(EarnedPremOrig) AS EarnedPremOrig,
			SUM(EarnedCededPremOrig) AS EarnedCededPremOrig,
			SUM(NoClaimRebatePremCreditUSD) AS NoClaimRebatePremCreditUSD,
			SUM(NoClaimRebatePremCreditCededUS) AS NoClaimRebatePremCreditCededUS,
			SUM(NoClaimRebatePremCreditOrig) AS NoClaimRebatePremCreditOrig,
			SUM(NoClaimRebatePremCreditCededOrig) AS NoClaimRebatePremCreditCededOrig
		FROM (
			/*
				For US companies 2018 and post, we need to apply 0% ICP for premium but not for earnings
				Rather than break the grain of rs_tirs_underwriting and separate out premium and earnings we can load each individually.
				Fixing rs_tirs_underwriting is a whole project unto itself to be tackled ASAP
				*/
			SELECT RB.ActuarialLob,
				RB.CONTRACT_NBR AS ContractNumber,
				RB.InsurerCode AS TransactionInsurerCode,
				RB.T7_CODE AS TransactionBranchCode,
				RB.TIRS_ORIG_CURR_CD,
				RB.FINANCIAL_LOB AS Sun_T2_Code,
				cast(YEAR(ISNULL(rb.topside_reg_date, rb.reg_date)) AS VARCHAR(4)) AS AccidentYear,
				RB.UNDERWRITING_YEAR AS YearOfAccount,
				CASE 
					WHEN Year(RB.reg_date) >= 2018
						AND RB.RPT_OFC_NM IN ('Miami', 'Miami Lloyds Coverholder', 'NY Fac', 'NY Treaty')
						THEN CONVERT(NUMERIC(18, 4), 0)
						WHEN Year(RB.UNDERWRITING_YEAR) >=2025 AND RB.RPT_OFC_NM IN ('Swiss Operating Co.') AND RB.MBU= 'SWC' AND RB.L01= 'SOC' AND RB.L03 <> 'RPR0203' THEN CONVERT(NUMERIC(18,4), 0)
							ELSE ISNULL(ICP.PremiumICP, 0.0)
					END AS TransactionICP,
				Aslob AS TransactionASLOB,
				OnShoreFlag,
				RB.T9_CODE AS T9_PropCasualtyFlag,
				rb.RPT_OFC_NM AS ReportingOffice,
				IIF(RB.InsurerCode IN ('LSL', 'LSS'), 1, 0) AS lloydsflag,
				lob_name,
				RB.Source AS PolicySource,
				RB.solvency_II_regulatory_key,
				Rb.MBU,
				L01,
				L02,
				L03,
				cast(YEAR(ISNULL(rb.topside_reg_date, rb.reg_date)) AS VARCHAR(4)) AS l04,
				L05,
				L06,
				L07,
				L08,
				L09,
				L10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				ISNULL(Summable_WRTN_PREM_ALL_DOC_TYPES_USD, 0) - ISNULL(Summable_WRTN_PREM_Reinstatement_Premium_USD, 0) - ISNULL(SUMMABLE_NO_CLM_RBT_USD, 0) AS WrittenPremUSD,
				ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD, 0) - ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium_USD, 0) AS WrittenCededPremUSD,
				CONVERT(NUMERIC(18, 4), 0) AS UeprUSD,
				CONVERT(NUMERIC(18, 4), 0) AS UeprCededUSD,
				CONVERT(NUMERIC(18, 4), 0) AS EarnedPremUSD,
				CONVERT(NUMERIC(18, 4), 0) AS EarnedCededPremUSD,
				ISNULL(RB.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES, 0) - ISNULL(Summable_WRTN_PREM_Reinstatement_Premium, 0) - ISNULL(SUMMABLE_NO_CLM_RBT, 0) AS WrittenPremOrig,
				ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES, 0) - ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium, 0) AS WrittenCededPremOrig,
				CONVERT(NUMERIC(18, 4), 0) AS UeprOrig,
				CONVERT(NUMERIC(18, 4), 0) AS UeprCededOrig,
				CONVERT(NUMERIC(18, 4), 0) AS EarnedPremOrig,
				CONVERT(NUMERIC(18, 4), 0) AS EarnedCededPremOrig,
				ISNULL(SUMMABLE_NO_CLM_RBT_USD, 0) AS NoClaimRebatePremCreditUSD,
				ISNULL(SUMMABLE_Ceded_NO_CLM_RBT_USD, 0) AS NoClaimRebatePremCreditCededUS,
				ISNULL(SUMMABLE_NO_CLM_RBT, 0) AS NoClaimRebatePremCreditOrig,
				ISNULL(SUMMABLE_Ceded_NO_CLM_RBT, 0) AS NoClaimRebatePremCreditCededOrig
			FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING RB
			LEFT JOIN mapping M ON RB.CONTRACT_NBR = M.CONTRACT_NBR
			LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON RB.RPT_OFC_NM = L.rpt_ofc_nm
				AND RB.Source = 'TIRS'
			OUTER APPLY EDW_PREPROD..GET_TIRS_ICP(IIF(RB.source = 'openbox', 'AWAL', L.insurercode), RB.RPT_OFC_NM, RB.UNDERWRITING_YEAR, RB.ICP_CEDED_FLG /*,rb.reg_date*/) ICP
			WHERE reg_date <= @Reg_Date
				AND NOT RB.[RPT_OFC_NM] = 'FIRV'
			
			UNION ALL
			
			SELECT RB.ActuarialLob,
				RB.CONTRACT_NBR AS ContractNumber,
				RB.InsurerCode AS TransactionInsurerCode,
				RB.T7_CODE AS TransactionBranchCode,
				RB.TIRS_ORIG_CURR_CD,
				RB.FINANCIAL_LOB AS Sun_T2_Code,
				cast(YEAR(ISNULL(rb.topside_reg_date, rb.reg_date)) AS VARCHAR(4)) AS AccidentYear,
				RB.UNDERWRITING_YEAR AS YearOfAccount,
				CASE WHEN Year(RB.UNDERWRITING_YEAR) >=2025 AND RB.RPT_OFC_NM IN ('Swiss Operating Co.') AND RB.MBU= 'SWC' AND RB.L01= 'SOC' AND RB.L03 <> 'RPR0203' THEN CONVERT(NUMERIC(18,4), 0)
							else isnull(icp.premiumICP,0.0) END AS TransactionICP,
				Aslob AS TransactionASLOB,
				OnShoreFlag,
				RB.T9_CODE AS T9_PropCasualtyFlag,
				rb.RPT_OFC_NM AS ReportingOffice,
				IIF(RB.InsurerCode IN ('LSL', 'LSS'), 1, 0) AS lloydsflag,
				lob_name,
				RB.Source AS PolicySource,
				RB.solvency_II_regulatory_key,
				Rb.MBU,
				L01,
				L02,
				L03,
				cast(YEAR(ISNULL(rb.topside_reg_date, rb.reg_date)) AS VARCHAR(4)) AS l04,
				L05,
				L06,
				L07,
				L08,
				L09,
				L10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				CONVERT(NUMERIC(18, 4), 0) AS WrittenPremUSD,
				CONVERT(NUMERIC(18, 4), 0) AS WrittenCededPremUSD,
				ISNULL(SUMMABLE_UEPR_USD, 0) AS UeprUSD,
				ISNULL(SUMMABLE_CEDED_UEPR_USD, 0) AS UeprCededUSD,
				ISNULL(Summable_WRTN_PREM_ALL_DOC_TYPES_USD, 0) - ISNULL(Summable_WRTN_PREM_Reinstatement_Premium_USD, 0) - ISNULL(SUMMABLE_UEPR_USD, 0) - ISNULL(SUMMABLE_NO_CLM_RBT_USD, 0) AS EarnedPremUSD,
				ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD, 0) - ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium_USD, 0) - ISNULL(SUMMABLE_CEDED_UEPR_USD, 0) - ISNULL(SUMMABLE_CEDED_NO_CLM_RBT_USD, 0) AS EarnedCededPremUSD,
				CONVERT(NUMERIC(18, 4), 0) AS WrittenPremOrig,
				CONVERT(NUMERIC(18, 4), 0) AS WrittenCededPremOrig,
				ISNULL(SUMMABLE_UEPR, 0) AS UeprOrig,
				ISNULL(SUMMABLE_CEDED_UEPR, 0) AS UeprCededOrig,
				ISNULL(Summable_WRTN_PREM_ALL_DOC_TYPES, 0) - ISNULL(Summable_WRTN_PREM_Reinstatement_Premium, 0) - ISNULL(SUMMABLE_UEPR, 0) - ISNULL(SUMMABLE_NO_CLM_RBT, 0) AS EarnedPremOrig,
				ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES, 0) - ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium, 0) - ISNULL(SUMMABLE_CEDED_UEPR, 0) - ISNULL(SUMMABLE_CEDED_NO_CLM_RBT, 0) AS EarnedCededPremOrig,
				CONVERT(NUMERIC(18, 4), 0) AS NoClaimRebatePremCreditUSD,
				CONVERT(NUMERIC(18, 4), 0) AS NoClaimRebatePremCreditCededUS,
				CONVERT(NUMERIC(18, 4), 0) AS NoClaimRebatePremCreditOrig,
				CONVERT(NUMERIC(18, 4), 0) AS NoClaimRebatePremCreditCededOrig
			FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING RB
			LEFT JOIN mapping M ON RB.CONTRACT_NBR = M.CONTRACT_NBR
			LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON RB.RPT_OFC_NM = L.rpt_ofc_nm
				AND RB.Source = 'TIRS'
			OUTER APPLY EDW_PREPROD..GET_TIRS_ICP(IIF(RB.source = 'openbox', 'AWAL', L.insurercode), RB.RPT_OFC_NM, RB.UNDERWRITING_YEAR, RB.ICP_CEDED_FLG /*,rb.reg_date*/) ICP
			WHERE reg_date <= @Reg_Date
				AND NOT RB.[RPT_OFC_NM] = 'FIRV'
			) RB
		GROUP BY RB.ActuarialLob,
			RB.ContractNumber,
			RB.TransactionInsurerCode,
			RB.TransactionBranchCode,
			RB.TIRS_ORIG_CURR_CD,
			RB.Sun_T2_Code,
			RB.AccidentYear,
			RB.YearOfAccount,
			RB.TransactionICP,
			RB.TransactionASLOB,
			RB.OnShoreFlag,
			RB.T9_PropCasualtyFlag,
			RB.ReportingOffice,
			RB.lloydsflag,
			RB.lob_name,
			RB.PolicySource,
			RB.solvency_II_regulatory_key,
			Rb.MBU,
			L01,
			L02,
			L03,
			L04,
			L05,
			L06,
			L07,
			L08,
			L09,
			L10,
			GD1,
			RPTCURR1_CD,
			RPTCURR2_CD
		HAVING SUM(EarnedPremUSD) <> 0
			OR SUM(EarnedCededPremUSD) <> 0
		),
	PremRebateQRY
	AS (
		SELECT RC.ActuarialLob,
			RC.CONTRACT_NBR AS ContractNumber,
			RC.InsurerCode AS TransactionInsurerCode,
			RC.T7_CODE AS TransactionBranchCode,
			RC.TIRS_ORIG_CURR_CD,
			RC.FINANCIAL_LOB AS Sun_T2_Code,
			RC.AccidentYear,
			RC.UNDERWRITING_YEAR AS YearOfAccount,
			CASE WHEN Year(RC.UNDERWRITING_YEAR) >=2025 AND RC.RPT_OFC_NM IN ('Swiss Operating Co.') AND RC.MBU= 'SWC' AND RC.L01= 'SOC' AND RC.L03 <> 'RPR0203' THEN CONVERT(NUMERIC(18,4), 0) 
			ELSE ISNULL(icp.lossicp,0.0) END  AS TransactionICP,
			Aslob TransactionASLOB,
			OnShoreFlag,
			rc.T9_CODE AS T9_PropCasualtyFlag,
			rc.RPT_OFC_NM AS ReportingOffice,
			IIF(RC.InsurerCode IN ('LSL', 'LSS'), 1, 0) AS lloydsflag,
			lob_name,
			RC.Source AS PolicySource,
			RC.solvency_II_regulatory_key,
			RC.MBU,
			L01,
			L02,
			L03,
			L04,
			L05,
			L06,
			L07,
			L08,
			L09,
			L10,
			GD1,
			RPTCURR1_CD,
			RPTCURR2_CD,
			--SUM(ISNULL(SUMMABLE_NO_CLM_RBT_USD,0)) as NoClaimRebatePremCreditUSD,
			--SUM(ISNULL(SUMMABLE_Ceded_NO_CLM_RBT_USD,0)) as NoClaimRebatePremCreditCededUSD,
			SUM(ISNULL(RC.SUMMABLE_LOSS_PAID_USD, 0) + isnull(SUMMABLE_CASH_LOSS_ADV_AMT_USD, 0) - isnull(SUMMABLE_CASH_LOSS_REFUND_USD, 0)) AS SUMMABLE_LOSS_PAID_USD,
			SUM(ISNULL(RC.SUMMABLE_LAE_USD, 0)) AS SUMMABLE_LAE_USD,
			SUM(ISNULL(RC.SUMMABLE_OS_LOSS_USD, 0)) AS SUMMABLE_OS_LOSS_USD,
			SUM(ISNULL(RC.SUMMABLE_OS_LOSS_EXP_USD, 0)) AS SUMMABLE_OS_LOSS_EXP_USD,
			--SUM(ISNULL(SUMMABLE_NO_CLM_RBT,0)) as NoClaimRebatePremCreditOrig,
			--SUM(ISNULL(SUMMABLE_Ceded_NO_CLM_RBT,0)) as NoClaimRebatePremCreditCededOrig,
			SUM(ISNULL(RC.Summable_LOSS_PAID, 0) + isnull(RC.SUMMABLE_CASH_LOSS_ADV_AMT, 0) - isnull(RC.SUMMABLE_CASH_LOSS_REFUND, 0)) AS SUMMABLE_LOSS_PAID_Orig,
			SUM(ISNULL(RC.SUMMABLE_LAE, 0)) AS SUMMABLE_LAE_Orig,
			SUM(ISNULL(RC.SUMMABLE_OS_LOSS, 0)) AS SUMMABLE_OS_LOSS_Orig,
			SUM(ISNULL(RC.SUMMABLE_OS_LOSS_EXP, 0)) AS SUMMABLE_OS_LOSS_EXP_Orig
		FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS RC
		LEFT JOIN mapping M ON RC.CONTRACT_NBR = M.CONTRACT_NBR
		LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON RC.RPT_OFC_NM = L.rpt_ofc_nm
			AND RC.Source = 'TIRS'
		OUTER APPLY EDW_PREPROD..GET_TIRS_ICP(IIF(RC.source = 'openbox', 'AWAL', L.insurercode), RC.RPT_OFC_NM, RC.UNDERWRITING_YEAR, RC.ICP_CEDED_FLG /*,rc.reg_date*/) ICP
		WHERE reg_date <= @Reg_Date
			AND NOT RC.[RPT_OFC_NM] = 'FIRV'
		GROUP BY RC.ActuarialLob,
			RC.CONTRACT_NBR,
			RC.InsurerCode,
			RC.T7_CODE,
			RC.TIRS_ORIG_CURR_CD,
			RC.FINANCIAL_LOB,
			AccidentYear,
			RC.UNDERWRITING_YEAR, -- YearOfAccount,
			CASE WHEN Year(RC.UNDERWRITING_YEAR) >=2025 AND RC.RPT_OFC_NM IN ('Swiss Operating Co.') AND RC.MBU= 'SWC' AND RC.L01= 'SOC' AND RC.L03 <> 'RPR0203' THEN CONVERT(NUMERIC(18,4), 0) 
			ELSE ISNULL(icp.lossicp,0.0) END,
			Aslob,
			OnShoreFlag,
			rc.T9_CODE, -- Property or Casualty flag
			rc.RPT_OFC_NM,
			IIF(RC.InsurerCode IN ('LSL', 'LSS'), 1, 0),
			lob_name,
			RC.Source,
			RC.solvency_II_regulatory_key,
			RC.MBU,
			L01,
			L02,
			L03,
			L04,
			L05,
			L06,
			L07,
			L08,
			L09,
			L10,
			GD1,
			RPTCURR1_CD,
			RPTCURR2_CD
			--HAVING
			--	SUM(ISNULL(SUMMABLE_NO_CLM_RBT_USD,0)) <>0 or SUM(ISNULL(SUMMABLE_Ceded_NO_CLM_RBT_USD,0)) <>0
		),
	EarningMinusRebate
	AS (
		-- Merge the earned and claim data for final Quarterly Earned data
		SELECT @Period COLLATE DATABASE_DEFAULT AS SunPeriod,
			COALESCE(T1.ActuarialLob, T2.ActuarialLob) AS ActuarialLob,
			COALESCE(T1.ContractNumber, T2.ContractNumber) AS ContractNumber,
			COALESCE(T1.TransactionInsurerCode, T2.TransactionInsurerCode) AS TransactionInsurerCode,
			COALESCE(T1.TransactionBranchCode, T2.TransactionBranchCode) AS TransactionBranchCode,
			COALESCE(t1.TIRS_ORIG_CURR_CD, t2.TIRS_ORIG_CURR_CD) AS TIRS_ORIG_CURR_CD,
			COALESCE(T1.ReportingOffice, T2.ReportingOffice) AS ReportingOffice,
			COALESCE(T1.Sun_T2_Code, T2.Sun_T2_Code) AS Sun_T2_Code,
			COALESCE(T1.AccidentYear, T2.AccidentYear) AS AccidentYear,
			COALESCE(T1.YearOfAccount, T2.YearOfAccount) AS YearOfAccount,
			COALESCE(T1.TransactionICP, T2.TransactionICP) AS TransactionICP,
			COALESCE(T1.Transactionaslob, T2.Transactionaslob) AS TransactionASLOB,
			COALESCE(T1.OnShoreFlag, T2.OnShoreFlag) AS OnShoreFlag,
			COALESCE(T1.T9_PropCasualtyFlag, T2.T9_PropCasualtyFlag) AS T9_PropCasualtyFlag,
			COALESCE(T1.solvency_II_regulatory_key, t2.solvency_II_regulatory_key) AS sol2key,
			CAST('' AS VARCHAR(25)) AS CatCode,
			--	CAST (CASE WHEN COALESCE(T1.TransactionInsurerCode ,T2.TransactionInsurerCode )in ('LSL','LSS') then 1 else 0 END as BIT) as Lloydsflag,
			COALESCE(T1.lloydsflag, T2.lloydsflag) AS lloydsflag,
			COALESCE(t1.lob_name, t2.lob_name) AS lob_name,
			COALESCE(T1.PolicySource, T2.PolicySource) AS PolicySource,
			COALESCE(t1.MBU, t2.MBU) AS MBU,
			COALESCE(t1.L01, t2.L01) AS L01,
			COALESCE(t1.L02, t2.L02) AS L02,
			COALESCE(t1.L03, t2.L03) AS L03,
			COALESCE(t1.L04, t2.L04) AS L04,
			COALESCE(t1.L05, t2.L05) AS L05,
			COALESCE(t1.L06, t2.L06) AS L06,
			COALESCE(t1.L07, t2.L07) AS L07,
			COALESCE(t1.L08, t2.L08) AS L08,
			COALESCE(t1.L09, t2.L09) AS L09,
			COALESCE(t1.L10, t2.L10) AS L10,
			COALESCE(t1.GD1, t2.GD1) AS GD1,
			COALESCE(t1.RPTCURR1_CD, t2.RPTCURR1_CD) AS RPTCURR1_CD,
			COALESCE(t1.RPTCURR2_CD, t2.RPTCURR2_CD) AS RPTCURR2_CD,
			SUM(ISNULL(T1.WrittenPremUSD, 0)) AS WrittenPremUSD,
			SUM(ISNULL(T1.UeprUSD, 0)) AS UeprUSD,
			SUM(ISNULL(T1.EarnedPremUSD, 0) /*- ISNULL(T2.NoClaimRebatePremCreditUSD,0)*/) AS EarnedPremUSD,
			SUM(ISNULL(T1.WrittenCededPremUSD, 0)) AS WrittenCededPremUSD,
			SUM(ISNULL(T1.UeprCededUSD, 0)) AS UeprCededUSD,
			SUM(ISNULL(T1.EarnedCededPremUSD, 0) /*- ISNULL(T2.NoClaimRebatePremCreditCededUSD,0)*/) AS EarnedCededPremUSD,
			SUM(ISNULL(T1.NoClaimRebatePremCreditUSD, 0)) AS NoClaimRebatePremCreditUSD,
			CAST(NULL AS FLOAT) AS EarnGroupTotal,
			CAST(NULL AS FLOAT) AS EarnCededGroupTotal,
			CAST(NULL AS FLOAT) AS GrossIBNR,
			CAST(NULL AS FLOAT) AS CededIBNR,
			CAST(NULL AS FLOAT) AS GrossAllocationPercent,
			CAST(NULL AS FLOAT) AS CededAllocationPercent,
			CAST(NULL AS FLOAT) AS GrossIBNRGroupTotal,
			CAST(NULL AS FLOAT) AS CededIBNRGroupTotal,
			SUM(ISNULL(T1.WrittenPremOrig, 0)) AS WrittenPremOrig,
			SUM(ISNULL(T1.UeprOrig, 0)) AS UeprOrig,
			SUM(ISNULL(T1.EarnedPremOrig, 0) /*- ISNULL(T2.NoClaimRebatePremCreditOrig,0)*/) AS EarnedPremOrig,
			SUM(ISNULL(T1.WrittenCededPremOrig, 0)) AS WrittenCededPremOrig,
			SUM(ISNULL(T1.UeprCededOrig, 0)) AS UeprCededOrig,
			SUM(ISNULL(T1.EarnedCededPremOrig, 0) /*- ISNULL(T2.NoClaimRebatePremCreditCededOrig,0)*/) AS EarnedCededPremOrig,
			SUM(ISNULL(T1.NoClaimRebatePremCreditOrig, 0)) AS NoClaimRebatePremCreditOrig,
			SUM(ISNULL(T2.SUMMABLE_LOSS_PAID_USD, 0)) AS LossPaidUSD,
			SUM(ISNULL(T2.SUMMABLE_LAE_USD, 0)) AS LAEUSD,
			SUM(ISNULL(T2.SUMMABLE_OS_LOSS_USD, 0)) AS OSLOSSUSD,
			SUM(ISNULL(T2.SUMMABLE_OS_LOSS_EXP_USD, 0)) AS OSLOSSEXPUSD,
			SUM(ISNULL(T2.SUMMABLE_LOSS_PAID_Orig, 0)) AS LossPaidOrig,
			SUM(ISNULL(T2.SUMMABLE_LAE_Orig, 0)) AS LAEOrig,
			SUM(ISNULL(T2.SUMMABLE_OS_LOSS_Orig, 0)) AS OSLOSSOrig,
			SUM(ISNULL(T2.SUMMABLE_OS_LOSS_EXP_Orig, 0)) AS OSLOSSEXPOrig,
			CAST(NULL AS FLOAT) AS GrossIBNROrig,
			CAST(NULL AS FLOAT) AS CededIBNROrig
		FROM EarningsQRY T1
		FULL OUTER JOIN PremRebateQRY T2 ON T1.ActuarialLob = T2.ActuarialLob
			AND T1.ContractNumber = T2.ContractNumber
			AND T1.TransactionInsurerCode = T2.TransactionInsurerCode
			AND T1.AccidentYear = T2.AccidentYear
			AND T1.ReportingOffice = T2.ReportingOffice
			AND T1.TransactionBranchCode = T2.TransactionBranchCode
			AND T1.Sun_T2_Code = T2.Sun_T2_Code
			AND T1.YearOfAccount = T2.YearOfAccount
			AND T1.TransactionICP = T2.TransactionICP
			AND T1.TransactionASLOB = T2.TransactionASLOB
			AND T1.OnShoreFlag = T2.OnShoreFlag
			AND T1.T9_PropCasualtyFlag = T2.T9_PropCasualtyFlag
			AND T1.solvency_II_regulatory_key = T2.solvency_II_regulatory_key
			AND T1.lob_name = t2.lob_name
			AND ISNULL(t1.TIRS_ORIG_CURR_CD, '') = ISNULL(t2.TIRS_ORIG_CURR_CD, '')
			AND ISNULL(T1.MBU, '') = ISNULL(t2.MBU, '')
			AND ISNULL(T1.L01, '') = ISNULL(t2.L01, '')
			AND ISNULL(T1.L02, '') = ISNULL(t2.L02, '')
			AND ISNULL(T1.L03, '') = ISNULL(t2.L03, '')
			AND ISNULL(T1.L04, '') = ISNULL(t2.L04, '')
			AND ISNULL(T1.L05, '') = ISNULL(t2.L05, '')
			AND ISNULL(T1.L06, '') = ISNULL(t2.L06, '')
			AND ISNULL(T1.L07, '') = ISNULL(t2.L07, '')
			AND ISNULL(T1.L08, '') = ISNULL(t2.L08, '')
			AND ISNULL(T1.L09, '') = ISNULL(t2.L09, '')
			AND ISNULL(T1.L10, '') = ISNULL(t2.L10, '')
			AND ISNULL(T1.GD1, '') = ISNULL(t2.GD1, '')
			AND ISNULL(T1.RPTCURR1_CD, '') = ISNULL(t2.RPTCURR1_CD, '')
			AND ISNULL(T1.RPTCURR2_CD, '') = ISNULL(t2.RPTCURR2_CD, '')
		--where CAST (CASE WHEN COALESCE(T1.TransactionInsurerCode ,T2.TransactionInsurerCode )='LSL' then 1 else 0 END as BIT) = @LloydsFlag
		WHERE COALESCE(T1.lloydsflag, T2.lloydsflag) = @LloydsFlag
		GROUP BY COALESCE(T1.ActuarialLob, T2.ActuarialLob),
			COALESCE(T1.ContractNumber, T2.ContractNumber),
			COALESCE(T1.TransactionInsurerCode, T2.TransactionInsurerCode),
			COALESCE(T1.TransactionBranchCode, T2.TransactionBranchCode),
			COALESCE(T1.ReportingOffice, T2.ReportingOffice),
			COALESCE(T1.Sun_T2_Code, T2.Sun_T2_Code),
			COALESCE(T1.AccidentYear, T2.AccidentYear),
			COALESCE(T1.YearOfAccount, T2.YearOfAccount),
			COALESCE(T1.TransactionICP, T2.TransactionICP),
			COALESCE(T1.Transactionaslob, T2.Transactionaslob),
			COALESCE(T1.OnShoreFlag, T2.OnShoreFlag),
			COALESCE(T1.T9_PropCasualtyFlag, T2.T9_PropCasualtyFlag),
			COALESCE(T1.lloydsflag, T2.lloydsflag),
			COALESCE(t1.lob_name, t2.lob_name),
			COALESCE(T1.PolicySource, T2.PolicySource),
			COALESCE(T1.solvency_II_regulatory_key, t2.solvency_II_regulatory_key),
			COALESCE(t1.TIRS_ORIG_CURR_CD, t2.TIRS_ORIG_CURR_CD),
			COALESCE(t1.MBU, t2.MBU),
			COALESCE(t1.L01, t2.L01),
			COALESCE(t1.L02, t2.L02),
			COALESCE(t1.L03, t2.L03),
			COALESCE(t1.L04, t2.L04),
			COALESCE(t1.L05, t2.L05),
			COALESCE(t1.L06, t2.L06),
			COALESCE(t1.L07, t2.L07),
			COALESCE(t1.L08, t2.L08),
			COALESCE(t1.L09, t2.L09),
			COALESCE(t1.L10, t2.L10),
			COALESCE(t1.GD1, t2.GD1),
			COALESCE(t1.RPTCURR1_CD, t2.RPTCURR1_CD),
			COALESCE(t1.RPTCURR2_CD, t2.RPTCURR2_CD)
		),
	AllEarnings
	AS (
		--CAT DATA
		SELECT E.SunPeriod,
			E.ActuarialLob,
			E.ContractNumber,
			E.TransactionInsurerCode,
			E.TransactionBranchCode,
			E.TIRS_ORIG_CURR_CD,
			E.ReportingOffice,
			E.Sun_T2_Code,
			E.AccidentYear,
			E.YearOfAccount,
			E.TransactionICP,
			E.TransactionASLOB,
			E.OnShoreFlag,
			E.T9_PropCasualtyFlag,
			C.CatCode,
			E.Lloydsflag,
			E.lob_name,
			E.PolicySource,
			E.sol2key,
			E.MBU,
			E.L01,
			E.L02,
			E.L03,
			C.CATCODE COLLATE DATABASE_DEFAULT AS L04, --E.L04,
			E.L05,
			E.L06,
			E.L07,
			E.L08,
			E.L09,
			E.L10,
			E.GD1,
			E.RPTCURR1_CD,
			E.RPTCURR2_CD,
			E.WrittenPremUSD,
			E.UeprUSD,
			E.EarnedPremUSD,
			E.WrittenCededPremUSD,
			E.UeprCededUSD,
			E.EarnedCededPremUSD,
			E.NoClaimRebatePremCreditUSD,
			E.EarnGroupTotal,
			E.EarnCededGroupTotal,
			E.GrossIBNR,
			E.CededIBNR,
			E.GrossAllocationPercent,
			E.CededAllocationPercent,
			E.GrossIBNRGroupTotal,
			E.CededIBNRGroupTotal,
			E.WrittenPremOrig,
			E.UeprOrig,
			E.EarnedPremOrig,
			E.WrittenCededPremOrig,
			E.UeprCededOrig,
			E.EarnedCededPremOrig,
			E.NoClaimRebatePremCreditOrig,
			E.GrossIBNROrig,
			E.CededIBNROrig,
			E.LossPaidUSD,
			E.LAEUSD,
			E.OSLOSSUSD,
			E.OSLOSSEXPUSD,
			E.LossPaidOrig,
			E.LAEOrig,
			E.OSLOSSOrig,
			E.OSLOSSEXPOrig
		FROM EarningMinusRebate E
		INNER JOIN [dbo].[Adjustments_Qtr_RI_CAT] C ON E.ActuarialLob collate database_Default = C.ActuarialLob
			AND E.AccidentYear collate database_default = isnull(C.AccidentYear, E.AccidentYear)
			AND E.YearOfAccount collate database_default = isnull(C.YearOfAccount, E.YearOfAccount)
			AND E.TransactionInsurerCode collate database_default = C.Insurer
			AND E.TransactionBranchCode collate database_default = isnull(nullif(C.Branch, 'Uncoded'), E.TransactionBranchCode)
		WHERE C.SUNPeriod = @PERIOD
		-- NON CAT DATA
		
		UNION ALL
		
		SELECT E.SunPeriod,
			E.ActuarialLob,
			E.ContractNumber,
			E.TransactionInsurerCode,
			E.TransactionBranchCode,
			E.TIRS_ORIG_CURR_CD,
			E.ReportingOffice,
			E.Sun_T2_Code,
			E.AccidentYear,
			E.YearOfAccount,
			E.TransactionICP,
			E.TransactionASLOB,
			E.OnShoreFlag,
			E.T9_PropCasualtyFlag,
			'' AS CatCode,
			E.Lloydsflag,
			E.lob_name,
			E.PolicySource,
			E.sol2key,
			E.MBU,
			E.L01,
			E.L02,
			E.L03,
			'' AS L04,
			E.L05,
			E.L06,
			E.L07,
			E.L08,
			E.L09,
			E.L10,
			E.GD1,
			E.RPTCURR1_CD,
			E.RPTCURR2_CD,
			E.WrittenPremUSD,
			E.UeprUSD,
			E.EarnedPremUSD,
			E.WrittenCededPremUSD,
			E.UeprCededUSD,
			E.EarnedCededPremUSD,
			E.NoClaimRebatePremCreditUSD,
			E.EarnGroupTotal,
			E.EarnCededGroupTotal,
			E.GrossIBNR,
			E.CededIBNR,
			E.GrossAllocationPercent,
			E.CededAllocationPercent,
			E.GrossIBNRGroupTotal,
			E.CededIBNRGroupTotal,
			E.WrittenPremOrig,
			E.UeprOrig,
			E.EarnedPremOrig,
			E.WrittenCededPremOrig,
			E.UeprCededOrig,
			E.EarnedCededPremOrig,
			E.NoClaimRebatePremCreditOrig,
			E.GrossIBNROrig,
			E.CededIBNROrig,
			E.LossPaidUSD,
			E.LAEUSD,
			E.OSLOSSUSD,
			E.OSLOSSEXPUSD,
			E.LossPaidOrig,
			E.LAEOrig,
			E.OSLOSSOrig,
			E.OSLOSSEXPOrig
		FROM EarningMinusRebate E
		)
	INSERT INTO IBNR.dbo.IBNR_History_RI_Detail (
		SunPeriod,
		ActuarialLob,
		ContractNumber,
		TransactionInsurerCode,
		TransactionBranchCode,
		ReportingOffice,
		Sun_T2_Code,
		AccidentYear,
		YearOfAccount,
		TransactionICP,
		TransactionASLOB,
		OnShoreFlag,
		T9_PropCasualtyFlag,
		CatCode,
		Lloydsflag,
		lob_name,
		PolicySource,
		CatAllocation,
		sol2key,
		MBU,
		L01,
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		RPTCURR1_CD,
		RPTCURR2_CD,
		WrittenPremUSD,
		UeprUSD,
		EarnedPremUSD,
		WrittenCededPremUSD,
		UeprCededUSD,
		EarnedCededPremUSD,
		NoClaimRebatePremCreditUSD,
		EarnGroupTotal,
		EarnCededGroupTotal,
		GrossIBNR,
		CededIBNR,
		GrossAllocationPercent,
		CededAllocationPercent,
		GrossIBNRGroupTotal,
		CededIBNRGroupTotal,
		AdhocAllocationFlag,
		OrigCurCode,
		[WrittenPremOrig],
		[UeprOrig],
		[EarnedPremOrig],
		[NoClaimRebatePremCreditOrig],
		[GrossIBNROrig],
		[WrittenCededPremOrig],
		[UeprCededOrig],
		[EarnedCededPremOrig],
		[CededIBNROrig],
		LossPaidUSD,
		LAEUSD,
		OSLOSSUSD,
		OSLOSSEXPUSD,
		LossPaidOrig,
		LAEOrig,
		OSLOSSOrig,
		OSLOSSEXPOrig
		)
	SELECT SunPeriod,
		ActuarialLob,
		ContractNumber,
		TransactionInsurerCode,
		TransactionBranchCode,
		ReportingOffice,
		Sun_T2_Code,
		AccidentYear,
		YearOfAccount,
		TransactionICP,
		TransactionASLOB,
		OnShoreFlag,
		T9_PropCasualtyFlag,
		CatCode,
		Lloydsflag,
		lob_name,
		PolicySource,
		CASE 
			WHEN catcode = ''
				THEN 'N'
			ELSE 'Y'
			END,
		sol2key,
		MBU,
		L01,
		L02,
		L03,
		ISNULL(NULLIF(L04, ''), A.AccidentYear),
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		RPTCURR1_CD,
		RPTCURR2_CD,
		WrittenPremUSD,
		UeprUSD,
		EarnedPremUSD,
		WrittenCededPremUSD,
		UeprCededUSD,
		EarnedCededPremUSD,
		NoClaimRebatePremCreditUSD,
		EarnGroupTotal,
		EarnCededGroupTotal,
		GrossIBNR,
		CededIBNR,
		GrossAllocationPercent,
		CededAllocationPercent,
		GrossIBNRGroupTotal,
		CededIBNRGroupTotal,
		@AdhocAllocationFlag,
		R.K1CURRENCY_CODE,
		[WrittenPremOrig],
		[UeprOrig],
		[EarnedPremOrig],
		[NoClaimRebatePremCreditOrig],
		[GrossIBNROrig],
		[WrittenCededPremOrig],
		[UeprCededOrig],
		[EarnedCededPremOrig],
		[CededIBNROrig],
		LossPaidUSD,
		LAEUSD,
		OSLOSSUSD,
		OSLOSSEXPUSD,
		LossPaidOrig,
		LAEOrig,
		OSLOSSOrig,
		OSLOSSEXPOrig
	FROM AllEarnings A
	LEFT JOIN (
		SELECT DISTINCT TIRS_CURRENCY_CODE,
			K1CURRENCY_CODE
		FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
		) R ON A.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT = R.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT
	WHERE LloydsFlag = @LloydsFlag
		AND CASE 
			WHEN catcode = ''
				THEN 'NON CAT'
			ELSE 'CAT'
			END = @TableOption
	--add data for forced l04,l10
	
	UNION ALL
	
	SELECT SunPeriod,
		ActuarialLob,
		ContractNumber,
		TransactionInsurerCode,
		TransactionBranchCode,
		ReportingOffice,
		Sun_T2_Code,
		AccidentYear,
		YearOfAccount,
		TransactionICP,
		TransactionASLOB,
		OnShoreFlag,
		T9_PropCasualtyFlag,
		CatCode,
		Lloydsflag,
		lob_name,
		PolicySource,
		CASE 
		WHEN catcode = ''
			THEN 'N'
		ELSE 'Y'
		END,
		sol2key,
		MBU,
		L01,
		L02,
		L03,
		ISNULL(NULLIF(L04, ''), A.AccidentYear),
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		RPTCURR1_CD,
		RPTCURR2_CD,
		WrittenPremUSD,
		UeprUSD,
		EarnedPremUSD,
		WrittenCededPremUSD,
		UeprCededUSD,
		EarnedCededPremUSD,
		NoClaimRebatePremCreditUSD,
		EarnGroupTotal,
		EarnCededGroupTotal,
		GrossIBNR,
		CededIBNR,
		GrossAllocationPercent,
		CededAllocationPercent,
		GrossIBNRGroupTotal,
		CededIBNRGroupTotal,
		IIF(@AdhocAllocationFlag = 0, 2, @AdhocAllocationFlag),
		R.K1CURRENCY_CODE,
		[WrittenPremOrig],
		[UeprOrig],
		[EarnedPremOrig],
		[NoClaimRebatePremCreditOrig],
		[GrossIBNROrig],
		[WrittenCededPremOrig],
		[UeprCededOrig],
		[EarnedCededPremOrig],
		[CededIBNROrig],
		LossPaidUSD,
		LAEUSD,
		OSLOSSUSD,
		OSLOSSEXPUSD,
		LossPaidOrig,
		LAEOrig,
		OSLOSSOrig,
		OSLOSSEXPOrig
	FROM AllEarnings A
	LEFT JOIN (
		SELECT DISTINCT TIRS_CURRENCY_CODE,
			K1CURRENCY_CODE
		FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
		) R ON A.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT = R.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT
	WHERE LloydsFlag = @LloydsFlag
		AND CASE 
			WHEN catcode = ''
				THEN 'NON CAT'
			ELSE 'CAT'
			END = @TableOption
		AND @AdhocAllocationFlag = 0

	IF @TableOption = 'NON CAT'
	BEGIN
		UPDATE IBNR.dbo.IBNR_History_RI_Detail
		SET EarnGroupTotal = A.EarnGroupTotal,
			PaidCaseGroupTotal = A.PaidCaseGroupTotal,
			EarnCededGroupTotal = A.EarnCededGroupTotal,
			GrossIBNRGroupTotal = A.GrossIBNRGroupTotal,
			QuarterlyChangeIBNRGroupTotal = A.QuarterlyChangeIBNRGroupTotal
			--,GrossUltimateGroupTotal    = A.GrossUltimateGroupTotal
			,
			CededIBNRGroupTotal = A.CededIBNRGroupTotal,
			GrossAllocationPercent = (CAST(EarnedPremUSD AS FLOAT) / NULLIF(CAST(A.EarnGroupTotal AS FLOAT), 0))
			--,CededAllocationPercent	= EarnedCededPremUSD/A.EarnCededGroupTotal
			--	,GrossUltimate				= (CAST(EarnedPremUSD as FLOAT)/CAST(A.EarnGroupTotal as FLOAT)) * CAST(A.GrossUltimateGroupTotal as FLOAT)
			--,GrossIBNR					= (CAST(EarnedPremUSD as FLOAT)/ NULLIF(CAST(A.EarnGroupTotal as FLOAT),0)    ) * CAST(A.GrossIBNRGroupTotal as FLOAT)
			,
			GrossIBNR = IIF(A.EarnGroupTotal <> 0, (CAST(EarnedPremUSD AS FLOAT) / NULLIF(CAST(A.EarnGroupTotal AS FLOAT), 0)) * CAST(A.GrossIBNRGroupTotal AS FLOAT) -- if earnings exist
				, (CAST((ISNULL(H.LossPaidUSD, 0) + ISNULL(H.LAEUSD, 0) + ISNULL(H.OSLOSSUSD, 0) + ISNULL(H.OSLOSSEXPUSD, 0)) AS FLOAT) / NULLIF(CAST(A.PaidCaseGroupTotal AS FLOAT), 0)) * CAST(A.GrossIBNRGroupTotal AS FLOAT) -- if earnings do not exist use paid/case
			)
		--,QuarterlyChange			= IIF (A.EarnGroupTotal <> 0	
		--	,(CAST(EarnedPremUSD as FLOAT)/  NULLIF( CAST(A.EarnGroupTotal as FLOAT),0)  ) * CAST(A.QuarterlyChangeIBNRGroupTotal as FLOAT) -- if earnings exist
		--	,(CAST( (ISNULL(H.LossPaidUSD,0) + ISNULL(H.LAEUSD,0) + ISNULL(H.OSLOSSUSD,0) + ISNULL(H.OSLOSSEXPUSD,0))  as FLOAT)/ NULLIF(CAST(A.PaidCaseGroupTotal as FLOAT),0)   ) * CAST(A.QuarterlyChangeIBNRGroupTotal as FLOAT) -- if earnings do not exist use paid/case
		--)
		--,CededIBNR					= (EarnedCededPremUSD/A.EarnCededGroupTotal) * A.CededIBNRGroupTotal
		FROM IBNR.dbo.IBNR_History_RI_Detail H
		INNER JOIN (
			SELECT H.SunPeriod,
				H.YearOfAccount,
				H.AccidentYear,
				H.Lloydsflag,
				H.Actuariallob,
				H.AdhocAllocationFlag,
				IIF(ISNULL(NULLIF(Q.ADHOC_L04, ''), 'N/A') = 'N/A', 'N/A', H.L04) AS adhoc_L04,
				IIF(ISNULL(NULLIF(Q.ADHOC_L10, ''), 'N/A') = 'N/A', 'N/A', H.L10) AS adhoc_L10,
				SUM(EarnedPremUSD) AS EarnGroupTotal,
				SUM(EarnedCededPremUSD) AS EarnCededGroupTotal,
				SUM(ISNULL(H.LossPaidUSD, 0) + ISNULL(H.LAEUSD, 0) + ISNULL(H.OSLOSSUSD, 0) + ISNULL(H.OSLOSSEXPUSD, 0)) AS PaidCaseGroupTotal,
				MAX(Q.GrossIBNR) AS GrossIBNRGroupTotal,
				MAX(Q.QuarterlyChange) AS QuarterlyChangeIBNRGroupTotal,
				MAX(Q.CededIBNR) AS CededIBNRGroupTotal --,
				--MAX(q.GrossUltimate) AS GrossUltimateGroupTotal
			FROM [dbo].[Adjustments_Qtr_RI] Q
			INNER JOIN IBNR.dbo.IBNR_History_RI_Detail H ON Q.SunPeriod = H.sunperiod
				AND Q.YearOfAccount = H.YearOfAccount
				AND Q.AccidentYear = H.AccidentYear
				AND Q.Lloydsflag = H.Lloydsflag
				AND Q.Actuariallob = H.Actuariallob
				AND Q.AdhocAllocationFlag = H.AdhocAllocationFlag
				AND ISNULL(NULLIF(Q.ADHOC_L04, ''), 'N/A') COLLATE DATABASE_DEFAULT = IIF(ISNULL(NULLIF(Q.ADHOC_L04, ''), 'N/A') = 'N/A', 'N/A', H.L04)
				AND ISNULL(NULLIF(Q.ADHOC_L10, ''), 'N/A') COLLATE DATABASE_DEFAULT = IIF(ISNULL(NULLIF(Q.ADHOC_L10, ''), 'N/A') = 'N/A', 'N/A', H.L10)
			WHERE Q.SunPeriod = @Period
				AND Q.LloydsFlag = @LloydsFlag
				AND H.CatCode = ''
			GROUP BY H.SUNPeriod,
				H.Actuariallob,
				H.YearOfAccount,
				H.Lloydsflag,
				H.AdhocAllocationFlag,
				H.AccidentYear,
				IIF(ISNULL(NULLIF(Q.ADHOC_L04, ''), 'N/A') = 'N/A', 'N/A', H.L04),
				IIF(ISNULL(NULLIF(Q.ADHOC_L10, ''), 'N/A') = 'N/A', 'N/A', H.L10)
			) a ON a.SunPeriod = H.sunperiod
			AND a.YearOfAccount = H.YearOfAccount
			AND A.AccidentYear = H.AccidentYear
			AND a.Lloydsflag = H.Lloydsflag
			AND a.Actuariallob = H.Actuariallob
			AND a.AdhocAllocationFlag = H.AdhocAllocationFlag
			AND a.adhoc_L04 = IIF(a.adhoc_L04 = 'N/A', 'N/A', H.L04)
			AND a.adhoc_L10 = IIF(a.adhoc_L10 = 'N/A', 'N/A', H.L10)
		WHERE (
				A.EarnGroupTotal <> 0
				OR A.PaidCaseGroupTotal <> 0
				)
			AND H.CatCode = ''
			AND H.AdhocAllocationFlag IN (@AdhocAllocationFlag, IIF(@AdhocAllocationFlag = 0, 2, - 9999)) --also include forced adhoc

		UPDATE IBNR.dbo.IBNR_History_RI_Detail
		SET
			--CalculatedLossPick= (CAST(GrossUltimate AS FLOAT)/ CAST( EarnedPremUSD AS FLOAT)),
			--GrossUltimateOrig=  (CAST(GrossUltimate AS FLOAT)/ CAST( EarnedPremUSD AS FLOAT)) * [EarnedPremOrig]
			CalculatedLossPick = (CAST(GrossIBNR AS FLOAT) / NULLIF(CAST(EarnedPremUSD AS FLOAT), 0)),
			--GrossIBNROrig		= (CAST(GrossIBNR AS FLOAT)/ NULLIF(CAST( EarnedPremUSD AS FLOAT),0)) * [EarnedPremOrig],
			GrossIBNROrig = IIF(EarnedPremUSD <> 0, (CAST(GrossIBNR AS FLOAT) / CAST(EarnedPremUSD AS FLOAT)) * [EarnedPremOrig], ((ISNULL(LossPaidOrig, 0) + ISNULL(LAEOrig, 0) + ISNULL(OSLOSSOrig, 0) + ISNULL(OSLOSSEXPOrig, 0)) / NULLIF((ISNULL(LossPaidUSD, 0) + ISNULL(LAEUSD, 0) + ISNULL(OSLOSSUSD, 0) + ISNULL(OSLOSSEXPUSD, 0)), 0)) * GrossIBNR)
			--,
			--QuarterlyChangeOrig = IIF (EarnedPremUSD <>0
			--					,(CAST(QuarterlyChange AS FLOAT)/ CAST( EarnedPremUSD AS FLOAT)) * [EarnedPremOrig]
			--					, ((ISNULL(LossPaidOrig,0)+ISNULL(LAEOrig,0)+ISNULL(OSLOSSOrig,0)+ISNULL(OSLOSSEXPOrig,0))/ NULLIF( (ISNULL(LossPaidUSD,0)+ISNULL(LAEUSD,0)+ISNULL(OSLOSSUSD,0)+ISNULL(OSLOSSEXPUSD,0)),0)  ) * QuarterlyChange
			--					)
		WHERE CatCode = ''
			AND Lloydsflag = @LloydsFlag
			AND AdhocAllocationFlag IN (@AdhocAllocationFlag, IIF(@AdhocAllocationFlag = 0, 2, - 9999)) --also include forced adhoc
			AND SunPeriod = @Period
			AND (
				EarnedPremUSD <> 0
				OR [EarnedPremOrig] <> 0
				OR GrossIBNR <> 0
				OR QuarterlyChange <> 0
				)
	END

	IF @TableOption = 'CAT'
	BEGIN
		UPDATE IBNR.dbo.IBNR_History_RI_Detail
		SET EarnGroupTotal = A.EarnGroupTotal,
			EarnCededGroupTotal = A.EarnCededGroupTotal,
			GrossIBNRGroupTotal = A.GrossIBNRGroupTotal,
			CededIBNRGroupTotal = A.CededIBNRGroupTotal,
			QuarterlyChangeIBNRGroupTotal = A.QuarterlyChangeIBNRGroupTotal,
			GrossAllocationPercent = EarnedPremUSD / A.EarnGroupTotal
			--,CededAllocationPercent	= EarnedCededPremUSD/A.EarnCededGroupTotal
			--,GrossIBNR					= (CAST(EarnedPremUSD as FLOAT)/CAST(A.EarnGroupTotal as FLOAT)) * CAST(A.GrossIBNRGroupTotal as FLOAT)
			--,QuarterlyChange			= (CAST(EarnedPremUSD as FLOAT)/CAST(A.EarnGroupTotal as FLOAT)) * CAST(A.QuarterlyChangeIBNRGroupTotal as FLOAT)
			,
			GrossIBNR = IIF(A.EarnGroupTotal <> 0, (CAST(EarnedPremUSD AS FLOAT) / NULLIF(CAST(A.EarnGroupTotal AS FLOAT), 0)) * CAST(A.GrossIBNRGroupTotal AS FLOAT) -- if earnings exist
				, (CAST((ISNULL(H.LossPaidUSD, 0) + ISNULL(H.LAEUSD, 0) + ISNULL(H.OSLOSSUSD, 0) + ISNULL(H.OSLOSSEXPUSD, 0)) AS FLOAT) / NULLIF(CAST(A.PaidCaseGroupTotal AS FLOAT), 0)) * CAST(A.GrossIBNRGroupTotal AS FLOAT) -- if earnings do not exist use paid/case
			)
		--,QuarterlyChange			= IIF (A.EarnGroupTotal <> 0	
		--	,(CAST(EarnedPremUSD as FLOAT)/  NULLIF( CAST(A.EarnGroupTotal as FLOAT),0)  ) * CAST(A.QuarterlyChangeIBNRGroupTotal as FLOAT) -- if earnings exist
		--	,(CAST( (ISNULL(H.LossPaidUSD,0) + ISNULL(H.LAEUSD,0) + ISNULL(H.OSLOSSUSD,0) + ISNULL(H.OSLOSSEXPUSD,0))  as FLOAT)/ NULLIF(CAST(A.PaidCaseGroupTotal as FLOAT),0)   ) * CAST(A.QuarterlyChangeIBNRGroupTotal as FLOAT) -- if earnings do not exist use paid/case
		--)
		--,GrossUltimate				= (CAST(EarnedPremUSD as FLOAT)/CAST(A.EarnGroupTotal as FLOAT)) * CAST(A.GrossUltimateGroupTotal as FLOAT)
		--,CededIBNR					= (EarnedCededPremUSD/A.EarnCededGroupTotal) * A.CededIBNRGroupTotal
		FROM IBNR.dbo.IBNR_History_RI_Detail H
		INNER JOIN (
			SELECT H.SunPeriod,
				H.AccidentYear,
				H.YearOfAccount,
				H.Lloydsflag,
				H.Actuariallob,
				H.TransactionBranchCode,
				H.TransactionInsurerCode,
				H.CatCode,
				H.AdhocAllocationFlag,
				IIF(ISNULL(NULLIF(Q.ADHOC_L10, ''), 'N/A') = 'N/A', 'N/A', H.L10) AS adhoc_L10,
				SUM(EarnedPremUSD) AS EarnGroupTotal,
				SUM(EarnedCededPremUSD) AS EarnCededGroupTotal,
				SUM(ISNULL(H.LossPaidUSD, 0) + ISNULL(H.LAEUSD, 0) + ISNULL(H.OSLOSSUSD, 0) + ISNULL(H.OSLOSSEXPUSD, 0)) AS PaidCaseGroupTotal,
				MAX(Q.GrossIBNR) AS GrossIBNRGroupTotal,
				MAX(Q.CededIBNR) AS CededIBNRGroupTotal,
				MAX(Q.QuarterlyChange) AS QuarterlyChangeIBNRGroupTotal
			--MAX(q.GrossUltimate) AS GrossUltimateGroupTotal
			FROM [dbo].[Adjustments_Qtr_RI_CAT] Q
			INNER JOIN IBNR.dbo.IBNR_History_RI_Detail H ON Q.SunPeriod = H.sunperiod
				AND Q.Actuariallob = H.Actuariallob
				AND Q.YearofAccount = H.YearofAccount
				AND Q.AccidentYear = H.AccidentYear
				AND Q.Insurer = H.TransactionInsurerCode
				AND Q.Branch = H.TransactionBranchCode
				AND Q.Lloydsflag = H.Lloydsflag
				AND Q.CatCode = H.CatCode
				AND Q.AdhocAllocationFlag = H.AdhocAllocationFlag
				AND ISNULL(NULLIF(Q.ADHOC_L10, ''), 'N/A') COLLATE DATABASE_DEFAULT = IIF(ISNULL(NULLIF(Q.ADHOC_L10, ''), 'N/A') = 'N/A', 'N/A', H.L10)
			WHERE Q.SunPeriod = @Period
				AND Q.LloydsFlag = @LloydsFlag
				AND H.CatCode <> ''
			GROUP BY H.SUNPeriod,
				H.Actuariallob,
				H.YearOfAccount,
				H.AccidentYear,
				H.Lloydsflag,
				H.TransactionBranchCode,
				H.TransactionInsurerCode,
				H.CatCode,
				H.AdhocAllocationFlag,
				IIF(ISNULL(NULLIF(Q.ADHOC_L10, ''), 'N/A') = 'N/A', 'N/A', H.L10)
			) a ON a.SunPeriod = H.sunperiod
			AND a.Actuariallob = H.Actuariallob
			AND a.AccidentYear = H.AccidentYear
			AND A.YearofAccount = H.YearofAccount
			AND a.TransactionInsurerCode = H.TransactionInsurerCode
			AND a.TransactionBranchCode = H.TransactionBranchCode
			AND a.Lloydsflag = H.Lloydsflag
			AND a.CatCode = H.CatCode
			AND a.AdhocAllocationFlag = H.AdhocAllocationFlag
			AND a.adhoc_L10 = IIF(a.adhoc_L10 = 'N/A', 'N/A', H.L10)
		WHERE 1 = 1
			--and A.EarnGroupTotal <> 0 
			AND H.AdhocAllocationFlag IN (@AdhocAllocationFlag, IIF(@AdhocAllocationFlag = 0, 2, - 9999)) --also include forced adhoc

		UPDATE IBNR.dbo.IBNR_History_RI_Detail
		SET
			--CalculatedLossPick= (CAST(GrossUltimate AS FLOAT)/ CAST( EarnedPremUSD AS FLOAT)),
			--GrossUltimateOrig=  (CAST(GrossUltimate AS FLOAT)/ CAST( EarnedPremUSD AS FLOAT)) * [EarnedPremOrig]
			CalculatedLossPick = (CAST(GrossIBNR AS FLOAT) / NULLIF(CAST(EarnedPremUSD AS FLOAT), 0)),
			--GrossIBNROrig		= (CAST(GrossIBNR AS FLOAT)/ NULLIF(CAST( EarnedPremUSD AS FLOAT),0)) * [EarnedPremOrig],
			GrossIBNROrig = IIF(EarnedPremUSD <> 0, (CAST(GrossIBNR AS FLOAT) / CAST(EarnedPremUSD AS FLOAT)) * [EarnedPremOrig], ((ISNULL(LossPaidOrig, 0) + ISNULL(LAEOrig, 0) + ISNULL(OSLOSSOrig, 0) + ISNULL(OSLOSSEXPOrig, 0)) / NULLIF((ISNULL(LossPaidUSD, 0) + ISNULL(LAEUSD, 0) + ISNULL(OSLOSSUSD, 0) + ISNULL(OSLOSSEXPUSD, 0)), 0)) * GrossIBNR)
			--,			
			--QuarterlyChangeOrig = IIF (EarnedPremUSD <>0
			--					,(CAST(QuarterlyChange AS FLOAT)/ CAST( EarnedPremUSD AS FLOAT)) * [EarnedPremOrig]
			--					, ((ISNULL(LossPaidOrig,0)+ISNULL(LAEOrig,0)+ISNULL(OSLOSSOrig,0)+ISNULL(OSLOSSEXPOrig,0))/ NULLIF( (ISNULL(LossPaidUSD,0)+ISNULL(LAEUSD,0)+ISNULL(OSLOSSUSD,0)+ISNULL(OSLOSSEXPUSD,0)),0)  ) * QuarterlyChange
			--					)
		WHERE CatCode <> ''
			AND Lloydsflag = @LloydsFlag
			AND AdhocAllocationFlag IN (@AdhocAllocationFlag, IIF(@AdhocAllocationFlag = 0, 2, - 9999)) --also include forced adhoc
			AND SunPeriod = @Period
			AND (
				EarnedPremUSD <> 0
				OR [EarnedPremOrig] <> 0
				OR GrossIBNROrig <> 0
				OR QuarterlyChange <> 0
				)
	END

	UPDATE IBNR.dbo.IBNR_History_RI_Detail
	SET GD1 = 'TIRS'
	WHERE AdhocAllocationFlag = @AdhocAllocationFlag
		AND SunPeriod = @Period
		AND GD1 = 'TIRS ADJ'

	---DETERMINE QUARTERLY IBNR by L Code
	DECLARE @CatOption VARCHAR(1)

	SET @CatOption =	CASE @TableOption
						WHEN 'CAT'
							THEN 'Y'
						WHEN 'NON CAT'
							THEN 'N'
						END

	DECLARE @Period_Prev VARCHAR(10)

	--SET @Period_Prev =	CASE RIGHT(@Period, 2)
	--					WHEN '03'
	--						THEN CAST((CAST(LEFT(@Period, 4) AS INT) - 1) AS CHAR(4)) + '012' -- Prior year since current period is Q1
	--					WHEN '06'
	--						THEN LEFT(@Period, 4) + '003'
	--					WHEN '09'
	--						THEN LEFT(@Period, 4) + '006'
	--					WHEN '12'
	--						THEN LEFT(@Period, 4) + '009'
	--					END

	SET @Period_Prev =	CASE RIGHT(@Period, 2)
						WHEN '03'
							THEN LEFT(@Period, 4) + '000'
						WHEN '06'
							THEN CAST((CAST(LEFT(@Period, 4) AS INT) - 1) AS CHAR(4)) + '012' -- Prior year since current period is Q1
						WHEN '09'
							THEN LEFT(@Period, 4) + '000'
						WHEN '12'
							THEN LEFT(@Period, 4) + '006'
						END

	DELETE
	FROM IBNR..IBNR_History_RI_Quarter_Change
	WHERE SunPeriod = @Period
		AND Lloydsflag = @LloydsFlag
		AND CatAllocation = @CatOption
		AND AdhocAllocationFlag = @AdhocAllocationFlag

	IF @AdhocAllocationFlag = 0
	BEGIN
			;

		WITH M
		AS (
			SELECT ActuarialLob,
				M.LloydsFlag,
				M.ReportingOffice,
				ContractNumber,
				TransactionICP,
				Sol2Key,
				OrigCurCode,
				MBU,
				l01,
				L02,
				L03,
				L04,
				L06,
				l07,
				l10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				SUM(GrossIBNRChange) GrossIBNRChange,
				SUM(GrossIBNRChangeOrig) GrossIBNRChangeOrig
			FROM (
				SELECT PolicySource,
					Sun_T1_Code,
					TransactionBranchCode,
					TransactionInsurerCode,
					ReportingOffice,
					Sun_T2_Code,
					ActuarialLOB,
					YearOfAccount,
					AssumedDirectFlag,
					TransactionASLOB,
					AccidentYear,
					OnShoreFlag,
					T9_PropCasualtyFlag,
					WrittenPremUSD,
					UeprUSD,
					EarnPremUSD,
					EarnCededPremUSD,
					PaidLossUSD,
					PaidExpUSD,
					PaidLAEUSD,
					PaidLossCededUSD,
					PaidExpCededUSD,
					PaidLAECededUSD,
					ReserveUSD,
					ReserveExpUSD,
					ReserveCededUSD,
					ReserveExpCededUSD,
					NoClaimRebatePremCreditUSD,
					LossPickPercentage,
					ULAEPercentage,
					IBNR_LossPercentage,
					IBNR_AlaePercentage,
					IBNR_GrossLossChange,
					IBNR_GrossAlaeChange,
					IBNR_CededLossChange,
					IBNR_CededAlaeChange,
					GrossIBNRChange,
					CededIBNRChange,
					Accrued_GrossIBNR,
					Accrued_CededIBNR,
					LossPickPercentageCeded,
					TransactionICP,
					Sol2Key,
					LloydsFlag,
					ContractNumber,
					WrittenPremOrig,
					UeprOrig,
					EarnPremOrig,
					EarnCededPremOrig,
					PaidLossOrig,
					PaidExpOrig,
					PaidLAEOrig,
					PaidLossCededOrig,
					PaidExpCededOrig,
					PaidLAECededOrig,
					ReserveOrig,
					ReserveExpOrig,
					ReserveCededOrig,
					ReserveExpCededOrig,
					NoClaimRebatePremCreditOrig,
					IBNR_GrossLossChangeOrig,
					IBNR_GrossAlaeChangeOrig,
					IBNR_CededLossChangeOrig,
					IBNR_CededAlaeChangeOrig,
					GrossIBNRChangeOrig,
					CededIBNRChangeOrig,
					Accrued_GrossIBNROrig,
					Accrued_CededIBNROrig,
					OrigCurCode,
					MBU,
					L01,
					L02,
					L03,
					L04,
					L05,
					L06,
					L07,
					L08,
					L09,
					L10,
					GD1,
					RPTCURR1_CD,
					RPTCURR2_CD,
					CatCode
				FROM IBNR..IBNR_WorkTable_Monthly_Final_RI
				WHERE SunPeriod = @Period
					AND LloydsFlag = @LloydsFlag
					AND IIF(ISNUMERIC(l04) = 1, 'N', 'Y') = @CatOption
				
				UNION ALL
				
				SELECT PolicySource,
					Sun_T1_Code,
					TransactionBranchCode,
					TransactionInsurerCode,
					ReportingOffice,
					Sun_T2_Code,
					ActuarialLOB,
					YearOfAccount,
					AssumedDirectFlag,
					TransactionASLOB,
					AccidentYear,
					OnShoreFlag,
					T9_PropCasualtyFlag,
					- WrittenPremUSD,
					- UeprUSD,
					- EarnPremUSD,
					- EarnCededPremUSD,
					- PaidLossUSD,
					- PaidExpUSD,
					- PaidLAEUSD,
					- PaidLossCededUSD,
					- PaidExpCededUSD,
					- PaidLAECededUSD,
					- ReserveUSD,
					- ReserveExpUSD,
					- ReserveCededUSD,
					- ReserveExpCededUSD,
					- NoClaimRebatePremCreditUSD,
					LossPickPercentage,
					ULAEPercentage,
					IBNR_LossPercentage,
					IBNR_AlaePercentage,
					- IBNR_GrossLossChange,
					- IBNR_GrossAlaeChange,
					- IBNR_CededLossChange,
					- IBNR_CededAlaeChange,
					- GrossIBNRChange,
					- CededIBNRChange,
					- Accrued_GrossIBNR,
					- Accrued_CededIBNR,
					LossPickPercentageCeded,
					TransactionICP,
					Sol2Key,
					LloydsFlag,
					ContractNumber,
					- WrittenPremOrig,
					- UeprOrig,
					- EarnPremOrig,
					- EarnCededPremOrig,
					- PaidLossOrig,
					- PaidExpOrig,
					- PaidLAEOrig,
					- PaidLossCededOrig,
					- PaidExpCededOrig,
					- PaidLAECededOrig,
					- ReserveOrig,
					- ReserveExpOrig,
					- ReserveCededOrig,
					- ReserveExpCededOrig,
					- NoClaimRebatePremCreditOrig,
					- IBNR_GrossLossChangeOrig,
					- IBNR_GrossAlaeChangeOrig,
					- IBNR_CededLossChangeOrig,
					- IBNR_CededAlaeChangeOrig,
					- GrossIBNRChangeOrig,
					- CededIBNRChangeOrig,
					- Accrued_GrossIBNROrig,
					- Accrued_CededIBNROrig,
					OrigCurCode,
					MBU,
					L01,
					L02,
					L03,
					L04,
					L05,
					L06,
					L07,
					L08,
					L09,
					L10,
					GD1,
					RPTCURR1_CD,
					RPTCURR2_CD,
					CatCode
				FROM IBNR..IBNR_WorkTable_Monthly_Final_RI
				WHERE SunPeriod = IIF(RIGHT(@Period_Prev, 3) = '012', '-99999', @Period_Prev)
					AND LloydsFlag = @LloydsFlag
					AND IIF(ISNUMERIC(l04) = 1, 'N', 'Y') = @CatOption
				) M
			GROUP BY M.ReportingOffice,
				ActuarialLob,
				LloydsFlag,
				ContractNumber,
				TransactionICP,
				Sol2Key,
				MBU,
				l01,
				L02,
				L03,
				L04,
				L06,
				l07,
				l10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				M.OrigCurCode
			)
		INSERT INTO ibnr.dbo.IBNR_History_RI_Quarter_Change (
			SunPeriod,
			ActuarialLob,
			ReportingOffice,
			Lloydsflag,
			AdhocAllocationFlag,
			CatAllocation,
			ContractNumber,
			TransactionICP,
			Sol2Key,
			OrigCurCode,
			MBU,
			l01,
			L02,
			L03,
			L04,
			L06,
			L07,
			L10,
			GD1,
			RPTCURR1_CD,
			RPTCURR2_CD,
			PriorQuarterIBNR,
			CurrentQuarterIBNR,
			NonActuarialChange,
			QuarterlyChange,
			PriorQuarterIBNROrig,
			CurrentQuarterIBNROrig,
			NonActuarialChangeOrig,
			QuarterlyChangeOrig
			)
		SELECT @Period SunPeriod,
			COALESCE(H.ActuarialLob, HP.ActuarialLob, M.ActuarialLob) ActuarialLob,
			COALESCE(H.ReportingOffice, HP.ReportingOffice, M.ReportingOffice) ReportingOffice,
			COALESCE(H.Lloydsflag, HP.Lloydsflag, M.Lloydsflag) Lloydsflag,
			0 AS AdhocAllocationFlag,
			COALESCE(H.CatAllocation, HP.CatAllocation, IIF(ISNUMERIC(M.l04) = 0, 'Y', 'N')) CatAllocation,
			COALESCE(H.ContractNumber, HP.ContractNumber, M.ContractNumber) ContractNumber,
			COALESCE(H.TransactionICP, HP.TransactionICP, M.TransactionICP) TransactionICP,
			COALESCE(H.Sol2Key, HP.Sol2Key, M.Sol2Key) Sol2Key,
			COALESCE(H.OrigCurCode, HP.OrigCurCode, M.OrigCurCode) OrigCurCode,
			COALESCE(H.MBU, HP.MBU, M.MBU) MBU,
			COALESCE(H.l01, HP.l01, M.l01) l01,
			COALESCE(H.L02, HP.L02, M.L02) L02,
			COALESCE(H.L03, HP.L03, M.L03) L03,
			COALESCE(H.L04, HP.L04, M.L04) L04,
			COALESCE(H.L06, HP.L06, M.L06) L06,
			COALESCE(H.L07, HP.L07, M.L07) L07,
			COALESCE(H.l10, HP.l10, M.l10) l10,
			COALESCE(H.GD1, HP.GD1, M.GD1) GD1,
			COALESCE(H.RPTCURR1_CD, HP.RPTCURR1_CD, M.RPTCURR1_CD) RPTCURR1_CD,
			COALESCE(H.RPTCURR2_CD, HP.RPTCURR2_CD, M.RPTCURR2_CD) RPTCURR2_CD,
			SUM(ISNULL(HP.GrossIBNR, 0)) AS PriorQuarterIBNR,
			SUM(ISNULL(H.GrossIBNR, 0)) AS CurrentQuarterIBNR,
			SUM(ISNULL(M.GrossIBNRChange, 0)) AS NonActuarialChange,
			SUM(ISNULL(H.GrossIBNR, 0) - ISNULL(HP.GrossIBNR, 0) - ISNULL(M.GrossIBNRChange, 0)) AS QuarterlyChange,
			SUM(ISNULL(HP.GrossIBNROrig, 0)) AS PriorQuarterIBNROrig,
			SUM(ISNULL(H.GrossIBNROrig, 0)) AS CurrentQuarterIBNROrig,
			SUM(ISNULL(M.GrossIBNRChangeOrig, 0)) AS NonActuarialChangeOrig,
			SUM(ISNULL(H.GrossIBNROrig, 0) - ISNULL(HP.GrossIBNROrig, 0) - ISNULL(M.GrossIBNRChangeOrig, 0)) AS QuarterlyChangeOrig
		FROM (
			SELECT ActuarialLob,
				Lloydsflag,
				CatAllocation,
				ReportingOffice,
				ContractNumber,
				TransactionICP,
				Sol2Key,
				MBU,
				l01,
				L02,
				L03,
				L04,
				L06,
				l07,
				l10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				OrigCurCode,
				SUM(GrossIBNR) GrossIBNR,
				SUM(GrossIBNROrig) GrossIBNROrig
			FROM IBNR..IBNR_History_RI_Detail
			WHERE SunPeriod = @Period
				AND AdhocAllocationFlag IN (0, 2)
				AND Lloydsflag = @LloydsFlag
				AND CatAllocation = @CatOption
			GROUP BY ActuarialLob,
				Lloydsflag,
				CatAllocation,
				ReportingOffice,
				ContractNumber,
				TransactionICP,
				Sol2Key,
				MBU,
				l01,
				L02,
				L03,
				L04,
				L06,
				L07,
				l10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				OrigCurCode
			) H
		FULL JOIN (
			SELECT ActuarialLob,
				Lloydsflag,
				CatAllocation,
				ReportingOffice,
				ContractNumber,
				TransactionICP,
				Sol2Key,
				MBU,
				l01,
				L02,
				L03,
				L04,
				L06,
				L07,
				l10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				OrigCurCode,
				SUM(GrossIBNR) GrossIBNR,
				SUM(GrossIBNROrig) GrossIBNROrig
			FROM IBNR..IBNR_History_RI_Detail
			WHERE SunPeriod = @Period_Prev
				AND Lloydsflag = @LloydsFlag
				AND CatAllocation = @CatOption
			GROUP BY ActuarialLob,
				Lloydsflag,
				CatAllocation,
				ReportingOffice,
				ContractNumber,
				TransactionICP,
				Sol2Key,
				MBU,
				l01,
				L02,
				L03,
				L04,
				L06,
				L07,
				l10,
				GD1,
				RPTCURR1_CD,
				RPTCURR2_CD,
				OrigCurCode
			) HP ON ISNULL(H.ActuarialLob, '') = ISNULL(HP.ActuarialLob, '')
			AND ISNULL(H.ReportingOffice, '') = ISNULL(HP.ReportingOffice, '')
			AND ISNULL(H.ContractNumber, '') = ISNULL(HP.ContractNumber, '')
			AND ISNULL(H.TransactionICP, '') = ISNULL(HP.TransactionICP, '')
			AND H.Sol2Key = HP.Sol2Key
			AND ISNULL(H.OrigCurCode, '') = ISNULL(HP.OrigCurCode, '')
			AND ISNULL(H.MBU, '') = ISNULL(HP.MBU, '')
			AND ISNULL(H.l01, '') = ISNULL(HP.l01, '')
			AND ISNULL(H.L02, '') = ISNULL(HP.L02, '')
			AND ISNULL(H.L03, '') = ISNULL(HP.L03, '')
			AND ISNULL(H.L04, '') = ISNULL(HP.L04, '')
			AND ISNULL(H.L06, '') = ISNULL(HP.L06, '')
			AND ISNULL(H.L07, '') = ISNULL(HP.L07, '')
			AND ISNULL(H.l10, '') = ISNULL(HP.l10, '')
			AND ISNULL(H.GD1, '') = ISNULL(HP.GD1, '')
			AND ISNULL(H.RPTCURR1_CD, '') = ISNULL(HP.RPTCURR1_CD, '')
			AND ISNULL(H.RPTCURR2_CD, '') = ISNULL(HP.RPTCURR2_CD, '')
		FULL JOIN M ON COALESCE(H.ActuarialLob, HP.ActuarialLob, '') = ISNULL(M.ActuarialLob, '')
			AND COALESCE(H.ReportingOffice, HP.ReportingOffice, '') = ISNULL(M.ReportingOffice, '')
			AND COALESCE(H.ContractNumber, HP.ContractNumber, '') = ISNULL(M.ContractNumber, '')
			AND COALESCE(H.TransactionICP, HP.TransactionICP, '') = ISNULL(M.TransactionICP, '')
			AND COALESCE(H.Sol2Key, HP.Sol2Key, '') = M.Sol2Key
			AND COALESCE(H.OrigCurCode, HP.OrigCurCode, '') = ISNULL(M.OrigCurCode, '')
			AND COALESCE(H.MBU, HP.MBU, '') = ISNULL(M.MBU, '')
			AND COALESCE(H.l01, HP.l01, '') = ISNULL(M.l01, '')
			AND COALESCE(H.L02, HP.L02, '') = ISNULL(M.L02, '')
			AND COALESCE(H.L03, HP.L03, '') = ISNULL(M.L03, '')
			AND COALESCE(H.L04, HP.L04, '') = ISNULL(M.L04, '')
			AND COALESCE(H.L06, HP.L06, '') = ISNULL(M.L06, '')
			AND COALESCE(H.L07, HP.L07, '') = ISNULL(M.L07, '')
			AND COALESCE(H.l10, HP.l10, '') = ISNULL(M.l10, '')
			AND COALESCE(H.GD1, HP.GD1, '') = ISNULL(M.GD1, '')
			AND COALESCE(H.RPTCURR1_CD, HP.RPTCURR1_CD, '') = ISNULL(M.RPTCURR1_CD, '')
			AND COALESCE(H.RPTCURR2_CD, HP.RPTCURR2_CD, '') = ISNULL(M.RPTCURR2_CD, '')
		GROUP BY COALESCE(H.ActuarialLob, HP.ActuarialLob, M.ActuarialLob),
			COALESCE(H.ReportingOffice, HP.ReportingOffice, M.ReportingOffice),
			COALESCE(H.Lloydsflag, HP.Lloydsflag, M.Lloydsflag),
			COALESCE(H.CatAllocation, HP.CatAllocation, IIF(ISNUMERIC(M.l04) = 0, 'Y', 'N')),
			COALESCE(H.ContractNumber, HP.ContractNumber, M.ContractNumber),
			COALESCE(H.TransactionICP, HP.TransactionICP, M.TransactionICP),
			COALESCE(H.Sol2Key, HP.Sol2Key, M.Sol2Key),
			COALESCE(H.OrigCurCode, HP.OrigCurCode, M.OrigCurCode),
			COALESCE(H.MBU, HP.MBU, M.MBU),
			COALESCE(H.l01, HP.l01, M.l01),
			COALESCE(H.L02, HP.L02, M.L02),
			COALESCE(H.L03, HP.L03, M.L03),
			COALESCE(H.L04, HP.L04, M.L04),
			COALESCE(H.L06, HP.L06, M.L06),
			COALESCE(H.L07, HP.L07, M.L07),
			COALESCE(H.l10, HP.l10, M.l10),
			COALESCE(H.GD1, HP.GD1, M.GD1),
			COALESCE(H.RPTCURR1_CD, HP.RPTCURR1_CD, M.RPTCURR1_CD),
			COALESCE(H.RPTCURR2_CD, HP.RPTCURR2_CD, M.RPTCURR2_CD)

	END
	ELSE IF @AdhocAllocationFlag = 1
	BEGIN
		INSERT INTO IBNR..IBNR_History_RI_Quarter_Change (
			SunPeriod,
			ActuarialLob,
			ReportingOffice,
			Lloydsflag,
			AdhocAllocationFlag,
			CatAllocation,
			ContractNumber,
			TransactionICP,
			Sol2Key,
			OrigCurCode,
			MBU,
			l01,
			L02,
			L03,
			L04,
			L06,
			L07,
			L10,
			GD1,
			RPTCURR1_CD,
			RPTCURR2_CD,
			PriorQuarterIBNR,
			CurrentQuarterIBNR,
			NonActuarialChange,
			QuarterlyChange,
			PriorQuarterIBNROrig,
			CurrentQuarterIBNROrig,
			NonActuarialChangeOrig,
			QuarterlyChangeOrig
			)
		SELECT SunPeriod,
			ActuarialLob,
			ReportingOffice,
			Lloydsflag,
			1 AS AdhocAllocationFlag,
			CatAllocation,
			ContractNumber,
			TransactionICP,
			Sol2Key,
			OrigCurCode,
			MBU,
			l01,
			L02,
			L03,
			L04,
			L06,
			L07,
			L10,
			GD1,
			RPTCURR1_CD,
			RPTCURR2_CD,
			0 PriorQuarterIBNR,
			0 CurrentQuarterIBNR,
			0 NonActuarialChange,
			GrossIBNR,
			0 PriorQuarterIBNROrig,
			0 CurrentQuarterIBNROrig,
			0 NonActuarialChangeOrig,
			GrossIBNROrig
		FROM IBNR..IBNR_History_RI_Detail
		WHERE SunPeriod = @Period
			AND AdhocAllocationFlag = 1
			AND Lloydsflag = @Lloydsflag
			AND CatAllocation = @CatOption
	END

	--delete extra adhoc data
	DELETE
	FROM IBNR.dbo.IBNR_History_RI_Detail
	WHERE isnull(GrossIBNR, 0) = 0
		AND sunperiod = @Period
		AND AdhocAllocationFlag IN (1, 2)

	--delete extra adhoc data
	DELETE
	FROM IBNR.dbo.IBNR_History_RI_Quarter_Change
	WHERE isnull(QuarterlyChange, 0) = 0
		AND sunperiod = @Period
		AND AdhocAllocationFlag IN (1, 2)
END