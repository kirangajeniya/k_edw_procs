

--------------------------------------------------------------------------------
-- View: dbo.VW_OSLR_EDW
--------------------------------------------------------------------------------
-- 2024-04-08 Robert Chamberlain Create view for OSLR Reporting
--------------------------------------------------------------------------------  

CREATE VIEW [dbo].[VW_OSLR_EDW]   
AS        

WITH OrigCur AS (SELECT * FROM EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY), 

FXRate AS (SELECT ISOCode
	,ExchangeRate
	,ExchangeDate = cast(replace(JoinMonth, '/', '-') + '-01' AS DATE)
FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fxrate
WHERE JoinMonth like '[0-9][0-9][0-9][0-9]/[0-9][0-9]'),
 
AccountingTreatments AS (
	SELECT AccountingTreatmentID = acct.AccountingTreatmentID
		,AccountCode = cont.AccountCode COLLATE Latin1_General_CI_AI
		,Multiplier = cont.Multiplier
		,LegalEntity = cust.LegalEntity COLLATE Latin1_General_CI_AI
		,ControlL01 = cont.LegalEntity COLLATE Latin1_General_CI_AI
		,PolicySource = UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	FROM accounting.[at].AccountingTreatmentCustomizations cust
	INNER JOIN accounting.[at].AccountingTreatment acct
		ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
	INNER JOIN accounting.[at].AccountingTreatmentControl cont
		ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
	WHERE acct.AccountingTreatmentID IN (900120, 900121, 900514, 900515)
		AND cont.Active = 1
	UNION ALL
	SELECT AccountingTreatmentID = acct.AccountingTreatmentID
		,AccountCode = cont.AccountCode COLLATE Latin1_General_CI_AI
		,Multiplier = cont.Multiplier
		,LegalEntity = cust.LegalEntity COLLATE Latin1_General_CI_AI
		,ControlL01 = cont.LegalEntity COLLATE Latin1_General_CI_AI
		,PolicySource = UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	FROM accounting.[admin].AccountingTreatmentCustomizations_V6 cust
	INNER JOIN accounting.[admin].AccountingTreatment_V6 acct
		ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
	INNER JOIN accounting.[admin].AccountingTreatmentControl_V6 cont
		ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
	WHERE acct.AccountingTreatmentID IN (100323, 100326, 100120, 100009, 100121)
		AND cont.Active = 1
	GROUP BY acct.AccountingTreatmentID, cont.AccountCode COLLATE Latin1_General_CI_AI, cont.Multiplier, cust.LegalEntity COLLATE Latin1_General_CI_AI, cont.LegalEntity COLLATE Latin1_General_CI_AI, UPPER(cust.SourceSystem COLLATE Latin1_General_CI_AI)
	) 

SELECT AccountingPeriod = A.AccountingPeriod
	,AccountingTreatmentID = A.AccountingTreatmentID
	,AccountCode = A.AccountCode
	,MBU = CASE WHEN A.L01 IN ('DPR','DCS','DCI') THEN 'USC'
				ELSE A.MBU
				END
	,L01 = CASE WHEN A.L01 IN ('DPR','DCS','DCI') THEN 'USP'
				ELSE A.L01
				END
	,L02 = A.L02
	,L03 = A.L03
	,L04 = A.L04
	,L05 = A.L05
	,L06 = A.L06
	,L07 = A.L07
	,L08 = A.L08
	,L09 = A.L09
	,L10 = A.L10
	,OriginalCurrencyCode = CAST(A.OriginalCurrencyCode AS VARCHAR(3))
	,ReportingCurrencyCode = CAST(A.ReportingCurrencyCode AS VARCHAR(3))
	,SourceSystem = CAST(A.SourceSystem AS VARCHAR(10))
	,AmountUSD = CAST(ISNULL(SUM(CASE
		WHEN A.AccountingTreatmentID IN (900120, 100120)
			THEN A.Ceded_Reserves_OSLR_AmountUSD
		WHEN A.AccountingTreatmentID IN (900121, 100121)
			THEN A.Ceded_Reserves_LAE_AmountUSD
		WHEN A.AccountingTreatmentID IN (900514, 100009)
				AND A.AccountCode IN ('20101', '50501')
			THEN A.Reserves_OSLR_AmountUSD
		WHEN A.AccountingTreatmentID IN (900515, 100009)
				AND A.AccountCode IN ('20151', '50551')
			THEN A.LAE_Reserves_AmountUSD
		WHEN A.AccountingTreatmentID = 100323
				AND A.AccountCode IN ('20101', '50501')
			THEN A.Reserves_OSLR_OB_AmountUSD
		WHEN A.AccountingTreatmentID = 100323
				AND A.AccountCode IN ('20151', '50551')
			THEN A.Reserves_LAE_OB_AmountUSD
		WHEN A.AccountingTreatmentID = 100326
				AND A.AccountCode IN ('14601', '50701')
			THEN A.Ceded_Reserves_OSLR_AmountUSD * -1
		WHEN A.AccountingTreatmentID = 100326
				AND A.AccountCode IN ('14651', '50751')
			THEN A.Ceded_Reserves_LAE_AmountUSD * -1
		ELSE 0
		END), 0) AS DECIMAL(19,2))
	,AmountOrig = CAST(ISNULL(SUM(CASE
		WHEN A.AccountingTreatmentID IN (900120, 100120)
			THEN A.Ceded_Reserves_OSLR_AmountOrig
		WHEN A.AccountingTreatmentID IN (900121, 100121)
			THEN A.Ceded_Reserves_LAE_AmountOrig
		WHEN A.AccountingTreatmentID IN (900514, 100009)
				AND A.AccountCode IN ('20101', '50501')
			THEN A.Reserves_OSLR_AmountOrig
		WHEN A.AccountingTreatmentID IN (900515, 100009)
				AND A.AccountCode IN ('20151', '50551')
			THEN A.LAE_Reserves_AmountOrig
		WHEN A.AccountingTreatmentID = 100323
				AND A.AccountCode IN ('20101', '50501')
			THEN A.Reserves_OSLR_OB_AmountOrig
		WHEN A.AccountingTreatmentID = 100323
				AND A.AccountCode IN ('20151', '50551')
			THEN A.Reserves_LAE_OB_AmountOrig
		WHEN A.AccountingTreatmentID = 100326
				AND A.AccountCode IN ('14601', '50701')
			THEN A.Ceded_Reserves_OSLR_AmountOrig * -1
		WHEN A.AccountingTreatmentID = 100326
				AND A.AccountCode IN ('14651', '50751')
			THEN A.Ceded_Reserves_LAE_AmountOrig * -1
		ELSE 0
		END), 0) AS DECIMAL(19,2))
	,AmountRPT = CAST(ISNULL(SUM(CASE
		WHEN A.AccountingTreatmentID IN (900120, 100120)
			THEN A.Ceded_Reserves_OSLR_AmountRpt
		WHEN A.AccountingTreatmentID IN (900121, 100121)
			THEN A.Ceded_Reserves_LAE_AmountRpt
		WHEN A.AccountingTreatmentID IN (900514, 100009)
				AND A.AccountCode IN ('20101', '50501')
			THEN A.Reserves_OSLR_AmountRpt
		WHEN A.AccountingTreatmentID IN (900515, 100009)
				AND A.AccountCode IN ('20151', '50551')
			THEN A.LAE_Reserves_AmountRpt
		WHEN A.AccountingTreatmentID = 100323
				AND A.AccountCode IN ('20101', '50501')
			THEN A.Reserves_OSLR_OB_AmountRpt
		WHEN A.AccountingTreatmentID = 100323
				AND A.AccountCode IN ('20151', '50551')
			THEN A.Reserves_LAE_OB_AmountRpt
		WHEN A.AccountingTreatmentID = 100326
				AND A.AccountCode IN ('14601', '50701')
			THEN A.Ceded_Reserves_OSLR_AmountRpt * -1
		WHEN A.AccountingTreatmentID = 100326
				AND A.AccountCode IN ('14651', '50751')
			THEN A.Ceded_Reserves_LAE_AmountRpt * -1
		ELSE 0
		END), 0) AS DECIMAL(19,2))	

		,AmountValue4 = CAST(ISNULL(SUM(CASE
		WHEN A.AccountingTreatmentID IN (900120, 100120)
			THEN A.Ceded_Reserves_OSLR_AmountValue4
		WHEN A.AccountingTreatmentID IN (900121, 100121)
			THEN A.Ceded_Reserves_LAE_AmountValue4
		WHEN A.AccountingTreatmentID IN (900514, 100009)
				AND A.AccountCode IN ('20101', '50501')
			THEN A.Reserves_OSLR_AmountValue4
		WHEN A.AccountingTreatmentID IN (900515, 100009)
				AND A.AccountCode IN ('20151', '50551')
			THEN A.LAE_Reserves_AmountValue4
		WHEN A.AccountingTreatmentID = 100323
				AND A.AccountCode IN ('20101', '50501')
			THEN A.Reserves_OSLR_OB_AmountValue4
		WHEN A.AccountingTreatmentID = 100323
				AND A.AccountCode IN ('20151', '50551')
			THEN A.Reserves_LAE_OB_AmountValue4
		WHEN A.AccountingTreatmentID = 100326
				AND A.AccountCode IN ('14601', '50701')
			THEN A.Ceded_Reserves_OSLR_AmountValue4 * -1
		WHEN A.AccountingTreatmentID = 100326
				AND A.AccountCode IN ('14651', '50751')
			THEN A.Ceded_Reserves_LAE_AmountValue4 * -1
		ELSE 0
		END), 0) AS DECIMAL(19,2))	

FROM (
	SELECT AccountingPeriod = CONVERT(Varchar(4), YEAR(x.accounting_period_date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(x.accounting_period_date)), 2)
		,AccountingTreatmentID = am.AccountingTreatmentID
		,AccountCode = am.AccountCode
		,MBU = x.MBU
		,L01 = x.L01
		,L02 = x.L02
		,L03 = x.L03
		,L04 = x.L04
		,L05 = x.L05
		,L06 = x.L06
		,L07 = x.L07
		,L08 = x.L08
		,L09 = x.L09
		,L10 = x.L10
		,OriginalCurrencyCode = x.ORIG_CURR_CD
		,ReportingCurrencyCode =  x.RPTCURR1_CD
									  
		,SourceSystem = COALESCE(x.CLAIM_SOURCE, x.UW_POLICY_SOURCE)
		,Reserves_OSLR_AmountUSD = CAST(CAST(CASE WHEN OSStatusNotUnconfirmed = 1
					AND x.INDSALSUBNonZero = 1 THEN (ISNULL(x.CLM_IND_RES_ORIG, 0) * x.ExchangeRate + x.CLM_SAL_RES_USD_CALC + x.CLM_SUB_RES_USD_CALC) ELSE 0 END AS DECIMAL(15, 2)) * AM.Multiplier * CASE WHEN AM.AccountingTreatmentID = 100009 THEN -1 ELSE 1 END AS DECIMAL(19,2))
		,Reserves_OSLR_AmountOrig = CAST(CAST((CASE WHEN OSStatusNotUnconfirmed = 1
					AND x.INDSALSUBNonZero = 1 THEN (ISNULL(CLM_RES_ORIG, 0)) ELSE 0 END) AS DECIMAL(15, 2)) * AM.Multiplier * CASE WHEN AM.AccountingTreatmentID = 100009 THEN -1 ELSE 1 END AS DECIMAL(19,2))
		,Reserves_OSLR_AmountRpt = CAST(((CAST((CASE WHEN OSStatusNotUnconfirmed = 1
					AND x.INDSALSUBNonZero = 1 THEN ISNULL(x.CLM_RES_ORIG, 0) ELSE 0 END) AS DECIMAL(15, 2)) * AM.Multiplier * CASE WHEN AM.AccountingTreatmentID = 100009 THEN -1 ELSE 1 END) * RPTCURR1) AS DECIMAL(19,2))
		,Reserves_OSLR_AmountValue4 = CAST(((CAST((CASE WHEN OSStatusNotUnconfirmed = 1
					AND x.INDSALSUBNonZero = 1 THEN ISNULL(x.CLM_RES_ORIG, 0) ELSE 0 END) AS DECIMAL(15, 2)) * AM.Multiplier * CASE WHEN AM.AccountingTreatmentID = 100009 THEN -1 ELSE 1 END) * RPTCURR2) AS DECIMAL(19,2))
		
		,Ceded_Reserves_OSLR_AmountUSD = CAST((CAST(ISNULL(CASE WHEN BENotRetained = 1
					AND x.END_DATE = '12/31/9999'
					AND x.MovementTypeALAIND IN ('IND') THEN x.clm_res_ri_usd_GL_monthly ELSE 0 END, 0) AS DECIMAL(15, 3)) * AM.Multiplier * -1) AS DECIMAL(19,2))
		,Ceded_Reserves_OSLR_AmountOrig = CAST((CAST(ISNULL(CASE WHEN BENotRetained = 1
					AND x.END_DATE = '12/31/9999'
					AND x.MovementTypeALAIND IN ('IND') THEN x.CLM_RES_RI_ORIG ELSE 0 END, 0) AS DECIMAL(15, 3)) * AM.Multiplier * -1) AS DECIMAL(19,2))
		,Ceded_Reserves_OSLR_AmountRpt = CAST(CAST((ISNULL(CASE WHEN BENotRetained = 1
					AND x.END_DATE = '12/31/9999'
					AND x.MovementTypeALAIND IN ('IND') THEN x.CLM_RES_RI_ORIG ELSE 0 END, 0) * RPTCURR1) AS DECIMAL(15, 3)) * AM.Multiplier * -1 AS DECIMAL(19,2))
		,Ceded_Reserves_OSLR_AmountValue4 = CAST(CAST((ISNULL(CASE WHEN BENotRetained = 1
					AND x.END_DATE = '12/31/9999'
					AND x.MovementTypeALAIND IN ('IND') THEN x.CLM_RES_RI_ORIG ELSE 0 END, 0) * RPTCURR2) AS DECIMAL(15, 3)) * AM.Multiplier * -1 AS DECIMAL(19,2))
		
		,LAE_Reserves_AmountUSD = CAST(CAST(CASE WHEN AuthStatusNotUnauthorised = 1
					AND x.ALAEDEFEXPLEGLITNonZero = 1 THEN (ISNULL(CLM_ALAE_RES_USD_CALC, 0) + ISNULL(CLM_DEF_RES_USD_CALC, 0) + ISNULL(CLM_EXP_RES_USD_CALC, 0) + ISNULL(CLM_LEG_RES_USD_CALC, 0) + ISNULL(CLM_LIT_RES_USD_CALC, 0)) ELSE 0 END AS DECIMAL(15, 2)) * AM.Multiplier * CASE WHEN AM.AccountingTreatmentID = 100009 THEN -1 ELSE 1 END AS DECIMAL(19,2))
		,LAE_Reserves_AmountOrig = CAST(CAST((CASE WHEN AuthStatusNotUnauthorised = 1
					AND x.ALAEDEFEXPLEGLITNonZero = 1 THEN (ISNULL(CLM_RES_ORIG, 0) - CASE WHEN x.INDRESEqualsEXPRES = 1 THEN CLM_EXP_RES_ORIG ELSE 0 END) ELSE 0 END) AS DECIMAL(15, 2)) * AM.Multiplier * CASE WHEN AM.AccountingTreatmentID = 100009 THEN -1 ELSE 1 END AS DECIMAL(19,2))
		,LAE_Reserves_AmountRpt = ((CAST((ISNULL(CASE WHEN AuthStatusNotUnauthorised = 1
					AND x.ALAEDEFEXPLEGLITNonZero = 1 THEN (ISNULL(CLM_RES_ORIG, 0) - CASE WHEN x.INDRESEqualsEXPRES = 1 THEN CLM_EXP_RES_ORIG ELSE 0 END) ELSE 0 END, 0)) AS DECIMAL(15, 2)) * AM.Multiplier * CASE WHEN AM.AccountingTreatmentID = 100009 THEN -1 ELSE 1 END) * RPTCURR1)
		,LAE_Reserves_AmountValue4 = ((CAST((ISNULL(CASE WHEN AuthStatusNotUnauthorised = 1
					AND x.ALAEDEFEXPLEGLITNonZero = 1 THEN (ISNULL(CLM_RES_ORIG, 0) - CASE WHEN x.INDRESEqualsEXPRES = 1 THEN CLM_EXP_RES_ORIG ELSE 0 END) ELSE 0 END, 0)) AS DECIMAL(15, 2)) * AM.Multiplier * CASE WHEN AM.AccountingTreatmentID = 100009 THEN -1 ELSE 1 END) * RPTCURR2)
		
		,Ceded_Reserves_LAE_AmountUSD = CAST((CAST(ISNULL(CASE WHEN BENotRetained = 1
					AND x.END_DATE = '12/31/9999'
					AND x.MovementTypeALAIND IN ('ALA') THEN x.clm_res_ri_usd_GL_monthly ELSE 0 END, 0) AS DECIMAL(15, 3)) * AM.Multiplier * -1) AS DECIMAL(19,2))
		,Ceded_Reserves_LAE_AmountOrig = CAST((CAST(ISNULL(CASE WHEN BENotRetained = 1
					AND x.END_DATE = '12/31/9999'
					AND x.MovementTypeALAIND IN ('ALA') THEN x.CLM_RES_RI_ORIG ELSE 0 END, 0) AS DECIMAL(15, 3)) * AM.Multiplier * -1) AS DECIMAL(19,2))
		,Ceded_Reserves_LAE_AmountRpt = CAST(CAST((ISNULL(CASE WHEN BENotRetained = 1
					AND x.END_DATE = '12/31/9999'
					AND x.MovementTypeALAIND IN ('ALA') THEN x.CLM_RES_RI_ORIG ELSE 0 END, 0) * RPTCURR1) AS DECIMAL(15, 3)) * AM.Multiplier * -1 AS DECIMAL(19,2))		
		,Ceded_Reserves_LAE_AmountValue4 = CAST(CAST((ISNULL(CASE WHEN BENotRetained = 1
					AND x.END_DATE = '12/31/9999'
					AND x.MovementTypeALAIND IN ('ALA') THEN x.CLM_RES_RI_ORIG ELSE 0 END, 0) * RPTCURR2) AS DECIMAL(15, 3)) * AM.Multiplier * -1 AS DECIMAL(19,2))		
		
		,Reserves_OSLR_OB_AmountUSD = CAST(CAST((CASE WHEN CededMasterPolicy9033237 = 1
					AND DirectMasterPolicyStartsL = 1
					AND x.MovementTypeALAIND IN ('IND') THEN x.CLM_RES_ORIG ELSE 0 END * x.ExchangeRate * AM.Multiplier * -1) AS DECIMAL(20, 2)) AS DECIMAL(19,2))
		,Reserves_OSLR_OB_AmountOrig = CAST(CASE WHEN CededMasterPolicy9033237 = 1
					AND DirectMasterPolicyStartsL = 1
					AND OSStatusNotUnconfirmed = 1 THEN x.CLM_IND_RES_ORIG ELSE 0 END * AM.Multiplier * -1 AS DECIMAL(19,2))
		,Reserves_OSLR_OB_AmountRpt = CAST(CONVERT(DECIMAL(15, 3), CASE WHEN CededMasterPolicy9033237 = 1
					AND DirectMasterPolicyStartsL = 1
					AND x.MovementTypeALAIND IN ('IND') THEN x.CLM_RES_ORIG ELSE 0 END * AM.Multiplier * -1 * RPTCURR1) AS DECIMAL(19,2))
		,Reserves_OSLR_OB_AmountValue4 = CAST(CONVERT(DECIMAL(15, 3), CASE WHEN CededMasterPolicy9033237 = 1
					AND DirectMasterPolicyStartsL = 1
					AND x.MovementTypeALAIND IN ('IND') THEN x.CLM_RES_ORIG ELSE 0 END * AM.Multiplier * -1 * RPTCURR2) AS DECIMAL(19,2))
		
		,Reserves_LAE_OB_AmountUSD = CAST(CAST((CASE WHEN CededMasterPolicy9033237 = 1
					AND DirectMasterPolicyStartsL = 1
					AND x.MovementTypeALAIND IN ('ALA') THEN x.CLM_RES_ORIG ELSE 0 END * x.ExchangeRate * AM.Multiplier * -1) AS DECIMAL(20, 2)) AS DECIMAL(19,2))
		,Reserves_LAE_OB_AmountOrig = CAST(CASE WHEN CededMasterPolicy9033237 = 1
					AND DirectMasterPolicyStartsL = 1
					AND AuthStatusNotUnauthorised = 1 THEN x.CLM_RES_ORIG - CLM_IND_RES_ORIG ELSE 0 END * AM.Multiplier * -1 AS DECIMAL(19,2))
		,Reserves_LAE_OB_AmountRpt = CAST(CONVERT(DECIMAL(15, 3), CASE WHEN CededMasterPolicy9033237 = 1
					AND DirectMasterPolicyStartsL = 1
					AND x.MovementTypeALAIND IN ('ALA') THEN x.CLM_RES_ORIG ELSE 0 END * AM.Multiplier * -1 * RPTCURR1) AS DECIMAL(19,2))
		,Reserves_LAE_OB_AmountValue4 = CAST(CONVERT(DECIMAL(15, 3), CASE WHEN CededMasterPolicy9033237 = 1
					AND DirectMasterPolicyStartsL = 1
					AND x.MovementTypeALAIND IN ('ALA') THEN x.CLM_RES_ORIG ELSE 0 END * AM.Multiplier * -1 * RPTCURR2) AS DECIMAL(19,2))
		
		,Ceded_Reserves_OSLR_OB_AmountUSD = CAST(CAST((CASE WHEN DirectMasterPolicyStartsL = 1
					AND x.ClaimTxnHeaderLikeProcedeRIR = 1 THEN x.CLM_RES_RI_ORIG ELSE 0 END * x.ExchangeRate * AM.Multiplier) AS DECIMAL(20, 2)) AS DECIMAL(19,2))
		,Ceded_Reserves_OSLR_OB_AmountOrig = CAST(CASE WHEN DirectMasterPolicyStartsL = 1
					AND x.ClaimTxnHeaderLikeProcedeRIR = 1 THEN x.CLM_RES_RI_ORIG ELSE 0 END * AM.Multiplier AS DECIMAL(19,2))
		,Ceded_Reserves_OSLR_OB_AmountRpt = CAST(CONVERT(DECIMAL(15, 3), CASE WHEN DirectMasterPolicyStartsL = 1
					AND x.ClaimTxnHeaderLikeProcedeRIR = 1 THEN x.CLM_RES_RI_ORIG ELSE 0 END * AM.Multiplier * RPTCURR1) AS DECIMAL(19,2))
		,Ceded_Reserves_OSLR_OB_AmountValue4 = CAST(CONVERT(DECIMAL(15, 3), CASE WHEN DirectMasterPolicyStartsL = 1
					AND x.ClaimTxnHeaderLikeProcedeRIR = 1 THEN x.CLM_RES_RI_ORIG ELSE 0 END * AM.Multiplier * RPTCURR2) AS DECIMAL(19,2))
	FROM (
		SELECT RDC.accounting_period_date
			,RDC.MBU
			,RDC.L01
			,RDC.L02
			,RDC.L03
			,RDC.L04
			,RDC.L05
			,RDC.L06
			,RDC.L07
			,RDC.L08
			,RDC.L09
			,RDC.L10
			,RDC.UW_POLICY_SOURCE
			,MCE.CLAIM_SOURCE
			,ORGCUR.ORIG_CURR_CD
			,RDC.RPTCURR1_CD
			,INDRESNonZero = CAST(CASE WHEN CLM_IND_RES_USD != 0 THEN 1 ELSE 0 END AS BIT)
			,INDRESEqualsEXPRES = CAST(CASE WHEN CLM_IND_RES_ORIG = CLM_EXP_RES_ORIG THEN 1 ELSE 0 END AS BIT)
			,ALAEDEFEXPLEGLITNonZero = CAST(CASE WHEN CAST((ISNULL(CLM_ALAE_RES_USD_CALC, 0) + ISNULL(CLM_DEF_RES_USD_CALC, 0) + ISNULL(CLM_EXP_RES_USD_CALC, 0) + ISNULL(CLM_LEG_RES_USD_CALC, 0) + ISNULL(CLM_LIT_RES_USD_CALC, 0)) AS DECIMAL(15, 3)) != 0 THEN 1 ELSE 0 END AS BIT)
			,INDSALSUBNonZero = CAST(CASE WHEN RDC.CLM_IND_RES_USD_CALC + RDC.CLM_SAL_RES_USD_CALC + RDC.CLM_SUB_RES_USD_CALC != 0 THEN 1 ELSE 0 END AS BIT)
			,OSStatusNotUnconfirmed = CAST(CASE WHEN MapOS.OS_STATUS_NAME != 'O/S Unconfirmed' THEN 1 ELSE 0 END AS BIT)
			,CLM_IND_RES_USD_CALC = SUM(RDC.CLM_IND_RES_USD_CALC)
			,CLM_SAL_RES_USD_CALC = SUM(RDC.CLM_SAL_RES_USD_CALC)
			,CLM_SUB_RES_USD_CALC = SUM(RDC.CLM_SUB_RES_USD_CALC)
			,CLM_IND_RES_RI_USD = SUM(RDC.CLM_IND_RES_RI_USD)
			,CLM_IND_RES_RI_ORIG = SUM(RDC.CLM_IND_RES_RI_ORIG)
			,CLM_IND_RES_USD = SUM(RDC.CLM_IND_RES_USD)
			,CLM_IND_RES_ORIG = SUM(RDC.CLM_IND_RES_ORIG)
			,CLM_RES_ORIG = SUM(RDC.CLM_RES_ORIG)
			,clm_res_ri_usd_GL_monthly = SUM(RDC.clm_res_ri_usd_GL_monthly)
			,CLM_RES_RI_ORIG = SUM(RDC.CLM_RES_RI_ORIG)
			,CLM_ALAE_RES_USD_CALC = SUM(RDC.CLM_ALAE_RES_USD_CALC)
			,CLM_DEF_RES_USD_CALC = SUM(RDC.CLM_DEF_RES_USD_CALC)
			,CLM_EXP_RES_USD_CALC = SUM(RDC.CLM_EXP_RES_USD_CALC)
			,CLM_EXP_RES_ORIG = SUM(RDC.CLM_EXP_RES_ORIG)
			,CLM_LEG_RES_USD_CALC = SUM(RDC.CLM_LEG_RES_USD_CALC)
			,CLM_LIT_RES_USD_CALC = SUM(RDC.CLM_LIT_RES_USD_CALC)
			,CLM_SAL_RES_RI_USD = SUM(RDC.CLM_SAL_RES_RI_USD)
			,CLM_SAL_RES_RI_ORIG = SUM(RDC.CLM_SAL_RES_RI_ORIG)
			,CLM_SAL_RES_USD = SUM(RDC.CLM_SAL_RES_USD)
			,CLM_SAL_RES_ORIG = SUM(RDC.CLM_SAL_RES_ORIG)
			,CLM_SUB_RES_RI_USD = SUM(RDC.CLM_SUB_RES_RI_USD)
			,CLM_SUB_RES_RI_ORIG = SUM(RDC.CLM_SUB_RES_RI_ORIG)
			,CLM_SUB_RES_USD = SUM(RDC.CLM_SUB_RES_USD)
			,CLM_SUB_RES_ORIG = SUM(RDC.CLM_SUB_RES_ORIG)
			,CLM_ALAE_RES_USD = SUM(RDC.CLM_ALAE_RES_USD)
			,CLM_ALAE_RES_ORIG = SUM(RDC.CLM_ALAE_RES_ORIG)
			,CLM_ALAE_RES_RI_USD = SUM(RDC.CLM_ALAE_RES_RI_USD)
			,CLM_ALAE_RES_RI_ORIG = SUM(RDC.CLM_ALAE_RES_RI_ORIG)
			,CLM_DEF_RES_USD = SUM(RDC.CLM_DEF_RES_USD)
			,CLM_DEF_RES_ORIG = SUM(RDC.CLM_DEF_RES_ORIG)
			,CLM_DEF_RES_RI_USD = SUM(RDC.CLM_DEF_RES_RI_USD)
			,CLM_DEF_RES_RI_ORIG = SUM(RDC.CLM_DEF_RES_RI_ORIG)
			,CLM_EXP_RES_RI_USD = SUM(RDC.CLM_EXP_RES_RI_USD)
			,CLM_EXP_RES_USD = SUM(RDC.CLM_EXP_RES_USD)
			,CLM_EXP_RES_RI_ORIG = SUM(RDC.CLM_EXP_RES_RI_ORIG)
			,CLM_LIT_RES_USD = SUM(RDC.CLM_LIT_RES_USD)
			,CLM_LIT_RES_ORIG = SUM(RDC.CLM_LIT_RES_ORIG)
			,CLM_LIT_RES_RI_USD = SUM(RDC.CLM_LIT_RES_RI_USD)
			,CLM_LIT_RES_RI_ORIG = SUM(RDC.CLM_LIT_RES_RI_ORIG)
			,CLM_LEG_RES_USD = SUM(RDC.CLM_LEG_RES_USD)
			,CLM_LEG_RES_ORIG = SUM(RDC.CLM_LEG_RES_ORIG)
			,CLM_LEG_RES_RI_USD = SUM(RDC.CLM_LEG_RES_RI_USD)
			,CLM_LEG_RES_RI_ORIG = SUM(RDC.CLM_LEG_RES_RI_ORIG)
			,CededMasterPolicy9033237 = CAST(CASE WHEN CEDED_MSTR_PLCY_OID = '9033237' THEN 1 ELSE 0 END AS BIT)
			,DirectMasterPolicyStartsL = CAST(CASE WHEN DIRECT_MSTR_PLCY_OID LIKE 'L%' THEN 1 ELSE 0 END AS BIT)
			,ClaimTxnHeaderLikeProcedeRIR = CAST(CASE WHEN RDC.CLM_TXN_HDR LIKE 'PROCEDE-RIR%' THEN 1 ELSE 0 END AS BIT)
			,fxrate.ExchangeRate
			,RDC.RPTCURR1
			,RDC.RPTCURR2
			,BENotRetained = CAST(CASE WHEN ARF.BE_NAME = 'Not Retained' THEN 1 ELSE 0 END AS BIT)
			,ARF.END_DATE
			,AuthStatusNotUnauthorised = CAST(CASE WHEN AUTH.AUTH_STATUS_NAME != 'Un-Authorised' THEN 1 ELSE 0 END AS BIT)
			,MovementTypeALAIND = CASE WHEN ACT2.CLM_MVMT_TYP2_CD IN ('DEF', 'LEG', 'LIT', 'EXP', 'ALA') THEN 'ALA' WHEN ACT2.CLM_MVMT_TYP2_CD IN ('SUB', 'SAL') THEN 'IND' ELSE 'IND' END
		FROM EDW_PREPROD.dbo.MAP_CLM_EDW MCE
		INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
			ON RDC.CLM_SECT_OID = MCE.BE_ID
			AND RDC.L03 != 'ZZZ'
		LEFT JOIN OrigCur ORGCUR
			ON ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
		INNER JOIN EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2_EDW ACT2
			ON ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
		LEFT JOIN EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG_EDW ARF
			ON ARF.BE_ID = RDC.AMOUNT_RETAINED_FLAG_OID
		INNER JOIN EDW_PREPROD.dbo.MAP_OS_STATUS MapOS
			ON rdc.OS_STATUS_OID = MapOS.BE_ID
				AND mapos.END_DATE = '9999-12-31'
		LEFT JOIN EDW_PREPROD.dbo.MAP_AUTH_STATUS AUTH
			ON RDC.AUTH_STATUS_OID = AUTH.BE_ID
				AND AUTH.END_DATE = '9999-12-31'
		LEFT JOIN FXRate fxrate
			ON fxrate.ISOCode = ORGCUR.ORIG_CURR_CD
				AND fxrate.ExchangeDate = accounting_period_date
		WHERE MCE.CLM_MSTR_REF != '-9999'
			AND MCE.CLM_SECT != '$NOOID'
			AND ACT2.END_DATE = '12/31/9999'
			AND ACT2.CLM_MVMT_TYP2_CD != '-9999'
		GROUP BY RDC.accounting_period_date
			,RDC.MBU
			,RDC.L01
			,RDC.L02
			,RDC.L03
			,RDC.L04
			,RDC.L05
			,RDC.L06
			,RDC.L07
			,RDC.L08
			,RDC.L09
			,RDC.L10
			,RDC.UW_POLICY_SOURCE
			,MCE.CLAIM_SOURCE
			,ORGCUR.ORIG_CURR_CD
			,RPTCURR1_CD
			,CAST(CASE WHEN CLM_IND_RES_USD != 0 THEN 1 ELSE 0 END AS BIT)
			,CAST(CASE WHEN CLM_IND_RES_ORIG = CLM_EXP_RES_ORIG THEN 1 ELSE 0 END AS BIT)
			,CAST(CASE WHEN CAST((ISNULL(CLM_ALAE_RES_USD_CALC, 0) + ISNULL(CLM_DEF_RES_USD_CALC, 0) + ISNULL(CLM_EXP_RES_USD_CALC, 0) + ISNULL(CLM_LEG_RES_USD_CALC, 0) + ISNULL(CLM_LIT_RES_USD_CALC, 0)) AS DECIMAL(15, 3)) != 0 THEN 1 ELSE 0 END AS BIT)
			,CAST(CASE WHEN RDC.CLM_IND_RES_USD_CALC + RDC.CLM_SAL_RES_USD_CALC + RDC.CLM_SUB_RES_USD_CALC != 0 THEN 1 ELSE 0 END AS BIT)
			,CAST(CASE WHEN MapOS.OS_STATUS_NAME != 'O/S Unconfirmed' THEN 1 ELSE 0 END AS BIT)
			,CAST(CASE WHEN CEDED_MSTR_PLCY_OID = '9033237' THEN 1 ELSE 0 END AS BIT)
			,CAST(CASE WHEN DIRECT_MSTR_PLCY_OID LIKE 'L%' THEN 1 ELSE 0 END AS BIT)
			,CAST(CASE WHEN RDC.CLM_TXN_HDR LIKE 'PROCEDE-RIR%' THEN 1 ELSE 0 END AS BIT)
			,fxrate.ExchangeRate
			,RDC.RPTCURR1
			,RDC.RPTCURR2
			,CAST(CASE WHEN ARF.BE_NAME = 'Not Retained' THEN 1 ELSE 0 END AS BIT)
			,ARF.END_DATE
			,CAST(CASE WHEN AUTH.AUTH_STATUS_NAME != 'Un-Authorised' THEN 1 ELSE 0 END AS BIT)
			,CASE WHEN ACT2.CLM_MVMT_TYP2_CD IN ('DEF', 'LEG', 'LIT', 'EXP', 'ALA') THEN 'ALA' WHEN ACT2.CLM_MVMT_TYP2_CD IN ('SUB', 'SAL') THEN 'IND' ELSE 'IND' END
		) x
	INNER JOIN AccountingTreatments AM
		ON AM.LegalEntity = x.MBU
			AND AM.PolicySource = COALESCE(x.UW_POLICY_SOURCE, x.CLAIM_SOURCE)
	) A
WHERE A.L03 != 'ZZZ'
GROUP BY A.AccountingPeriod
, A.AccountingTreatmentID
, A.AccountCode
, A.SourceSystem
, A.MBU, A.L01, A.L02, A.L03, A.L04, A.L05, A.L06, A.L07, A.L08, A.L09, A.L10, A.OriginalCurrencyCode, A.ReportingCurrencyCode
UNION ALL
SELECT AccountingPeriod = CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
	,AccountingTreatmentID = am.AccountingTreatmentID
	,AccountCode = am.accountcode
	,MBU = MBU
	,L01 = L01
	,L02 = L02
	,L03 = L03
	,L04 = L04
	,L05 = L05
	,L06 = L06
	,L07 = L07
	,L08 = L08
	,L09 = L09
	,L10 = L10
	,OriginalCurrencyCode = CAST(K1CURRENCY_CODE AS VARCHAR(3))
	,ReportingCurrencyCode = CAST(RPTCURR1_CD AS VARCHAR(3))
									  	
	,SourceSystem = CAST('TIRS' AS VARCHAR(10))
	,AmountUSD = CAST(CAST(ISNULL(SUM(Ceded_OSLR_USD * AM.Multiplier), 0) AS DECIMAL(19,2)) AS DECIMAL(19,2))
	,AmountOrig = CAST(ISNULL(SUM(Ceded_OSLR_OC * AM.Multiplier), 0) AS DECIMAL(19,2))
	,AmountRpt = CAST(ISNULL(SUM(((RDU.Ceded_OSLR_OC * AM.Multiplier) * RPTCURR1)), 0) AS DECIMAL(19,2))
	,AmountValue4 = CAST(ISNULL(SUM(((RDU.Ceded_OSLR_OC * AM.Multiplier) * RPTCURR2)), 0) AS DECIMAL(19,2))
FROM EDW_PREPROD.dbo.V_AT_TIRS_Ceded_OSLR RDU
INNER JOIN accounting.[at].UTF_Get_AT_Meta(900459, 'TIRS') AM
	ON AM.LegalEntity COLLATE Latin1_General_CI_AI = RDU.MBU
WHERE (Ceded_OSLR_USD != 0
	OR Ceded_OSLR_OC != 0)
	AND gd1 LIKE 'TIRS%'
GROUP BY CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
, am.AccountingTreatmentID
, am.accountcode, MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, K1CURRENCY_CODE,RPTCURR1_CD
UNION ALL
SELECT AccountingPeriod = CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
	,AccountingTreatmentID = am.AccountingTreatmentID
	,AccountCode = am.accountcode
	,MBU = MBU
	,L01 = L01
	,L02 = L02
	,L03 = L03
	,L04 = L04
	,L05 = L05
	,L06 = L06
	,L07 = L07
	,L08 = L08
	,L09 = L09
	,L10 = L10
	,OriginalCurrencyCode = CAST(K1CURRENCY_CODE AS VARCHAR(3))
	,ReportingCurrencyCode = CAST(RPTCURR1_CD AS VARCHAR(3))
									  
	,SourceSystem = CAST('TIRS' AS VARCHAR(10))
	,AmountUSD = CAST(CAST(ISNULL(SUM(Ceded_OSLR_EXP_USD * AM.Multiplier), 0) AS DECIMAL(19,2)) AS DECIMAL(19,2))
	,AmountOrig = CAST(ISNULL(SUM(Ceded_OSLR_EXP_OC * AM.Multiplier), 0) AS DECIMAL(19,2))
	,AmountRpt = CAST(ISNULL(SUM(((RDU.Ceded_OSLR_EXP_OC * AM.Multiplier) * RPTCURR1)), 0) AS DECIMAL(19,2))
	,AmountValue4 = CAST(ISNULL(SUM(((RDU.Ceded_OSLR_EXP_OC * AM.Multiplier) * RPTCURR2)), 0) AS DECIMAL(19,2))
FROM EDW_PREPROD.dbo.V_AT_TIRS_Ceded_OSLR RDU
INNER JOIN accounting.[at].UTF_Get_AT_Meta(900463, 'TIRS') AM
	ON AM.LegalEntity COLLATE Latin1_General_CI_AI = RDU.MBU
WHERE (Ceded_OSLR_EXP_USD != 0
	OR Ceded_OSLR_EXP_OC != 0)
	AND gd1 LIKE 'TIRS%'
GROUP BY CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
, am.AccountingTreatmentID
, am.accountcode, MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, K1CURRENCY_CODE,RPTCURR1_CD
UNION ALL
SELECT AccountingPeriod = CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
	,AccountingTreatmentID = am.AccountingTreatmentID
	,AccountCode = am.AccountCode
	,MBU = MBU
	,L01 = L01
	,L02 = L02
	,L03 = L03
	,L04 = L04
	,L05 = L05
	,L06 = L06
	,L07 = L07
	,L08 = L08
	,L09 = L09
	,L10 = L10
	,OriginalCurrencyCode = CAST(K1CURRENCY_CODE AS VARCHAR(3))
	,ReportingCurrencyCode = CAST(RPTCURR1_CD AS VARCHAR(3))
									  
	,SourceSystem = CAST('TIRS' AS VARCHAR(10))
	,AmountUSD = CAST(CAST(ISNULL(SUM(OSLR_USD * AM.Multiplier), 0) AS DECIMAL(19,2)) AS DECIMAL(19,2))
	,AmountOrig = CAST(ISNULL(SUM(OSLR_OC * AM.Multiplier), 0) AS DECIMAL(19,2))
	,AmountRpt = CAST(ISNULL(SUM(((OSLR_OC * AM.Multiplier) * RPTCURR1)), 0) AS DECIMAL(19,2))
	,AmountValue4 = CAST(ISNULL(SUM(((OSLR_OC * AM.Multiplier) * RPTCURR2)), 0) AS DECIMAL(19,2))
FROM EDW_PREPROD.dbo.V_AT_TIRS_OSLR RDU
INNER JOIN (
	SELECT AccountingTreatmentID = acct.AccountingTreatmentID
		,AccountCode = cont.AccountCode COLLATE Latin1_General_CI_AI
		,SunGardAccountCode = cont.SunGardAccountCode COLLATE Latin1_General_CI_AI
		,CreditDebit = cont.CreditDebit
		,ContraCreditDebit = cont.ContraCreditDebit
		,Multiplier = cont.Multiplier
		,LegalEntity = cust.LegalEntity COLLATE Latin1_General_CI_AI
		,ControlL01 = cont.LegalEntity COLLATE Latin1_General_CI_AI
		,PolicySource = UPPER(cust.SourceSystem)
		,JournalType = cust.JournalType COLLATE Latin1_General_CI_AI
		,JournalTypeYE = cust.JournalTypeYE COLLATE Latin1_General_CI_AI
		,JournalSource = cust.JournalSource COLLATE Latin1_General_CI_AI
		,TransactionReference = cust.TransactionReference COLLATE Latin1_General_CI_AI
		,Description = cust.Description COLLATE Latin1_General_CI_AI
		,Frequency = cust.Frequency
	FROM accounting.[Admin].AccountingTreatmentCustomizations_V6 cust
	INNER JOIN accounting.[Admin].AccountingTreatment_V6 acct
		ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
	INNER JOIN accounting.[Admin].AccountingTreatmentControl_V6 cont
		ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
	WHERE acct.AccountingTreatmentID = '100428'
		AND cont.Active = 1
		AND cust.SourceSystem = 'TIRS'
	) AM
	ON AM.LegalEntity COLLATE Latin1_General_CI_AI = RDU.MBU
WHERE gd1 LIKE 'TIRS%'
GROUP BY CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
, am.AccountingTreatmentID
, am.AccountCode, MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, K1CURRENCY_CODE,RPTCURR1_CD
UNION ALL
SELECT AccountingPeriod = CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
	,AccountingTreatmentID = am.AccountingTreatmentID
	,AccountCode = am.AccountCode
	,MBU = MBU
	,L01 = L01
	,L02 = L02
	,L03 = L03
	,L04 = L04
	,L05 = L05
	,L06 = L06
	,L07 = L07
	,L08 = L08
	,L09 = L09
	,L10 = L10
	,OriginalCurrencyCode = CAST(K1CURRENCY_CODE AS VARCHAR(3))
	,ReportingCurrencyCode = CAST(RPTCURR1_CD AS VARCHAR(3))
									  
	,SourceSystem = CAST('TIRS' AS VARCHAR(10))
	,AmountUSD = CAST(CAST(ISNULL(SUM(OSLR_EXP_USD * AM.Multiplier), 0) AS DECIMAL(19,2)) AS DECIMAL(19,2))
	,AmountOrig = CAST(ISNULL(SUM(OSLR_EXP_OC * AM.Multiplier), 0) AS DECIMAL(19,2))
	,AmountRpt = CAST(ISNULL(SUM(((OSLR_EXP_OC * AM.Multiplier) * RPTCURR1)), 0) AS DECIMAL(19,2))
	,AmountValue4 = CAST(ISNULL(SUM(((OSLR_EXP_OC * AM.Multiplier) * RPTCURR2)), 0) AS DECIMAL(19,2))
FROM EDW_PREPROD.dbo.V_AT_TIRS_OSLR RDU
INNER JOIN (
	SELECT AccountingTreatmentID = acct.AccountingTreatmentID
		,AccountCode = cont.AccountCode COLLATE Latin1_General_CI_AI
		,SunGardAccountCode = cont.SunGardAccountCode COLLATE Latin1_General_CI_AI
		,CreditDebit = cont.CreditDebit
		,ContraCreditDebit = cont.ContraCreditDebit
		,Multiplier = cont.Multiplier
		,LegalEntity = cust.LegalEntity COLLATE Latin1_General_CI_AI
		,ControlL01 = cont.LegalEntity COLLATE Latin1_General_CI_AI
		,PolicySource = UPPER(cust.SourceSystem)
		,JournalType = cust.JournalType COLLATE Latin1_General_CI_AI
		,JournalTypeYE = cust.JournalTypeYE COLLATE Latin1_General_CI_AI
		,JournalSource = cust.JournalSource COLLATE Latin1_General_CI_AI
		,TransactionReference = cust.TransactionReference COLLATE Latin1_General_CI_AI
		,Description = cust.Description COLLATE Latin1_General_CI_AI
		,Frequency = cust.Frequency
	FROM accounting.[Admin].AccountingTreatmentCustomizations_V6 cust
	INNER JOIN accounting.[Admin].AccountingTreatment_V6 acct
		ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
	INNER JOIN accounting.[Admin].AccountingTreatmentControl_V6 cont
		ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
	WHERE acct.AccountingTreatmentID = '100435'
		AND cont.Active = 1
		AND cust.SourceSystem = 'TIRS'
	) AM
	ON AM.LegalEntity COLLATE Latin1_General_CI_AI = RDU.MBU
WHERE gd1 LIKE 'TIRS%'
GROUP BY CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
, am.AccountingTreatmentID
, am.AccountCode, MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, K1CURRENCY_CODE,RPTCURR1_CD
UNION ALL
SELECT AccountingPeriod = CONVERT(Varchar(4), YEAR(Reg_Date)) + '/' + RIGHT('0' + CONVERT(Varchar(2), MONTH(reg_date)), 2)
	,AccountingTreatmentID = am.AccountingTreatmentID
	,AccountCode = am.AccountCode
	,MBU = MBU
	,L01 = L01
	,L02 = L02
	,L03 = L03
	,L04 = L04
	,L05 = L05
	,L06 = L06
	,L07 = L07
	,L08 = L08
	,L09 = L09
	,L10 = L10
	,OriginalCurrencyCode = CAST(K1CURRENCY_CODE AS VARCHAR(3))
	,ReportingCurrencyCode = CAST(RPTCURR1_CD AS VARCHAR(3))
									  
	,SourceSystem = CAST('OPENBOX' AS VARCHAR(10))
	,AmountUSD = CAST(CAST(ISNULL(SUM(SUMMABLE_OS_LOSS_USD * AM.Multiplier * -1), 0) AS DECIMAL(19,2)) AS DECIMAL(19,2))
	,AmountOrig = CAST(ISNULL(SUM(SUMMABLE_OS_LOSS * AM.Multiplier * -1), 0) AS DECIMAL(19,2))
	,AmountRpt = CAST(ISNULL(SUM(((SUMMABLE_OS_LOSS * AM.Multiplier * -1) * RPTCURR1)), 0) AS DECIMAL(19,2))
	,AmountValue4 = CAST(ISNULL(SUM(((SUMMABLE_OS_LOSS * AM.Multiplier * -1) * RPTCURR2)), 0) AS DECIMAL(19,2))
FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS RDU
LEFT JOIN (SELECT distinct TIRS_CURRENCY_CODE, K1CURRENCY_CODE FROM EDW_PREPROD.dbo.EDW_TIRS_ROE) R on RDU.TIRS_ORIG_CURR_CD=R.TIRS_CURRENCY_CODE
INNER JOIN (
	SELECT AccountingTreatmentID = acct.AccountingTreatmentID
		,AccountCode = cont.AccountCode COLLATE Latin1_General_CI_AI
		,Multiplier = cont.Multiplier
		,LegalEntity = cust.LegalEntity COLLATE Latin1_General_CI_AI
		,ControlL01 = cont.LegalEntity COLLATE Latin1_General_CI_AI
		,PolicySource = UPPER(cust.SourceSystem)
	FROM accounting.[Admin].AccountingTreatmentCustomizations_V6 cust
	INNER JOIN accounting.[Admin].AccountingTreatment_V6 acct
		ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
	INNER JOIN accounting.[Admin].AccountingTreatmentControl_V6 cont
		ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
	WHERE acct.AccountingTreatmentID = '100329'
		AND cont.Active = 1
		AND cust.SourceSystem = 'OPENBOX'
		AND AccountCode IN ('20201', '50601')
	GROUP BY acct.AccountingTre
