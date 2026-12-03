-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_Load_SunGL_Staging_ULAE_Monthly_Key_OC


CREATE PROC [dbo].[sp_IBNR_Load_SunGL_Staging_ULAE_Monthly_Key_OC]
	@Period VARCHAR(7)
AS
BEGIN
SET NOCOUNT ON
/*
-- Update 2014-07-16	GE		Update to include policy number in ULAE table
-- Update 2015-11-11	Gray Eastaugh	Update to include GL6 and Original Currency fields
-- Update 2016-02-28	Gray Eastaugh	Update to use new loss pick logic
-- Update 2016-04-13	Gray Eastaugh	Update to correct YOA for Lloyds claims 
-- Update 2016-10-30	Gray Eastuagh	Update to recalc the L04 to correct for AY changes.
-- Update 2016-10-31	Gray Eastuagh	Update to use TransactionInsurerCode for Lloyds Flag to also pick up AWW policies
-- Update 2017-01-16	Gray Eastaugh	Update to loss picks for CANADA and Genius Int/London in Dragon for C22
-- Specific rule to exclude the CampFire L04 and act lob of Bermuda GC CM
-- Removal of ULAE Topside and optimiziation of Claims load to split out L04 recode

-- Exclude Premium source until we're live (Gray Sept 20-2019)
-- Include Premium source for Labuan (we're live)
-- Update logic for Premium sources to override AY/L04's prior to 2002 to be 2002 downstream
	2022-03-02		Gray Eastaugh	Code change to include Premium sources and also use reporting currency calculations for ULAE
	2023-04-22		Gray			Udpate to fix ebao source
	2023-04-38		Gray			Update to include AWW INT policies and loss picks	
*/

DECLARE @Period_Current_Quarter VARCHAR(10)		

SET @Period_Current_Quarter= CASE 
								WHEN CAST(RIGHT(@Period,2) AS INT) BETWEEN 1 AND 2 THEN CAST(CAST(LEFT(@Period,4) AS INT) -1 AS VARCHAR(4)) + '012'
								WHEN CAST(RIGHT(@Period,2) AS INT) BETWEEN 4 AND 5 THEN LEFT(@Period,5) + '03'
								WHEN CAST(RIGHT(@Period,2) AS INT) BETWEEN 7 AND 8 THEN LEFT(@Period,5) + '06'
								WHEN CAST(RIGHT(@Period,2) AS INT) BETWEEN 10 AND 11 THEN LEFT(@Period,5) + '09'
							 ELSE								
								@Period
							 END	

DECLARE @ReportingDateITD DATETIME=CAST((LEFT(@Period,4) + '-' + RIGHT(@Period,2) + '-01') AS DATETIME) 

DECLARE @Period_Current_Formatted VARCHAR(10)		-- The last month of the QTD (would need to be passed from the web app for Heather to run before quarter end with a different period)
SET @Period_Current_Formatted =LEFT(@Period,4) + '/' + RIGHT(@Period,2)--'2010/07'

DECLARE @PriorMonthQuarter VARCHAR(10)=@Period_Current_Quarter  -- This resolves the Monthly IBNR for month 1 and 2 as we don't want to subtract prior quarter monthly IBNR
IF RIGHT(@Period,2) IN ('01','02') 
BEGIN
	SET @PriorMonthQuarter='9999999' 
END



/* Check if the quarterly IBNR balance table needs to be reloaded*/
DECLARE @Worktable_Sunperiod INT=0
SELECT TOP 1 @Worktable_Sunperiod=ISNULL(sunperiod,0)  FROM ibnr.work.Ulae_Worktable_IBNR

IF CAST(@Period_Current_Quarter AS INT) > @Worktable_Sunperiod
BEGIN 
	
	TRUNCATE TABLE ibnr.work.Ulae_Worktable_IBNR

	INSERT INTO ibnr.work.Ulae_Worktable_IBNR
	(
	    SunPeriod,
	    AllocationSource,
	    AdhocAllocationFlag,
	    PolicySource,
	    LegalEntity,
	    ANAL_T1,
	    ANAL_T2,
	    AccidentYear,
	    AssumedDirectFlag,
	    StateCode,
	    TransactionASLOB,
	    ANAL_T7,
	    PolicyYear,
	    FinProdGroup,
	    TransactionICP,
	    Sol2Key,
	    AwwFlag,
	    MasterAffiliateFlag,
	    AFFILIATE_BRANCH_CD,
	    AFFILIATE_DEPT_CD,
	    AFFILIATE_GL_T1CODE,
	    MasterRegion,
	    ActuarialLob,
	    AssuredCountry,
	    RiskLocationCountry,
	    PolicyNumber,
	    MBU,
	    L01,
	    L02,
	    L03,
	    L04,
	    L06,
	    L07,
	    L10,
	    GD1,
	    GD8,
	    GrossIbnrUSD,
	    OrigCurCode,
	    GrossIbnrOrigCur,
	    Rpt1CurCode,
	    GrossIbnrRpt1Cur
	)
	SELECT 
			@Period AS SunPeriod,
			AllocationSource,
			AdhocAllocationFlag,
			PolicySource,
			TransactionInsurerCode as LegalEntity,
			Sun_T1_Code AS ANAL_T1,
			Sun_T2_Code AS ANAL_T2,
			AccidentYear,
			AssumedDirectFlag,
			StateCode ,
			TransactionASLOB,
			TransactionBranchCode AS ANAL_T7,
			PolicyYear,
			FinProdGroup,
			TransactionICP,
			Sol2Key,
			AwwFlag,
			MasterAffiliateFlag,
			AFFILIATE_BRANCH_CD,
			AFFILIATE_DEPT_CD,
			AFFILIATE_GL_T1CODE,
			MasterRegion,
			ActuarialLob,
			AssuredCountry,
			RiskLocationCountry,
			PolicyNumber,
			MBU,
			L01,
			L02,
			L03,
			L04,
			L06,
			L07,
			L10,
			GD1,
			GD8,
			SUM(GrossIbnr) AS GrossIbnrUSD,
			OrigCurCode,
			SUM(GrossIbnrOrigCur) AS GrossIbnrOrigCur,
			Rpt1CurCode,
			SUM(GrossIbnrRpt1Cur) AS GrossIbnrRpt1Cur
		FROM
			ibnr.dbo.IBNR_History_Direct_Detail_COGNOS
		WHERE
			SunPeriod=@Period_Current_Quarter
	GROUP BY 
			AllocationSource,
			AdhocAllocationFlag,
			PolicySource,	
			TransactionInsurerCode,
			Sun_T1_Code,
			Sun_T2_Code,
			AccidentYear,
			AssumedDirectFlag,
			StateCode ,
			TransactionASLOB,
			TransactionBranchCode,
			PolicyYear,
			FinProdGroup,
			TransactionICP,
			Sol2Key,
			AwwFlag,
			MasterAffiliateFlag,
			AFFILIATE_BRANCH_CD,
			AFFILIATE_DEPT_CD,
			AFFILIATE_GL_T1CODE,
			MasterRegion,
			ActuarialLob,
			AssuredCountry,
			RiskLocationCountry,
			PolicyNumber,
			OrigCurCode,
			MBU,
			L01, 
			L02,
			L03,
			L04,
			L06, 
			L07,
			L10,
			GD1,
			GD8,
			Rpt1CurCode
	HAVING 
		SUM(GrossIbnrRpt1Cur)<>0 OR SUM(GrossIBNROrigCur) <>0 or SUM(GrossIBNR) <>0	


END


-- CALCULATE THE CHANGE FROM PRIOR MONTH ON THE YTD IBNR
-- THEN ADD THAT CHANGE TO THE LAST ACTUARIAL BALANCE ADJUSTMENT VALUE
SELECT
	PolicySource ,	
	LegalEntity,	
	ANAL_T1,	
	ANAL_T2,	
	AccidentYear,	
	AssumedDirectFlag,	
	StateCode,	
	TransactionASLOB,	
	ANAL_T7,	
	PolicyYear,	
	CASE WHEN Combined.PolicySource='DRAGON' THEN Combined.FinProdGroup ELSE NULL END FinProdGroup,	
	TransactionICP,	
	SUM(GrossIBNR)  as GrossIBNR_ITD,
	Sol2Key,
	AwwFlag,
	MasterAffiliateFlag,
	[AFFILIATE_BRANCH_CD],
	[AFFILIATE_DEPT_CD],
	[AFFILIATE_GL_T1CODE],
	MasterRegion,
	ActuarialLob,
	AssuredCountry,
	RiskLocationCountry,
	PolicyNumber,
	SUM(GrossIbnrOrigCur) AS GrossIbnrOrigCur,
	OrigCurCode,
	MBU,
	L01, 
	L02,
	L03,
	L04,
	L06, 
	L07,
	L10,
	GD1,
	GD8,
	Rpt1CurCode,
	SUM(GrossIbnrRpt1Cur) AS GrossIbnrRpt1Cur
INTO
	#IBNR_Monthly_WorkTable_ULAE_Temp	
FROM
(
	SELECT
		PolicySource,	
		TransactionInsurerCode as LegalEntity,
		Sun_T1_Code AS ANAL_T1,
		Sun_T2_Code AS ANAL_T2,
		AccidentYear,
		AssumedDirectFlag,
		StateCode ,
		TransactionASLOB,
		TransactionBranchCode AS ANAL_T7,
		PolicyYear,
		FinProdGroup,
		CASE WHEN TransactionICP in ('-9999','Uncoded') THEN CAST(0 as MONEY) ELSE CAST(TransactionICP as MONEY) END as TransactionICP ,
		Sol2Key,
		AwwFlag,
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE] ,
		MasterRegion,
		ActuarialLOB,
		AssuredCountry,
		RiskLocationCountry,
		PolicyNumber,
		SUM(
			CASE 
				WHEN @PriorMonthQuarter=@Period THEN 0
			ELSE
				CASE
					WHEN SunPeriod=@Period THEN ISNULL(GrossIBNRChange,0) 
					WHEN SunPeriod=@PriorMonthQuarter THEN ISNULL(GrossIBNRChange,0) * -1 
				END
			END
			)  as GrossIBNR,
		SUM(
			CASE 
				WHEN @PriorMonthQuarter=@Period THEN 0
			ELSE
				CASE
					WHEN SunPeriod=@Period THEN ISNULL(GrossIBNRChangeOrigCur,0) 
					WHEN SunPeriod=@PriorMonthQuarter THEN ISNULL(GrossIBNRChangeOrigCur,0) * -1 
				END
			END
			)  AS GrossIbnrOrigCur,
		OrigCurCode,
		MBU,
		L01, 
		L02,
		L03,
		L04,
		L06, 
		L07,
		L10,
		GD1,
		GD8,
		Rpt1CurCode,
		SUM(
			CASE 
				WHEN @PriorMonthQuarter=@Period THEN 0
			ELSE
				CASE
					WHEN SunPeriod=@Period THEN ISNULL(GrossIBNRChangeRpt1,0) 
					WHEN SunPeriod=@PriorMonthQuarter THEN ISNULL(GrossIBNRChangeRpt1,0) * -1 
				END
			END
			)  AS GrossIbnrRpt1Cur
	FROM
		IBNR.dbo.IBNR_WorkTable_Monthly_Final
	WHERE
		SunPeriod in (@Period, @PriorMonthQuarter)
		AND (GrossIBNRChange<>0 OR GrossIBNRChangeOrigCur<>0 OR GrossIBNRChangeRpt1<>0)
	GROUP BY
		PolicySource,	
		TransactionInsurerCode,
		Sun_T1_Code,
		Sun_T2_Code,
		AccidentYear,
		AssumedDirectFlag,
		StateCode ,
		TransactionASLOB,
		TransactionBranchCode,
		PolicyYear,
		FinProdGroup,
		CASE WHEN TransactionICP in ('-9999','Uncoded') THEN CAST(0 as MONEY) ELSE CAST(TransactionICP as MONEY) END,
		Sol2Key,
		AwwFlag,
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE] ,
		MasterRegion,
		ActuarialLOB,
		AssuredCountry,
		RiskLocationCountry,
		PolicyNumber,
		OrigCurCode,
		MBU,
		L01, 
		L02,
		L03,
		L04,
		L06, 
		L07,
		L10,
		GD1,
		GD8,
		Rpt1CurCode
UNION ALL
	SELECT 
		PolicySource,	
		LegalEntity,
		ANAL_T1,
		ANAL_T2,
		AccidentYear,
		AssumedDirectFlag,
		StateCode ,
		TransactionASLOB,
		ANAL_T7,
		PolicyYear,
		FinProdGroup,
		TransactionICP,
		Sol2Key,
		AwwFlag,
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE],
		MasterRegion,
		ActuarialLob,
		AssuredCountry,
		RiskLocationCountry,
		PolicyNumber,
		GrossIBNRUsd,
		GrossIbnrOrigCur,
		OrigCurCode,
		MBU,
		L01, 
		L02,
		L03,
		L04,
		L06, 
		L07,
		L10,
		GD1,
		GD8,
		Rpt1CurCode,
		GrossIbnrRpt1Cur
	FROM
		ibnr.work.Ulae_Worktable_IBNR
) Combined
GROUP BY 
	PolicySource ,	
	LegalEntity,	
	ANAL_T1,	
	ANAL_T2,	
	AccidentYear,	
	AssumedDirectFlag,	
	StateCode,	
	TransactionASLOB,	
	ANAL_T7,	
	PolicyYear,	
	CASE WHEN Combined.PolicySource='DRAGON' THEN Combined.FinProdGroup ELSE NULL END,		
	TransactionICP,	
	Sol2Key,
	AwwFlag,
	MasterAffiliateFlag,
	[AFFILIATE_BRANCH_CD],
	[AFFILIATE_DEPT_CD],
	[AFFILIATE_GL_T1CODE],
	MasterRegion,
	ActuarialLob,
	AssuredCountry,
	RiskLocationCountry,
	PolicyNumber,
	OrigCurCode,
	MBU,
	L01, 
	L02,
	L03,
	L04,
	L06, 
	L07,
	L10,
	GD1,
	GD8,
	Rpt1CurCode


-- Claim reserve ITD using FX rate calculation


--DROP TABLE #IBNR_WorkTable_ULAE_Reserves_Temp  DECLARE @ReportingDateITD smalldatetime='2021-12-01'

SELECT
	pol.policy_source as POLICYSOURCE,
	CASE 
		WHEN CLAIM_SOURCE='iVOS' AND ISNULL(ATT_POL.AwwFlag,'-9999')<>'Y' THEN RSC.RESERVEGROUP 
		WHEN pol.policy_source='PREMIUM' THEN rsc.ActuarialLOB
		ELSE ATT_POL.ACTUARIAL_LOB END as ActuarialLOB,
	POL.BRANCH_CD BranchCode,
	CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END  as InsurerCode,
	CASE WHEN ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' THEN 'I' ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') END as Sun_T1_Code,
		CASE
		WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
		WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN POL.PLCY_PROD_DEPT_CD = 'P1' AND PLCY_LOB_CD IN ('RET') THEN 'RET'
		WHEN POL.PLCY_PROD_DEPT_CD = 'P1' AND PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='TRSM' THEN 'TRSM'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='FGP' THEN 'FGP'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.POLICY_SOURCE='DRAGON' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
		ELSE POL.PLCY_PROD_DEPT_CD 
	END	Sun_T2_Code,
	CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.FINPRODGROUP ELSE NULL END  FinProdGroup,
	CASE WHEN POL.INSRD_CD IN ('AWAL','AWLL') THEN  CAST(POL.UW__1 AS INT) ELSE YEAR(POL.INCEPT__1) END AS PolicyYear,
	POL.ASSMD_DIRECT_CD as AssumedDirectFlag,
	ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded') as AccidentYear,
	CAST(NULLIF(POL.RISK_LOC_ST_CD,'Not classified at this level') as VARCHAR(30)) as StateCode,
	CLM_TXN_ASLOB as TransactionASLOB,	
	CASE WHEN RSC.TransactionICP IS null  THEN CAST(0 as MONEY) ELSE CAST(RSC.TransactionICP as MONEY) END as TransactionICP,
	SUM(RSC.CLM_RES_USD) as ClaimReserveUSD,
	SUM(RSC.clm_res_usd_GL_monthly) as ClaimReserveUSD_FX,
	SUM(RSC.CLM_RES_ORIG) as ClaimReserveOrig,
	RSC.solvency_II_regulatory_key as Sol2Key,
	isnull(ATT_POL.AwwFlag,'N') as AwwFlag, 
    ATT_POL.MasterAffiliateFlag as MasterAffiliateFlag,
	AFF.[AFFILIATE_BRANCH_CD] AS [AFFILIATE_BRANCH_CD],
	AFF.[AFFILIATE_DEPT_CD] as [AFFILIATE_DEPT_CD],
	AFF.[AFFILIATE_GL_T1CODE] as [AFFILIATE_GL_T1CODE],
	CAST(CASE WHEN POL.BRCH_GRP_NAME ='USA' THEN 'USA' WHEN POL.BRCH_GRP_NAME='Bermuda' AND POL.PLCY_PROD_DEPT_CD <>'C9' THEN 'USA' ELSE 'INT' END as VARCHAR(10)) collate database_default as MasterRegion,
	POL.ASSRD_CTRY as AssuredCountry,
	POL.RISK_LOC_CTRY_NAME as RiskLocationCountry,
	CURR.ORIG_CURR_CD as OrigCurCode,
	POL.PLCY_NBR as PolicyNumber,
	RSC.MBU,
	RSC.L01, 
	RSC.L02,
	RSC.L03,
	RSC.L04,
	RSC.L06,
	RSC.L07,
	RSC.L10,
	CASE WHEN CLAIM_SOURCE='iVOS' THEN 'DRAGON'  ELSE RSC.GD1 END  collate database_default  GD1,
	RSC.GD8,
	RSC.RPTCURR1_CD AS Rpt1CurCode,
	SUM(RSC.RPTCURR1 * RSC.CLM_RES_ORIG) as ClaimReserveRpt1Cur
INTO
	#IBNR_WorkTable_ULAE_Reserves_Temp
FROM 
	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC  JOIN 
	EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON CLM.BE_ID=RSC.CLM_SECT_OID  JOIN
	EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID  JOIN
	EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL ON POL.MSTR_PLCY_CD=ATT_POL.MSTR_PLCY_CD  JOIN 
	EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG RET ON RSC.AMOUNT_RETAINED_FLAG_OID=RET.BE_ID AND RET.END_DATE='9999-12-31'  JOIN
	EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY CURR ON RSC.ORIG_ORIG_CURR_OID=CURR.BE_ID AND CURR.END_DATE='9999-12-31' LEFT OUTER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW AFF on POL.PLCY_NBR=AFF.PLCY_NBR
WHERE
		rsc.accounting_period_date <= @ReportingDateITD 
		AND RET.BE_NAME='Not Retained'
		AND (rsc.source_key NOT IN (8,9,10,12,13))
GROUP BY 
	pol.policy_source,
	CASE 
		WHEN CLAIM_SOURCE='iVOS' AND ISNULL(ATT_POL.AwwFlag,'-9999')<>'Y' THEN RSC.RESERVEGROUP 
		WHEN pol.policy_source='PREMIUM' THEN rsc.ActuarialLOB
		ELSE ATT_POL.ACTUARIAL_LOB 
	END,
	POL.BRANCH_CD ,
	CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END ,
	POL.BRANCH_CD ,
	CASE WHEN ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' THEN 'I' ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') END,
	CASE
		WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
		WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN POL.PLCY_PROD_DEPT_CD = 'P1' AND PLCY_LOB_CD IN ('RET') THEN 'RET'
		WHEN POL.PLCY_PROD_DEPT_CD = 'P1' AND PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='TRSM' THEN 'TRSM'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='FGP' THEN 'FGP'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.POLICY_SOURCE='DRAGON' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
		ELSE POL.PLCY_PROD_DEPT_CD 
	END,
	CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.FINPRODGROUP ELSE NULL END ,
	CASE WHEN POL.INSRD_CD IN ('AWAL','AWLL') THEN  CAST(POL.UW__1 AS INT) ELSE YEAR(POL.INCEPT__1) END,
	POL.ASSMD_DIRECT_CD,
	ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded'),
	CAST(NULLIF(POL.RISK_LOC_ST_CD,'Not classified at this level') as VARCHAR(30)),
	CLM_TXN_ASLOB,
	CASE WHEN RSC.TransactionICP IS null  THEN CAST(0 as MONEY) ELSE CAST(RSC.TransactionICP as MONEY) END,
	RSC.solvency_II_regulatory_key,
	isnull(ATT_POL.AwwFlag,'N') , 
    ATT_POL.MasterAffiliateFlag,
	AFF.[AFFILIATE_BRANCH_CD],
	AFF.[AFFILIATE_DEPT_CD] ,
	AFF.[AFFILIATE_GL_T1CODE],
	CAST(CASE WHEN POL.BRCH_GRP_NAME ='USA' THEN 'USA' WHEN POL.BRCH_GRP_NAME='Bermuda' AND POL.PLCY_PROD_DEPT_CD <>'C9' THEN 'USA' ELSE 'INT' END as VARCHAR(10)) collate database_default,
	POL.ASSRD_CTRY,
	POL.RISK_LOC_CTRY_NAME,
	CURR.ORIG_CURR_CD,
	POL.PLCY_NBR,
	RSC.MBU,
	RSC.L01, 
	RSC.L02,
	RSC.L03,
	RSC.L04,
	RSC.L06,
	RSC.L07,
	RSC.L10,
	CASE WHEN CLAIM_SOURCE='iVOS' THEN 'DRAGON'  ELSE RSC.GD1 END  collate database_default,
	RSC.GD8,
	rsc.RPTCURR1_CD

DELETE #IBNR_WorkTable_ULAE_Reserves_Temp WHERE ClaimReserveUSD=0 AND ClaimReserveOrig=0 AND ClaimReserveUSD_FX=0 AND ClaimReserveRpt1Cur=0


INSERT INTO
	#IBNR_WorkTable_ULAE_Reserves_Temp
	(
	POLICYSOURCE, 
	ActuarialLOB,	
	BranchCode,
	InsurerCode,
	Sun_T1_Code,
	Sun_T2_Code,
	FinProdGroup,
	PolicyYear,
	AssumedDirectFlag,
	AccidentYear,
	StateCode,
	TransactionASLOB,
	TransactionICP,
	ClaimReserveUSD, 
	ClaimReserveUSD_FX,
	Sol2Key,
	AwwFlag,
    MasterAffiliateFlag,
	[AFFILIATE_BRANCH_CD],
	[AFFILIATE_DEPT_CD],
	[AFFILIATE_GL_T1CODE] ,
	MasterRegion,
	AssuredCountry,
	RiskLocationCountry,
	PolicyNumber,
	ClaimReserveOrig,
	OrigCurCode,
	MBU,
	L01, 
	L02,
	L03,
	L04,
	L06,
	L07,
	L10,
	GD1,
	GD8
	)
SELECT
	PolicySource, 
	ActuarialLOB,	
	BranchCode,
	InsurerCode,
	Sun_T1_Code,
	Sun_T2_Code,
	NULL as FinProdGroup,
	AccidentYear as PolicyYear,
	'D' as AssumedDirectFlag,
	AccidentYear,
	NULL as StateCode,
	NULL as TransactionASLOB,
	CASE WHEN TransactionICP in ('-9999','Uncoded') THEN CAST(0 as MONEY) ELSE CAST(TransactionICP as MONEY) END as TransactionICP	,
	SUM(ClaimReserveUSD) as ClaimReserveUSD, 
	sum(ClaimReserveUSD) as ClaimReserveUSD_FX,
	Sol2Key,
	'N' as AwwFlag, 
    NULL as MasterAffiliateFlag,
	NULL as [AFFILIATE_BRANCH_CD],
	NULL as  [AFFILIATE_DEPT_CD],
	NULL as [AFFILIATE_GL_T1CODE],
	NULL AS MasterRegion,
	NULL as AssuredCountry,
	NULL as RiskLocationCountry,
	'ManualAdj' as PolicyNumber,
	SUM(ClaimReserveUSD) AS ClaimReserveOrig,
	'USD' AS OrigCurCode,
	MBU,
	L01, 
	L02,
	L03,
	L04,
	L06,
	L07,
	L10,
	GD1,
	NULL AS  GD8
FROM 
	IBNR.dbo.Claim_Reserve_Fix_SunGL
GROUP BY
	PolicySource, 
	ActuarialLOB,	
	AccidentYear,
	BranchCode,
	InsurerCode,
	Sun_T1_Code,
	Sun_T2_Code,
	AccidentYear,
	CASE WHEN TransactionICP in ('-9999','Uncoded') THEN CAST(0 as MONEY) ELSE CAST(TransactionICP as MONEY) END,
	Sol2Key,
	MBU,
	L01, 
	L02,
	L03,
	L04,
	L06,
	L07,
	L10,
	GD1



--DROP TABLE #IBNR_Monthly_WorkTable_ULAE
-- Merge IBNR and Reserves
SELECT
	CAST(NULL AS VARCHAR(15)) COLLATE DATABASE_DEFAULT as AllocationSource,
	CAST(T1.PolicySource as VARCHAR(100)) COLLATE DATABASE_DEFAULT as PolicySource,	
	CAST(T1.LegalEntity as VARCHAR(100)) COLLATE DATABASE_DEFAULT LegalEntity,	
	CAST(T1.ANAL_T1 as VARCHAR(30)) COLLATE DATABASE_DEFAULT ANAL_T1,	
	CAST(T1.ANAL_T2 as VARCHAR(50)) COLLATE DATABASE_DEFAULT ANAL_T2,	
	T1.AccidentYear  AccidentYear,	
	CAST(T1.AssumedDirectFlag AS VARCHAR(10)) COLLATE DATABASE_DEFAULT as AssumedDirectFlag,	
	CAST(T1.StateCode AS VARCHAR(50)) COLLATE DATABASE_DEFAULT as StateCode,	
	CAST(T1.TransactionASLOB AS VARCHAR(50)) COLLATE DATABASE_DEFAULT as TransactionASLOB,	
	CAST(T1.ANAL_T7 as VARCHAR(50)) COLLATE DATABASE_DEFAULT as ANAL_T7,
	T1.PolicyYear as PolicyYear,	
	CAST(T1.FinProdGroup as VARCHAR(50)) COLLATE DATABASE_DEFAULT as FinProdGroup,	
	TransactionICP,	
	T1.GrossIBNR_ITD as GrossIBNR_ITD,
	T1.GrossIbnrOrigCur as GrossIbnrOrigCur_ITD,
	CAST(0 as MONEY) as ITD_ReserveUSD,
	T1.Sol2Key as Sol2Key,
	CAST(ISNULL(T1.AwwFlag,'N') AS VARCHAR(10)) COLLATE DATABASE_DEFAULT as AwwFlag,
	CAST(T1.MasterAffiliateFlag AS VARCHAR(10))  COLLATE DATABASE_DEFAULT as MasterAffiliateFlag,
	CAST(T1.[AFFILIATE_BRANCH_CD] AS VARCHAR(50))  COLLATE DATABASE_DEFAULT as [AFFILIATE_BRANCH_CD],
	CAST(T1.[AFFILIATE_DEPT_CD] AS VARCHAR(50))  COLLATE DATABASE_DEFAULT as [AFFILIATE_DEPT_CD],
	CAST(T1.[AFFILIATE_GL_T1CODE] AS VARCHAR(10))  COLLATE DATABASE_DEFAULT as [AFFILIATE_GL_T1CODE],
	CAST(T1.MasterRegion AS VARCHAR(50))  COLLATE DATABASE_DEFAULT as MasterRegion,
	CAST(T1.ActuarialLob AS VARCHAR(100))  COLLATE DATABASE_DEFAULT as ActuarialLob,	
	CAST(T1.AssuredCountry AS VARCHAR(100))  COLLATE DATABASE_DEFAULT as AssuredCountry	,
	CAST(T1.RiskLocationCountry AS VARCHAR(100))  COLLATE DATABASE_DEFAULT as RiskLocationCountry,	
	CAST(PolicyNumber as VARCHAR(30))  COLLATE DATABASE_DEFAULT 	as PolicyNumber,
	CAST(0 as FLOAT) as ULAE_PCT,
	CAST(OrigCurCode AS VARCHAR(10)) AS OrigCurCode,
	CAST(0 as MONEY) as ITD_ReserveOrigCur,
	CAST(MBU AS VARCHAR(10)) AS MBU,
	CAST(L01 AS VARCHAR(10)) AS L01,
	CAST(L02 AS VARCHAR(10)) AS L02,
	CAST(L03 AS VARCHAR(10)) AS L03,
	CAST(L04 AS VARCHAR(10)) AS L04,
	CAST(L06 AS VARCHAR(10)) AS L06,
	CAST(L07 AS VARCHAR(10)) AS L07,
	CAST(L10 AS VARCHAR(10)) AS L10,
	CAST(GD1 AS VARCHAR(10)) AS GD1,
	CAST(GD8 AS VARCHAR(20)) AS GD8,
	CAST(0  AS FLOAT) AS ULAE_AMT,
	CAST(0 AS FLOAT) AS ULAE_AMT_ICP_VERSION,
	CAST(0  AS FLOAT) AS ULAE_AMT_OrigCur,
	CAST(0 AS FLOAT) AS ULAE_AMT_ICP_VERSION_OrigCur,
	CAST(0 AS FLOAT) AS ULAE_Rpt1Cur,
	CAST(0 AS FLOAT) AS ULAE_AMT_ICP_Rpt1Cur,
	CAST(CASE WHEN MBU IN ('AUC','AHC','ASC') THEN Rpt1CurCode ELSE NULL END AS VARCHAR(5)) Rpt1CurCode,
	T1.GrossIbnrRpt1Cur,
	CAST(0 AS MONEY) AS ITD_ReserveRpt1Cur,
	CAST('' AS VARCHAR(10)) AS AffiliateRegion
INTO
	#IBNR_Monthly_WorkTable_ULAE 
FROM 
	#IBNR_Monthly_WorkTable_ULAE_Temp T1
	
	

-- NOW INSERT THE CLAIM RESERVE AMOUNTS	
INSERT INTO
	#IBNR_Monthly_WorkTable_ULAE 
(	
	PolicySource,	
	LegalEntity,	
	ANAL_T1,	
	ANAL_T2,	
	AccidentYear,	
	AssumedDirectFlag,	
	StateCode,	
	TransactionASLOB,	
	ANAL_T7,
	PolicyYear,	
	FinProdGroup,	
	TransactionICP,	
	GrossIBNR_ITD,
	GrossIbnrOrigCur_ITD,
	ITD_ReserveUSD,
	Sol2Key,
	AwwFlag,
	MasterAffiliateFlag,
	[AFFILIATE_BRANCH_CD],
	[AFFILIATE_DEPT_CD],
	[AFFILIATE_GL_T1CODE],
	MasterRegion,
	ActuarialLob	,
	AssuredCountry,
	RiskLocationCountry,
	PolicyNumber,
	ULAE_PCT,
	OrigCurCode,
	ITD_ReserveOrigCur,
	MBU,
	L01,
	L02,
	L03,
	L04,
	L06,
	L07,
	L10,
	GD1,
	GD8,
	ULAE_AMT,
	ULAE_AMT_ICP_VERSION,
	ULAE_AMT_OrigCur,
	ULAE_AMT_ICP_VERSION_OrigCur,
	ULAE_Rpt1Cur,
	ULAE_AMT_ICP_Rpt1Cur,
	Rpt1CurCode,
	GrossIbnrRpt1Cur,
	ITD_ReserveRpt1Cur
	)
SELECT 
	T2.PolicySource COLLATE DATABASE_DEFAULT as PolicySource,	
	T2.InsurerCode COLLATE DATABASE_DEFAULT as LegalEntity,	
	T2.Sun_T1_Code COLLATE DATABASE_DEFAULT as ANAL_T1,	
	T2.Sun_T2_Code COLLATE DATABASE_DEFAULT as ANAL_T2,	
	T2.AccidentYear as AccidentYear,	
	T2.AssumedDirectFlag COLLATE DATABASE_DEFAULT as AssumedDirectFlag,	
	T2.StateCode COLLATE DATABASE_DEFAULT as StateCode,	
	T2.TransactionASLOB COLLATE DATABASE_DEFAULT as TransactionASLOB,	
	T2.BranchCode COLLATE DATABASE_DEFAULT as ANAL_T7,
	T2.PolicyYear as PolicyYear,	
	T2.FinProdGroup COLLATE DATABASE_DEFAULT as FinProdGroup,	
	TransactionICP,	
	CAST(0 AS MONEY)  as GrossIBNR_ITD,
	CAST(0 AS MONEY) AS GrossIbnrOrigCur_ITD,
	T2.ClaimReserveUSD_FX as ITD_ReserveUSD,
	T2.Sol2Key as Sol2Key,
	T2.AwwFlag COLLATE DATABASE_DEFAULT as AwwFlag,
	T2.MasterAffiliateFlag COLLATE DATABASE_DEFAULT as MasterAffiliateFlag,
	T2.[AFFILIATE_BRANCH_CD] COLLATE DATABASE_DEFAULT as [AFFILIATE_BRANCH_CD],
	T2.[AFFILIATE_DEPT_CD] COLLATE DATABASE_DEFAULT as [AFFILIATE_DEPT_CD],
	T2.[AFFILIATE_GL_T1CODE] COLLATE DATABASE_DEFAULT as [AFFILIATE_GL_T1CODE],
	T2.MasterRegion COLLATE DATABASE_DEFAULT as MasterRegion,
	T2.ActuarialLob COLLATE DATABASE_DEFAULT as ActuarialLob	,
	T2.AssuredCountry COLLATE DATABASE_DEFAULT AssuredCountry,
	T2.RiskLocationCountry  COLLATE DATABASE_DEFAULT RiskLocationCountry,
	PolicyNumber COLLATE DATABASE_DEFAULT PolicyNumber,
	CAST(0 as FLOAT) as ULAE_PCT,
	OrigCurCode,
	ClaimReserveOrig as ITD_ReserveOrigCur,
	MBU,
	L01,
	L02,
	L03,
	L04,
	L06,
	L07,
	L10,
	GD1,
	GD8,
	CAST(0  AS FLOAT) AS ULAE_AMT,
	CAST(0 AS FLOAT) AS ULAE_AMT_ICP_VERSION,
	CAST(0  AS FLOAT) AS ULAE_AMT_OrigCur,
	CAST(0 AS FLOAT) AS ULAE_AMT_ICP_VERSION_OrigCur,
	CAST(0 AS FLOAT) AS ULAE_Rpt1Cur,
	CAST(0 AS FLOAT) AS ULAE_AMT_ICP_Rpt1Cur,
	CAST(CASE WHEN MBU IN ('AUC','AHC','ASC') THEN T2.Rpt1CurCode ELSE NULL END AS VARCHAR(5)) AS  Rpt1CurCode,
	0 AS GrossIbnrRpt1Cur,
	T2.ClaimReserveRpt1Cur AS ITD_ReserveRpt1Cur
FROM
	#IBNR_WorkTable_ULAE_Reserves_Temp T2 

DELETE #IBNR_Monthly_WorkTable_ULAE where (GrossIBNR_ITD=0 and ITD_ReserveUSD =0 AND GrossIbnrOrigCur_ITD=0 AND ITD_ReserveOrigCur=0 and GrossIbnrRpt1Cur=0 AND ITD_ReserveRpt1Cur=0 )

CREATE NONCLUSTERED INDEX idxTempAllocSource ON #IBNR_Monthly_WorkTable_ULAE([PolicySource],[LegalEntity],[ANAL_T2],[ANAL_T7],[AwwFlag])
INCLUDE ([MasterRegion])


SELECT DISTINCT LegalEntity AS TransactionInsurerCode,ANAL_T7 AS TransactionBranchCode,PolicySource , ISNULL(AwwFlag,'N') AS AwwFlag, MasterRegion, ANAL_T2 AS Sun_T2_Code, CAST(NULL AS VARCHAR(20)) AS AllocationSource 
	INTO #AllocMap
	 FROM #IBNR_Monthly_WorkTable_ULAE


UPDATE 
	#AllocMap
SET
	AllocationSource=LookupAllocSource.AllocationSource
FROM
	#AllocMap Main OUTER APPLY
	(
		SELECT * FROM IBNR.dbo.GetAllocationSource (TransactionInsurerCode,TransactionBranchCode,PolicySource , ISNULL(AwwFlag,'N'), MasterRegion, Sun_T2_Code)  
	) LookupAllocSource

UPDATE 
	#IBNR_Monthly_WorkTable_ULAE
SET
	AllocationSource=AllocSrc.AllocationSource
FROM
	#IBNR_Monthly_WorkTable_ULAE Main 
	JOIN #AllocMap AllocSrc ON
		AllocSrc.TransactionInsurerCode = Main.LegalEntity
		AND AllocSrc.TransactionBranchCode = Main.ANAL_T7
		AND AllocSrc.AwwFlag = Main.AwwFlag
		AND ISNULL(AllocSrc.MasterRegion,'-9999') = ISNULL(Main.MasterRegion,'-9999')
		AND AllocSrc.PolicySource = Main.PolicySource
		AND AllocSrc.Sun_T2_Code = Main.ANAL_T2

-- Fix affiliate region to ensure correct loss pick selection
UPDATE 
	#IBNR_Monthly_WorkTable_ULAE
SET
	AffiliateRegion=CAST(CASE WHEN AFF.AFFILIATE_BRANCH_GROUP_NAME='USA' THEN 'USA' WHEN AFF.AFFILIATE_BRANCH_GROUP_NAME='Bermuda' AND Aff.AFFILIATE_DEPT_CD<>'C9' THEN 'USA' WHEN ISNULL(AFF.AFFILIATE_BRANCH_GROUP_NAME,'-9999') NOT IN ('-9999','USA') THEN 'INT'  ELSE '' END AS VARCHAR(10))  collate database_default
FROM
	#IBNR_Monthly_WorkTable_ULAE Main INNER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW AFF
		ON Main.PolicyNumber=AFF.PLCY_NBR COLLATE database_default

	
UPDATE #IBNR_Monthly_WorkTable_ULAE SET Rpt1CurCode=NULL where AllocationSource NOT IN ('AsiaPac','AsiaPac Cat') AND Rpt1CurCode IS NOT NULL

--ALTER TABLE 	#IBNR_Monthly_WorkTable_ULAE ADD AffiliateRegion VARCHAR(10)
	


CREATE INDEX idxAllocSource ON #IBNR_Monthly_WorkTable_ULAE(AllocationSource)


	SELECT 
		LossPickFinProdGroup AS FinProdGroup,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit,
		ULAEPercent AS UlaePick,
		LossPickPercent AS LossPick,
		LossPickPercentCeded AS LossPickCeded
	INTO 
		#LossPick_Dragon 
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Period_Current_Formatted BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource='Dragon'

	SELECT 
		LossPickT1Code AS SunT1Code, 
		LossPickT2Code AS SunT2Code,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit,
		ULAEPercent AS UlaePick,
		LossPickPercent AS LossPick,
		LossPickPercentCeded AS LossPickCeded
	INTO 
		#LossPick_GeniusUS 
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Period_Current_Formatted BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource='Genius US'

	SELECT 
		LossPickT2Code AS SunT2Code,
		LossPickT7Code AS BranchCode,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit,
		ULAEPercent AS UlaePick,
		LossPickPercent AS LossPick,
		LossPickPercentCeded AS LossPickCeded
	INTO 
		#LossPick_GeniusINT 
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Period_Current_Formatted BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource='Genius'

	SELECT 
		InsurerCode,
		LossPickT2Code AS SunT2Code,
		LossPickT7Code AS BranchCode,
		YearOfAccount,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit,
		ULAEPercent AS UlaePick,
		LossPickPercent AS LossPick,
		LossPickPercentCeded AS LossPickCeded
	INTO 
		#LossPick_Lloyds
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Period_Current_Formatted BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource='LLOYDS'

	-- Actuarial Lob, Policy and Override Based Loss Picks
	SELECT 
		LossPickSource,
		ActuarialLob,
		YearOfAccount,
		PolicyNumber,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit,
		ULAEPercent AS UlaePick,
		LossPickPercent AS LossPick,
		LossPickPercentCeded AS LossPickCeded
	INTO 
		#LossPick_ActLob
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Period_Current_Formatted BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource IN ('AWW','CANADA','OVERRIDE','LLOYDS OVERRIDE','POLICY','AWW INT')

	-- AsiaPac L01, L03, L06 Loss picks
	SELECT 
		LossPickSource,
		L01,
		L03,
		L06,	
		ULAEPercent AS UlaePick
	INTO 
		#LossPick_AsiaPac
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Period_Current_Formatted BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource IN ('AsiaPac')



		-- Dragon/Finprod related Loss Picks
		UPDATE 
			#IBNR_Monthly_WorkTable_ULAE
		SET
			ULAE_PCT=LP.UlaePick
		FROM
			#IBNR_Monthly_WorkTable_ULAE Main INNER JOIN 
			#LossPick_Dragon LP ON Main.FinProdGroup=LP.FinProdGroup
		WHERE
			AllocationSource IN ('Dragon','Genius INT') AND PolicySource='DRAGON' 
			AND NOT (Main.LegalEntity='DNA' AND RiskLocationCountry='CANADA')

		-- Genius US related Loss Picks
		UPDATE 
			#IBNR_Monthly_WorkTable_ULAE
		SET
			ULAE_PCT=LP.UlaePick
		FROM
			#IBNR_Monthly_WorkTable_ULAE Main INNER JOIN 
			#LossPick_GeniusUS LP ON Main.ANAL_T1=LP.SunT1Code AND Main.ANAL_T2=LP.SunT2Code
		WHERE
			AllocationSource IN ('Genius US') AND PolicySource='GENIUS' AND ANAL_T7 NOT IN ('BDA','BERMUDA') -- Exclude the Bermuda branches as they still use INT loss picks

		-- Genius INT related Loss Picks
		UPDATE 
			#IBNR_Monthly_WorkTable_ULAE
		SET
			ULAE_PCT=LP.UlaePick
		FROM
			#IBNR_Monthly_WorkTable_ULAE Main INNER JOIN 
			#LossPick_GeniusINT LP ON Main.ANAL_T2=LP.SunT2Code AND Main.ANAL_T7=LP.BranchCode
		WHERE
			(AllocationSource='Genius Int' AND PolicySource='GENIUS') 
			OR 
			(AllocationSource='Genius US' AND PolicySource='GENIUS' AND ANAL_T7 IN ('BDA','BERMUDA'))  -- Include Bermuda in INT loss picks
			OR
			(AllocationSource='Genius INT' AND PolicySource='DRAGON' AND ANAL_T7 IN ('LONDON') AND ANAL_T2='C22')


		-- Lloyds related Loss Picks
		UPDATE 
			#IBNR_Monthly_WorkTable_ULAE
		SET
			ULAE_PCT=LP.UlaePick
		FROM
			#IBNR_Monthly_WorkTable_ULAE Main INNER JOIN 
			#LossPick_Lloyds LP 
				ON Main.ANAL_T2=LP.SunT2Code 
				AND Main.ANAL_T7=LP.BranchCode
				AND Main.PolicyYear=LP.YearOfAccount
				AND Main.LegalEntity=LP.InsurerCode
		WHERE
			AllocationSource IN ('Lloyds','Lloyds US')


		-- Aww USA related Loss Picks
		UPDATE 
			#IBNR_Monthly_WorkTable_ULAE
		SET
			ULAE_PCT=LP.UlaePick
		FROM
			#IBNR_Monthly_WorkTable_ULAE Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
		WHERE
			AllocationSource='AWW Usa'
			AND LP.LossPickSource='AWW'

		-- Aww INT related loss picks for INT master and INT affiliate
		UPDATE 
			#IBNR_Monthly_WorkTable_ULAE
		SET
			ULAE_PCT=LP.UlaePick
		FROM
			#IBNR_Monthly_WorkTable_ULAE Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
		WHERE
			AllocationSource='AWW Int'
			AND LP.LossPickSource='AWW INT'


		-- Canada specific Loss Picks
		UPDATE 
			#IBNR_Monthly_WorkTable_ULAE
		SET
			ULAE_PCT=LP.UlaePick
		FROM
			#IBNR_Monthly_WorkTable_ULAE Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
		WHERE
			AllocationSource='Dragon'
			AND LP.LossPickSource='CANADA'


		-- Lloyds Override
		UPDATE 
			#IBNR_Monthly_WorkTable_ULAE
		SET
			ULAE_PCT=LP.UlaePick
		FROM
			#IBNR_Monthly_WorkTable_ULAE Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
				AND	Main.PolicyYear=LP.YearOfAccount
		WHERE
			AllocationSource='Lloyds'
			AND LP.LossPickSource='LLOYDS OVERRIDE'

		-- AsiaPac Loss Picks (based on L-codes)
		UPDATE 
			#IBNR_Monthly_WorkTable_ULAE
		SET
			ULAE_PCT=LP.UlaePick
		FROM
			#IBNR_Monthly_WorkTable_ULAE Main INNER JOIN 
			#LossPick_AsiaPac LP 
				ON Main.L01=LP.L01 COLLATE database_default
				AND Main.L03=LP.L03 COLLATE database_default
				AND Main.L06=Lp.L06 COLLATE database_default
		WHERE
			LP.LossPickSource='AsiaPac' AND Main.AllocationSource IN ('AsiaPac','AsiaPac Cat')



		-- Override actuarial lob loss picks
		UPDATE 
			#IBNR_Monthly_WorkTable_ULAE
		SET
			ULAE_PCT=LP.UlaePick
		FROM
			#IBNR_Monthly_WorkTable_ULAE Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
		WHERE
			LP.LossPickSource='OVERRIDE'


		-- Override policy loss picks
		UPDATE 
			#IBNR_Monthly_WorkTable_ULAE
		SET
			ULAE_PCT=LP.UlaePick
		FROM
			#IBNR_Monthly_WorkTable_ULAE Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.PolicyNumber=LP.PolicyNumber
		WHERE
			LP.LossPickSource='POLICY'


UPDATE 
	#IBNR_Monthly_WorkTable_ULAE
SET
	--ULAE_AMT=CASE WHEN AllocationSource IN ('AsiaPac','AsiaPac Cat') AND MBU<>'APC' THEN 0 ELSE  (CAST(ULAE_PCT AS FLOAT) * GrossIBNR_ITD) + ((CAST(ULAE_PCT AS FLOAT) /2) * CAST(ITD_ReserveUSD AS FLOAT))  END ,/* USD should be $0 for AsiaPac as it used reporting currency allocations */
	ULAE_AMT=(CAST(ULAE_PCT AS FLOAT) * GrossIBNR_ITD) + ((CAST(ULAE_PCT AS FLOAT) /2) * CAST(ITD_ReserveUSD AS FLOAT)) ,
	--ULAE_AMT_ICP_VERSION=CASE WHEN AllocationSource IN ('AsiaPac','AsiaPac Cat') AND MBU<>'APC' THEN 0  ELSE CASE WHEN ISNUMERIC(TransactionICP)=1 THEN (ULAE_PCT * (GrossIBNR_ITD * CAST(TransactionICP as FLOAT))) + ((ULAE_PCT /2) * (ITD_ReserveUSD * CAST(TransactionICP as FLOAT))) ELSE 0 END  END,
	ULAE_AMT_ICP_VERSION= CASE WHEN ISNUMERIC(TransactionICP)=1 THEN (ULAE_PCT * (GrossIBNR_ITD * CAST(TransactionICP as FLOAT))) + ((ULAE_PCT /2) * (ITD_ReserveUSD * CAST(TransactionICP as FLOAT))) ELSE 0 END ,
	ULAE_AMT_OrigCur=(CAST(ULAE_PCT AS FLOAT) * GrossIbnrOrigCur_ITD) + ((CAST(ULAE_PCT AS FLOAT) /2) * CAST(ITD_ReserveOrigCur AS FLOAT)),
	ULAE_AMT_ICP_VERSION_OrigCur=CASE WHEN ISNUMERIC(TransactionICP)=1 THEN (ULAE_PCT * (GrossIbnrOrigCur_ITD * CAST(TransactionICP as FLOAT))) + ((ULAE_PCT /2) * (ITD_ReserveOrigCur * CAST(TransactionICP as FLOAT))) ELSE 0 END,
	--ULAE_Rpt1Cur=CASE WHEN AllocationSource IN ('AsiaPac','AsiaPac Cat') AND MBU IN ('ASC','AHC','AUC') THEN (CAST(ULAE_PCT AS FLOAT) * GrossIbnrRpt1Cur) + ((CAST(ULAE_PCT AS FLOAT) /2) * CAST(ITD_ReserveRpt1Cur AS FLOAT)) ELSE 0 END,
	--ULAE_AMT_ICP_Rpt1Cur=CASE WHEN AllocationSource IN ('AsiaPac','AsiaPac Cat') AND MBU IN ('ASC','AHC','AUC') THEN CASE WHEN ISNUMERIC(TransactionICP)=1 THEN (ULAE_PCT * (GrossIbnrRpt1Cur * CAST(TransactionICP as FLOAT))) + ((ULAE_PCT /2) * (ITD_ReserveRpt1Cur * CAST(TransactionICP as FLOAT))) ELSE 0 END ELSE 0 END
	ULAE_Rpt1Cur=CASE WHEN AllocationSource IN ('AsiaPac','AsiaPac Cat','Aww Int','Aww USA') AND MBU IN ('ASC','AHC','AUC') THEN (CAST(ULAE_PCT AS FLOAT) * GrossIbnrRpt1Cur) + ((CAST(ULAE_PCT AS FLOAT) /2) * CAST(ITD_ReserveRpt1Cur AS FLOAT)) ELSE 0 END,
	ULAE_AMT_ICP_Rpt1Cur=CASE WHEN AllocationSource IN ('AsiaPac','AsiaPac Cat','Aww Int','Aww USA') AND MBU IN ('ASC','AHC','AUC') THEN CASE WHEN ISNUMERIC(TransactionICP)=1 THEN (ULAE_PCT * (GrossIbnrRpt1Cur * CAST(TransactionICP as FLOAT))) + ((ULAE_PCT /2) * (ITD_ReserveRpt1Cur * CAST(TransactionICP as FLOAT))) ELSE 0 END ELSE 0 END


	/*
		2018-12-05	Bermuda GC CM 2018CAT03 Camp Fire Ulae exclusion as per Max Chiao
	*/

	DELETE #IBNR_Monthly_WorkTable_ULAE WHERE L04='2018CAT03' AND ActuarialLob='Bermuda GC CM'
	
	-- End Special CampvFire ULAE removal


-- Override AY/L04's prior to 2002 for Premium SG and Premium HK
	UPDATE 
		#IBNR_Monthly_WorkTable_ULAE 
	SET 
		AccidentYear=2002,
		L04='2002'
	WHERE
		PolicySource='PREMIUM'
		AND AccidentYear<2002
-- End Override


DELETE IBNR.dbo.IBNR_Monthly_Final_ULAE WHERE SunPeriod=@Period

INSERT INTO 
	IBNR.dbo.IBNR_Monthly_Final_ULAE
	(
	SunPeriod,
	PolicySource,	
	LegalEntity,	
	ANAL_T1,	
	ANAL_T2,	
	AccidentYear,	
	AssumedDirectFlag,	
	StateCode,	
	TransactionASLOB,	
	ANAL_T7,
	PolicyYear,	
	FinProdGroup,
	TransactionICP,	
	GrossIBNR_ITD,
	ITD_ReserveUSD,
	ULAE_PCT,
	ULAE_AMT,
	ULAE_AMT_ICP_VERSION,
	Sol2Key,
	AwwFlag,
    MasterAffiliateFlag,
	[AFFILIATE_BRANCH_CD],
	[AFFILIATE_DEPT_CD],
	[AFFILIATE_GL_T1CODE] ,
	MasterRegion,
	ActuarialLob,
	AssuredCountry,
	RiskLocationCountry,
	PolicyNumber,
	ULAE_AMT_OrigCur,
	ULAE_AMT_ICP_VERSION_OrigCur,
	OrigCurCode,
	ITD_ReserveOrigCur,
	GrossIbnrOrigCur_ITD,
	MBU,
	L01,
	L02,
	L03,
	L04,
	L06,
	L07,
	L10,
	GD1,
	GD8,
	AllocationSource,
	Rpt1CurCode,
	GrossIbnrRpt1,
	ITD_ReserveRpt1,
	ULAE_AMT_Rpt1,
	ULAE_AMT_ICP_VERSION_Rpt1
	)
SELECT
	@Period,
	PolicySource,	
	LegalEntity,	
	ANAL_T1,	
	ANAL_T2,	
	AccidentYear,	
	AssumedDirectFlag,	
	StateCode,	
	TransactionASLOB,	
	ANAL_T7,
	PolicyYear,	
	FinProdGroup,
	TransactionICP,	
	SUM(ISNULL(GrossIBNR_ITD,0)) as GrossIBNR_ITD,
	SUM(ISNULL(ITD_ReserveUSD,0)) as ITD_ReserveUSD,
	ULAE_PCT,
	SUM(ULAE_AMT) AS ULAE_AMT,
	SUM(ULAE_AMT_ICP_VERSION) AS ULAE_AMT_ICP_VERSION,
	isnull(Sol2Key,'-9999') as Sol2Key,
	AwwFlag,
    CASE WHEN AwwFlag='Y' THEN MasterAffiliateFlag ELSE NULL END AS MasterAffiliateFlag,
	CASE WHEN AwwFlag='Y' THEN AFFILIATE_BRANCH_CD ELSE NULL END AS AFFILIATE_BRANCH_CD,
	CASE WHEN AwwFlag='Y' THEN AFFILIATE_DEPT_CD ELSE NULL END AS AFFILIATE_DEPT_CD,
	CASE WHEN AwwFlag='Y' THEN AFFILIATE_GL_T1CODE ELSE NULL END AS AFFILIATE_GL_T1CODE,
	CASE WHEN AwwFlag='Y' THEN MasterRegion ELSE NULL END MasterRegion,
	ActuarialLob,
	AssuredCountry,
	RiskLocationCountry,
	PolicyNumber,
	SUM(ULAE_AMT_OrigCur) AS ULAE_AMT_OrigCur,
	SUM(ULAE_AMT_ICP_VERSION_OrigCur) AS ULAE_AMT_ICP_VERSION_OrigCur,
	OrigCurCode,
	SUM(ISNULL(ITD_ReserveOrigCur,0)) AS ITD_ReserveOrigCur,
	SUM(ISNULL(GrossIbnrOrigCur_ITD,0)) AS GrossIbnrOrigCur_ITD,
	MBU,
	L01,
	L02,
	L03,
	L04,
	L06,
	L07,
	L10,
	GD1,
	NULLIF(GD8,'') AS GD8,
	AllocationSource,
	Rpt1CurCode,
	SUM(ISNULL(GrossIbnrRpt1Cur,0)) AS GrossIbnrRpt1,
	SUM(isnull(ITD_ReserveRpt1Cur,0)) AS ITD_ReserveRpt1Cur,
	SUM(ISNULL(ULAE_Rpt1Cur,0) )AS ULAE_AMT_Rpt1,
	SUM(ISNULL(ULAE_AMT_ICP_Rpt1Cur,0) )AS ULAE_AMT_ICP_Rpt1Cur
FROM
	#IBNR_Monthly_WorkTable_ULAE
GROUP BY
	PolicySource,	
	LegalEntity,	
	ANAL_T1,	
	ANAL_T2,	
	AccidentYear,	
	AssumedDirectFlag,	
	StateCode,	
	TransactionASLOB,	
	ANAL_T7,	
	PolicyYear,	
	FinProdGroup,
	TransactionICP,
	isnull(Sol2Key,'-9999'),
	AwwFlag,
    CASE WHEN AwwFlag='Y' THEN MasterAffiliateFlag ELSE NULL END,
	CASE WHEN AwwFlag='Y' THEN AFFILIATE_BRANCH_CD ELSE NULL END,
	CASE WHEN AwwFlag='Y' THEN AFFILIATE_DEPT_CD ELSE NULL END,
	CASE WHEN AwwFlag='Y' THEN AFFILIATE_GL_T1CODE ELSE NULL END,
	CASE WHEN AwwFlag='Y' THEN MasterRegion ELSE NULL END,
	CASE WHEN AwwFlag='Y' THEN MasterRegion ELSE NULL END,
	ActuarialLob,
	AssuredCountry,
	RiskLocationCountry,
	PolicyNumber,
	ULAE_PCT,
	OrigCurCode,
	MBU,
	L01,
	L02,
	L03,
	L04,
	L06,
	L07,
	L10,
	GD1,
	NULLIF(GD8,'') ,
	AllocationSource,
	Rpt1CurCode

DELETE ibnr.dbo.ULAE_Monthly_SunGL_Staging WHERE Period=@Period

INSERT INTO ibnr.dbo.ULAE_Monthly_SunGL_Staging
	(
	Period, 
	PolicySource, 
	LegalEntity, 
	ANAL_T7, 
	ANAL_T1, 
	ANAL_T2, 
	FinProdGroup, 
	AccidentYear, 
	AssumedDirectFlag, 
	StateCode, 
	TransactionASLOB, 
	PolicyYear, 
	TransactionICP,
	ULAE_AMT,
	ULAE_AMT_ICP_VERSION,
	AwwFlag,
    MasterAffiliateFlag,
	[AFFILIATE_BRANCH_CD],
	[AFFILIATE_DEPT_CD],
	[AFFILIATE_GL_T1CODE] ,
	RiskLocationCountry,
	USACompany,
	ULAE_AMT_OrigCur,
	ULAE_AMT_ICP_VERSION_OrigCur,
	OrigCurCode,
	MBU,
	L01,
	L02,
	L03,
	L04,
	L06,
	L07,
	L10,
	GD1,
	GD8,
	Rpt1CurCode,
	UlaeRpt1,
	UlaeICPRpt1
	)
SELECT
	@Period, 
	PolicySource, 
	LegalEntity, 
	CASE WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S')  THEN AFFILIATE_BRANCH_CD ELSE ANAL_T7 END AS ANAL_T7,
	CASE 
		WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S') THEN AFFILIATE_GL_T1CODE 
		WHEN AwwFlag='Y' AND MasterAffiliateFlag='M' THEN ANAL_T1 + 'M'
		ELSE ANAL_T1 
	END AS ANAL_T1,
	ANAL_T2, 
	FinProdGroup, 
	AccidentYear, 
	AssumedDirectFlag, 
	CASE WHEN StateCode like 'Not Cl%' THEN '' ELSE StateCode END StateCode, 
	TransactionASLOB, 
	PolicyYear,
	TransactionICP, 
	SUM(ULAE_AMT) as ULAE_AMT,
	SUM(ULAE_AMT_ICP_VERSION) as ULAE_AMT_ICP_VERSION,
	AwwFlag,
    MasterAffiliateFlag,
	[AFFILIATE_BRANCH_CD],
	[AFFILIATE_DEPT_CD],
	[AFFILIATE_GL_T1CODE],
	RiskLocationCountry ,
	InsurerMap.USA AS USACompany,
	SUM(ULAE_AMT_OrigCur) AS ULAE_AMT_OrigCur,
	SUM(ULAE_AMT_ICP_VERSION_OrigCur) AS ULAE_AMT_ICP_VERSION_OrigCur,
	OrigCurCode,
	MBU,
	L01,
	L02,
	L03,
	L04,
	L06,
	L07,
	L10,
	GD1,
	GD8,
	Rpt1CurCode,
	SUM(ISNULL(T1.ULAE_AMT_Rpt1,0) )AS ULAE_AMT_Rpt1,
	SUM(ISNULL(T1.ULAE_AMT_ICP_VERSION_Rpt1,0)) AS UlaeICPRpt1
FROM 
	ibnr.dbo.IBNR_Monthly_Final_ULAE T1 INNER JOIN
	IBNR.map.TransactionInsurer InsurerMap
		ON T1.LegalEntity=InsurerMap.TransactionInsurerCode
WHERE
	SunPeriod=@Period
GROUP BY 
	PolicySource, 
	LegalEntity, 
	CASE WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S')  THEN AFFILIATE_BRANCH_CD ELSE ANAL_T7 END,
	CASE 
		WHEN AwwFlag='Y' AND MasterAffiliateFlag IN ('A','S') THEN AFFILIATE_GL_T1CODE 
		WHEN AwwFlag='Y' AND MasterAffiliateFlag='M' THEN ANAL_T1 + 'M'
		ELSE ANAL_T1 
	END,
	ANAL_T2, 
	FinProdGroup, 
	AccidentYear, 
	AssumedDirectFlag, 
	CASE WHEN StateCode like 'Not Cl%' THEN '' ELSE StateCode END, 
	TransactionASLOB, 
	PolicyYear,
	TransactionICP, 
	AwwFlag,
    MasterAffiliateFlag,
	[AFFILIATE_BRANCH_CD],
	[AFFILIATE_DEPT_CD],
	[AFFILIATE_GL_T1CODE],
	RiskLocationCountry ,
	InsurerMap.USA,
	OrigCurCode,
	MBU,
	L01,
	L02,
	L03,
	L04,
	L06,
	L07,
	L10,
	GD1,
	GD8,
	Rpt1CurCode




SET NOCOUNT OFF
	
END	

 


