-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix_LloydsDirect

-- dbo.sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix_LloydsDirect '2016006'
CREATE PROCEDURE dbo.sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix_LloydsDirect
	@Period VARCHAR(10)

	-- sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix_LloydsDirect '2014006'
	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix
	**		Desc:	This proc checks to see if any claims have moved from one accident to another
					between the current period and the prior period for prior accident years
					Any incurred values will not be reflected correctly in the change in ultimates
					calculation since the accident year (Date of loss from field) is not transactional in nature.
					This proc will simulate the transactional change that would have happened as it relates to the change in ultimate.
					Without this proc the actuarial reserve review may not match the changes that are automatically caculated and sent to finance.
	**		Tables:  
	**			IBNR.dbo.IBNR_History_AccidentYear_Corrections
	**	 			
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		08/13/2014	Gray Eastuagh	Initial release
	**
	******************************************************************************/
AS
BEGIN
DECLARE @AccountPeriod_PriorQTR VARCHAR(10)
DECLARE @AccountPeriod_CurrentQTR VARCHAR(10)
DECLARE @AccidentYear_Now VARCHAR(4)	-- This is the accident year of the claim now
DECLARE @AccidentYear_Then VARCHAR(4)	-- Need to get this from the 'as it was table for claim master;
DECLARE @AccidentYear_Current VARCHAR(4)-- Need to exclude claims from the current accident year as the monthly should handle them already
DECLARE @SunPeriodKalido VARCHAR(10)
DECLARE @SunPeriod VARCHAR(10)
DECLARE @CurrentAccidentYear VARCHAR(4)
SET @CurrentAccidentYear=LEFT(@Period,4)

	SELECT @AccountPeriod_CurrentQTR=MAX(SunPeriod) 
	FROM IBNR.dbo.IBNR_WorkTable_Monthly_Final 
	WHERE SunPeriod<=@Period-- The last month that we have run Monthly IBNR Process

	SET @AccountPeriod_CurrentQTR=LEFT(@AccountPeriod_CurrentQTR,4) + '/' + RIGHT(@AccountPeriod_CurrentQTR,2)

	IF @Period<@AccountPeriod_CurrentQTR  
	  BEGIN
		SET @AccountPeriod_CurrentQTR=@Period	
	  END

	SET @AccountPeriod_PriorQTR = CASE RIGHT(@Period,2)
				   		WHEN '03' THEN CAST((CAST(LEFT(@Period,4) as INT) -1) AS CHAR(4)) + '/12' -- Prior year since current period is Q1
						WHEN '06' THEN LEFT(@Period,4) + '/03'
						WHEN '09' THEN LEFT(@Period,4) + '/06'
						WHEN '12' THEN LEFT(@Period,4) + '/09'
						END 


SET @AccidentYear_Current =LEFT(@AccountPeriod_CurrentQTR,4)

SET @SunPeriod=REPLACE(@AccountPeriod_CurrentQTR,'/','0')
SET @SunPeriodKalido=LEFT(@AccountPeriod_CurrentQTR,4) + 'M' + RIGHT(@AccountPeriod_CurrentQTR,2)

DECLARE @PriorYearPeriod VARCHAR(7) = CAST(CAST(LEFT(@Period,4) as INT) -1 as VARCHAR(4))  + 'M' + '12'

	-- Store the current period claim data
	DELETE IBNR.dbo.History_Claim_AccidentYear  WHERE AccountPeriod=@AccountPeriod_CurrentQTR

	INSERT INTO
		IBNR.dbo.History_Claim_AccidentYear 
	SELECT DISTINCT
		 @AccountPeriod_CurrentQTR,
		 CLM_MSTR_REF, 
		 DT_LOSS_FROM,
		 YEAR(DT_LOSS_FROM) as AccidentYear
	FROM 
		EDW_PREPROD.dbo.MAP_CLM_EDW 

	-- Find claims that have changed from one accident year to another
	-- Exclude the current accident year though as this would show up on the monthly YTD process
	SELECT 
		T1.ClaimNumber, T1.AccidentYear_CurrentQTR, T2.AccidentYear_PriorQTR		
	INTO
		#tmpClaimList
	FROM
		(SELECT ClaimNumber,AccidentYear as AccidentYear_CurrentQTR FROM IBNR.dbo.History_Claim_AccidentYear WHERE AccountPeriod=@AccountPeriod_CurrentQTR AND AccidentYear<>@AccidentYear_Current) T1 LEFT OUTER JOIN
		(SELECT ClaimNumber,AccidentYear as AccidentYear_PriorQTR FROM IBNR.dbo.History_Claim_AccidentYear WHERE AccountPeriod=@AccountPeriod_PriorQTR AND AccidentYear<>@AccidentYear_Current) T2
			ON T1.ClaimNumber=T2.ClaimNumber
	WHERE
		T1.AccidentYear_CurrentQTR <>T2.AccidentYear_PriorQTR	

	-- Create off set change transaction
	-- Need to get the ITD amount at the prior quarter as this would be the value that is affected
	-- Need to determine what happens in the scenario of an accident year changing mid-way through a quarter
	-- for example the the accident year changes in month 2 or 3 of a 3 month process.  The monthly process has already recorded
	-- the changes as per the corrected accident year

	-- Newly added union to include the reversal for any claims that were prior accident year claims that also had claim 
	-- paid/reserve activity in the current quarter monthly process since the last quarter

SELECT * INTO #tmpFix FROM
(	SELECT
		CAST(@Period as VARCHAR(10)) as SunPeriod,
		CAST(AccidentYear_PriorQTR as VARCHAR(4)) as AccidentYear_PriorQTR,
		CAST(CASE WHEN CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE CLAIM_SOURCE END as VARCHAR(25)) as PolicySource,
		CAST(CASE WHEN CLAIM_SOURCE='iVOS' THEN ISNULL(ALLOC_MAP.RESERVEGROUP, RSC.RESERVEGROUP) collate database_default ELSE ATT_POL.ACTUARIAL_LOB collate database_default  END as VARCHAR(100)) as ActuarialLOB,
		CAST(POL.BRANCH_CD as VARCHAR(25)) as  BranchCode,
		CAST(CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END as VARCHAR(25)) as InsurerCode,
		CAST(CASE WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' OR POL.BRCHGRP_CD<>'USA') THEN 'I' ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') END as VARCHAR(10)) as Sun_T1_Code,
		CASE
			WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
			WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Policy_Source='DRAGON' THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Actuarial_LOB LIKE '%Property%' THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Actuarial_LOB LIKE '% GP%' THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Actuarial_LOB LIKE '%Energy%' THEN 'ENER'
			ELSE POL.PLCY_PROD_DEPT_CD 
		END	collate database_default Sun_T2_Code,
		CAST(ISNULL(RSC.FINPRODGROUP,'Uncoded') as VARCHAR(25)) as FinProdGroup,
		POL.UW__1 as YearOfAccount,
		CAST(POL.ASSMD_DIRECT_CD as VARCHAR(10)) as AssumedDirectFlag,
		ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded') as AccidentYear,
		CAST(CASE WHEN ISNULL(CLM.INSURED_STATE, '-9999')='Not classified at this level' THEN '-9999' 
				ELSE ISNULL(CLM.INSURED_STATE, '-9999') END as VARCHAR(30)) as StateCode,
		CAST(CLM_TXN_ASLOB as VARCHAR(10)) as TransactionASLOB,
		CASE WHEN ISNUMERIC(RSC.TransactionICP)=1 THEN CAST(CAST(RSC.TransactionICP as DECIMAL(6,5)) AS VARCHAR(10)) ELSE 'Uncoded' END as TransactionICP,
		SUM(RSC.CLM_RES_ORIG * FX.ExchangeRate) + SUM(RSC.CLM_PD_USD) as GrossIncurredITD,
		SUM(RSC.CLM_RES_RI_ORIG * FX.ExchangeRate) + SUM(RSC.CLM_PD_RI_USD) as CededIncurredITD,
		isnull(ATT_POL.AwwFlag,'N') as AwwFlag, 
		isnull(ATT_POL.MasterAffiliateFlag,'-9999') as MasterAffiliateFlag,
		isnull(AFF.[AFFILIATE_BRANCH_CD],'-9999')as [AFFILIATE_BRANCH_CD],
		isnull(AFF.[AFFILIATE_DEPT_CD],'-9999') as [AFFILIATE_DEPT_CD],
		isnull(AFF.[AFFILIATE_GL_T1CODE],'-9999') as [AFFILIATE_GL_T1CODE],
	    CAST(CASE WHEN POL.BRCH_GRP_NAME='USA' THEN 'USA' ELSE 'INT' END as VARCHAR(10)) as MasterRegion,
	   	ISNULL(ASSRD_CTRY,'Uncoded') as AssuredCountry,
		ISNULL(RISK_LOC_CTRY_NAME,'Uncoded') as RiskLocationCountry,
		ISNULL(SIF_OIF,'Uncoded') as OnShoreFlag,
		CASE WHEN POL.PROD_GRP_NAME='Property' THEN 'P' ELSE 'C' END as PropCasFlag	,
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
		ORIG_CURR_CD AS OrigCurCode,
		solvency_II_regulatory_key AS Sol2Key
	FROM 
		EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC INNER JOIN 
		EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON CLM.BE_ID=RSC.CLM_SECT_OID INNER JOIN
		EDW_PREPROD.dbo.MAP_TIME CLM_PERIOD ON RSC.REPORTING_DAY__OID=CLM_PERIOD.BE_ID INNER JOIN
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL ON POL.MSTR_PLCY_CD=ATT_POL.MSTR_PLCY_CD INNER JOIN
		EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY CURR ON RSC.ORIG_ORIG_CURR_OID=CURR.BE_ID AND CURR.END_DATE='12/31/9999'  INNER JOIN
		#tmpClaimList ClmList ON CLM.CLM_MSTR_REF=ClmList.ClaimNumber COLLATE DATABASE_DEFAULT INNER JOIN
		EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG RET ON RSC.AMOUNT_RETAINED_FLAG_OID=RET.BE_ID AND RET.END_DATE='12/31/9999' LEFT OUTER JOIN
		EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FX ON REPLACE(CLM_PERIOD.MONTH_CODE,'M','/')=FX.JoinMonth collate DATABASE_DEFAULT AND CURR.ORIG_CURR_CD=FX.CurrencyCode  collate DATABASE_DEFAULT LEFT OUTER JOIN
		EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE ALLOC_MAP ON RSC.FINPRODGROUP=ALLOC_MAP.FINANCIAL_PRODUCT_GRP collate database_default LEFT OUTER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW AFF ON ATT_POL.PLCY_NBR=AFF.PLCY_NBR
	WHERE
			CLM_PERIOD.MONTH_CODE <= @PriorYearPeriod--REPLACE(@AccountPeriod_PriorQTR,'/','M')
			AND RET.BE_NAME='Not Retained'
			AND POL.INSRD_CD in ('AWAL','AWLL')
	group by 
		CASE WHEN CLM.CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE CLAIM_SOURCE END,
		CAST(AccidentYear_PriorQTR as VARCHAR(4)),
		CAST(CASE WHEN CLM.CLAIM_SOURCE='iVOS' THEN ISNULL(ALLOC_MAP.RESERVEGROUP, RSC.RESERVEGROUP) collate database_default  ELSE ATT_POL.ACTUARIAL_LOB collate database_default  END as VARCHAR(100)),
		POL.BRANCH_CD ,
		CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END ,
		POL.BRANCH_CD ,
		CASE WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' OR POL.BRCHGRP_CD<>'USA') THEN 'I' ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') END,
		CASE
			WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
			WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Policy_Source='DRAGON' THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Actuarial_LOB LIKE '%Property%' THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Actuarial_LOB LIKE '% GP%' THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Actuarial_LOB LIKE '%Energy%' THEN 'ENER'
			ELSE POL.PLCY_PROD_DEPT_CD 
		END	collate database_default ,
		ISNULL(RSC.FINPRODGROUP,'Uncoded'),
		POL.UW__1,
		POL.ASSMD_DIRECT_CD,
		ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded'),
		CAST(CASE WHEN ISNULL(CLM.INSURED_STATE, '-9999')='Not classified at this level' THEN '-9999' 
				ELSE ISNULL(CLM.INSURED_STATE, '-9999') END as VARCHAR(30)),	
		CLM_TXN_ASLOB,
		CASE WHEN ISNUMERIC(RSC.TransactionICP)=1 THEN CAST(CAST(RSC.TransactionICP as DECIMAL(6,5)) AS VARCHAR(10)) ELSE 'Uncoded' END,
		isnull(ATT_POL.AwwFlag,'N'), 
		isnull(ATT_POL.MasterAffiliateFlag,'-9999'),
		isnull(AFF.[AFFILIATE_BRANCH_CD],'-9999'),
		isnull(AFF.[AFFILIATE_DEPT_CD],'-9999') ,
		isnull(AFF.[AFFILIATE_GL_T1CODE],'-9999'),
	    CAST(CASE WHEN POL.BRCH_GRP_NAME='USA' THEN 'USA' ELSE 'INT' END as VARCHAR(10)),
	   	ISNULL(ASSRD_CTRY,'Uncoded'),
		ISNULL(RISK_LOC_CTRY_NAME,'Uncoded'),
		ISNULL(SIF_OIF,'Uncoded') ,
		CASE WHEN POL.PROD_GRP_NAME='Property' THEN 'P' ELSE 'C' END 	,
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
	ORIG_CURR_CD,
	solvency_II_regulatory_key

) T1
	-- CREATE FLIP TRANSACTIONS FOR THE IN/OUT TO MOVE ACCIDENT YEARS

	-- REVERSE OUT CURRENT 

	DELETE IBNR.dbo.IBNR_History_AccidentYear_Corrections_LloydsDirect WHERE SunPeriod=@Period

	INSERT INTO 
		IBNR.dbo.IBNR_History_AccidentYear_Corrections_LloydsDirect
		(
		SunPeriod, 
		PolicySource, 
		ActuarialLOB, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		TransactionBranchCode, 
		TransactionInsurerCode, 
		AssumedDirectFlag, 
		StateCode, 
		YearOfAccount, 
		AccidentYear, 
		TransactionASLOB, 
		TransactionICP, 
		GrossIncurredITD, 
		CededIncurredITD, 
		AwwFlag, 
		MasterAffiliateFlag, 
		AFFILIATE_BRANCH_CD, 
		AFFILIATE_DEPT_CD, 
		AFFILIATE_GL_T1CODE, 
		MasterRegion, 
		AssuredCountry, 
		RiskLocationCountry, 
		OnShoreFlag, 
		PropCasFlag,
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
		OrigCurCode,
		Sol2Key
		)
	SELECT
		SunPeriod, 
		PolicySource, 
		ActuarialLOB, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		BranchCode as TransactionBranchCode, 
		InsurerCode as TransactionInsurerCode, 
		AssumedDirectFlag, 
		StateCode, 
		YearOfAccount, 
		AccidentYear, 
		TransactionASLOB, 
		TransactionICP, 
		GrossIncurredITD , 
		CededIncurredITD ,
		AwwFlag, 
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE],
	    MasterRegion,
	   	AssuredCountry,
		RiskLocationCountry,
		CASE WHEN OnShoreFlag='Uncoded' THEN '-9999' ELSE OnShoreFlag END AS OnShoreFlag,
		PropCasFlag,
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
		OrigCurCode,
		Sol2Key
	FROM
		#tmpFIX
	
		
	-- CREDIT TO PRIOR
	INSERT INTO 
		IBNR.dbo.IBNR_History_AccidentYear_Corrections_LloydsDirect
		(
		SunPeriod, 
		PolicySource, 
		ActuarialLOB, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		TransactionBranchCode, 
		TransactionInsurerCode, 
		AssumedDirectFlag, 
		StateCode, 
		YearOfAccount, 
		AccidentYear, 
		TransactionASLOB, 
		TransactionICP, 
		GrossIncurredITD, 
		CededIncurredITD, 
		AwwFlag, 
		MasterAffiliateFlag, 
		AFFILIATE_BRANCH_CD, 
		AFFILIATE_DEPT_CD, 
		AFFILIATE_GL_T1CODE, 
		MasterRegion, 
		AssuredCountry, 
		RiskLocationCountry, 
		OnShoreFlag, 
		PropCasFlag,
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
		OrigCurCode,
		Sol2Key
		)
	SELECT
		SunPeriod, 
		PolicySource, 
		ActuarialLOB, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		BranchCode as TransactionBranchCode, 
		InsurerCode as TransactionInsurerCode, 
		AssumedDirectFlag, 
		StateCode, 
		YearOfAccount, 
		AccidentYear_PriorQTR, 
		TransactionASLOB, 
		TransactionICP, 
		GrossIncurredITD * -1, 
		CededIncurredITD * -1,
		AwwFlag, 
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE],
	    MasterRegion,
	   	AssuredCountry,
		RiskLocationCountry,
		CASE WHEN OnShoreFlag='Uncoded' THEN '-9999' ELSE OnShoreFlag END AS OnShoreFlag,
		PropCasFlag,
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
		OrigCurCode,
		Sol2Key
	FROM
		#tmpFIX


	-- MERGE Changes with normally calcualted changes
	
	INSERT INTO IBNR.dbo.IBNR_History_Direct_Changes 
	(
	AllocationSource,
	SunPeriod, 
	PolicySource, 
	ActuarialLOB, 
	Sun_T1_Code, 
	Sun_T2_Code, 
	TransactionBranchCode, 
	TransactionInsurerCode, 
	AssumedDirectFlag, 
	StateCode, 
	PolicyYear, 
	AccidentYear, 
	TransactionASLOB, 
	TransactionICP, 
	GrossIBNRQtrChange, 
	GrossIBNRCurrent, 
	GrossIBNRPrevious, 
	GrossIBNRMonthly, 
	GrossCatLoss, 
	CededIBNRQtrChange, 
	CededIBNRCurrent, 
	CededIBNRPrevious, 
	CededIBNRMonthly, 
	CededCatLoss, 
	AwwFlag, 
	MasterAffiliateFlag, 
	AFFILIATE_BRANCH_CD, 
	AFFILIATE_DEPT_CD, 
	AFFILIATE_GL_T1CODE, 
	MasterRegion, 
	AssuredCountry, 
	RiskLocationCountry, 
	OnShoreFlag, 
	PropCasFlag,
	CatCode,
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
	OrigCurCode,
	GrossIBNRQtrChangeOrigCur,
	CededIBNRQtrChangeOrigCur,
	Sol2Key
	)
	SELECT
		'Lloyds' AS AllocationSource,
		@Period as SunPeriod, 
		PolicySource, 
		ActuarialLOB, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		TransactionBranchCode, 
		TransactionInsurerCode, 
		AssumedDirectFlag, 
		StateCode, 
		YearOfAccount, 
		AccidentYear, 
		CASE WHEN TransactionASLOB IN ('-9999','Uncoded') THEN 0 ELSE TransactionASLOB END TransactionAslob, 
		TransactionICP, 
		ISNULL(GrossIncurredITD,0) as GrossIBNRQtrChange, 
		0 as GrossIBNRCurrent, 
		0 as GrossIBNRPrevious, 
		0 as GrossIBNRMonthly, 
		0 as GrossCatLoss, 
		ISNULL(CededIncurredITD,0) * -1 AS CededIBNRQtrChange,
		0 as CededIBNR_Current,
		0 as CededIBNRChange_Monthly,
		0 as CededIBNR_Previous,
		0 as CededCatLoss,
		AwwFlag, 
		NULLIF(MasterAffiliateFlag,'-9999') AS MasterAffiliateFlag,
		NULLIF([AFFILIATE_BRANCH_CD],'-9999') AS [AFFILIATE_BRANCH_CD],
		NULLIF([AFFILIATE_DEPT_CD],'-9999') AS [AFFILIATE_DEPT_CD],
		NULLIF([AFFILIATE_GL_T1CODE],'-9999') AS [AFFILIATE_GL_T1CODE],
	    MasterRegion,
	   	AssuredCountry,
		RiskLocationCountry,
		CASE WHEN OnShoreFlag='Uncoded' THEN '-9999' ELSE  OnShoreFlag END AS OnShoreFlag, 
		PropCasFlag,
		'-9999' as CatCode, -- This process is only run for non-cat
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
		'USD' AS OrigCurCode,
		ISNULL(GrossIncurredITD,0) AS GrossIBNRQtrChangeOrigCur,
		ISNULL(CededIncurredITD,0) * -1 AS CededIBNRQtrChangeOrigCur,
		Sol2Key
	FROM
		IBNR.dbo.IBNR_History_AccidentYear_Corrections_LloydsDirect
	WHERE
		SunPeriod=@Period




END	
						
