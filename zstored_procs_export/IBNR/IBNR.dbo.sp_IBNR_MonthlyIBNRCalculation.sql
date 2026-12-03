-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_MonthlyIBNRCalculation


CREATE PROC [dbo].[sp_IBNR_MonthlyIBNRCalculation] 
	 @Period VARCHAR(7)
	AS
/*	 
-- 2014-07-16	GE		Add policy level detail for monthly process to help support the ULAE process at policy level
-- 2014-11-26	GE		Alter the T1 logic for the Bermuda re-org to not map the T1 code coming from EDW but use whatever is passed
-- 2015-01-28	GE	    Alter Loss Pick for Lloyds to use insurer code instead, lloyds override for new Benoit loss picks
-- 2015-02-19	GE		1. Alter the claims area to use PLCY_LOB_CD instead of LOB_CD (splits project only updated the PLCY_LOC_CD field in MPD)
--						2. Include a new option for mapping the loss pick in special cases to use the policy number (Energy policy fix for 2014/2015 straddle year 
-- 2015-03-19	GE		Add new Energy lob mappings for Dragon Canada energy products
-- 2015-04-14	GE		Update for new canada Eneregy ALAE percentages
-- 2015-06-03	GE		Update to have Bermuda with a USA master region for accrued ultimate for AWW quarterly
-- 2015-08-13	GE		Update to use Original currency amounts for IBNR calculations
-- 2016-02-24	GE		Update to use new table functions for loss picks and allocation source values
-- 2016-10-24	GE		Update to use "re-calc'd" L04 to pick up prior period AY changes
-- 2016-10-28	GE		Update to include only PRM TransactionRevCode amounts from earnings
-- 2017-01-16	Gray	Update to loss picks for CANADA and Genius Int/London in Dragon for C22
-- 2017-03-14	Gray	Update to exclude un-authorised claim amounts
-- 2017-10-12	Gray	Update to include FirstGen and calculate RPT1 amounts for IBNR 
-- 2018-01-19	Gray	Websure and Lloyds US updates, Allocation source tweak to streamline and speed up process
-- 2020-03-09	Gray	Addition of ceded policy number and participant to allow for skipping Q1 and Q3 allocation process as per actuarial
-- 2020-03-22	Gray	Addition of transaction lob
-- 2020-04-06	Gray	Change to perform loss pick calculation based on loss pick + cat load
-- 2020-09-30	Gray	Enable Premium SG and Premium HK for monthly IBNR processing
-- 2020-11-16	Gray	Default AY's/L04's prior to 2002 to be 2002 for Premium SG and HK as the GL can't support years prior to that
-- 2020-11-26	Gray	Update to factor in special CAT codes for Covid19 
-- 2021-05-11	Gray	Update how the actuarial lob is determined for AsiaPac data
-- 2021-09-14	Gray	Include SQL temp table to force batch mode in Earnings and Claims processing
-- 2022-04-25	Gray	Update to remove AWW Int loss picks for accruing IBNR by earnings
-- 2023-04-22	Gray	Update to fix eBao policy source 
-- 2023-04-28	Gray	Add AWW INT Loss Pick source
-- 2024-01-16	Nisarg	Populate Validation Checks table
*/
BEGIN
SET NOCOUNT ON

--DECLARE @Period VARCHAR(10)='2020002'
DECLARE @Period_Start VARCHAR(10)	-- The first month of the YTD period
DECLARE @Period_End VARCHAR(10)		-- THe last month of the YTD period
SET @Period_Start=LEFT(@Period,4) + '/01'
SET @Period_End=LEFT(@Period,4) + '/' + RIGHT(@Period,2)


DECLARE @ReportingStartDate DATETIME=CAST((LEFT(@Period,4) + '-01-01') AS DATETIME)
DECLARE @ReportingEndDate DATETIME=CAST((LEFT(@Period,4) + '-' + RIGHT(@Period,2)+'-01') AS DATETIME)
	


		/***********************************
		Trick batch mode until column store indexes get created on base tables
		************************************/
        CREATE TABLE #ibnr_columnstore_helper (id int NOT NULL, INDEX c CLUSTERED COLUMNSTORE);





SELECT 
	@Period as SunPeriod,
	PolicySource,
	CASE 
		WHEN USBusinessType='International' THEN 'I'
		WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
		WHEN USBusinessType='Brokerage' THEN 'B'
		WHEN USBusinessType='Specialty' THEN 'S'
		WHEN USBusinessType='Reinsurance' THEN 'R'
		ELSE 'X' 
	END 	COLLATE DATABASE_DEFAULT  as Sun_T1_Code,
	TransactionBranchCode,
	TransactionInsurerCode,
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND PolicySource IN ('DRAGON','PREMIUM') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END		COLLATE DATABASE_DEFAULT Sun_T2_Code,
	CASE  
		WHEN TransactionInsurerCode='DNA' AND RiskLocationCountry='CANADA' AND T3.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T3.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
		WHEN PolicySource='DRAGON' AND T3.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T3.RESERVEGROUP COLLATE DATABASE_DEFAULT 
		ELSE T1.ActuarialLOB 
	END 	COLLATE DATABASE_DEFAULT  as ActuarialLOB,
	ISNULL(FinProdGroup,'Uncoded') as FinProdGroup,
	T1.YOA as PolicyYear,
	CASE WHEN AssumedDirectFlag='Assumed' THEN 'A' 
		WHEN AssumedDirectFlag='Direct' THEN 'D' 
		WHEN AssumedDirectFlag IS NULL THEN '-9999' 
		ELSE AssumedDirectFlag END as AssumedDirectFlag,
	CAST(LEFT(@Period,4) as VARCHAR(10)) as AccidentYear,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END as StateCode,
	CASE WHEN TransactionASLOB='Uncoded' THEN '0' ELSE TransactionASLOB END AS TransactionAslob,	
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP AS DECIMAL(6,5)) ELSE CAST(0 AS DECIMAL(6,5)) END  as TransactionICP,
	SUM([Earned Premium (USD)]) as EarnPremUSD,
	SUM([Earned Ceded Premium (USD)] ) as EarnCededPremUSD,
	CAST(0 as FLOAT) as LossPickPercentage,
	CAST(0 as FLOAT) as LossPickPercentageCeded,
	solvency_ii_regulatory_key as Sol2Key,
    isnull(T1.AwwFlag,'N') as AwwFlag, 
    isnull(T1.MasterAffiliateFlag,'-9999') 	COLLATE DATABASE_DEFAULT  AS MasterAffiliateFlag,
	isnull(T1.AFFILIATE_BRANCH_CD,'-9999') 	COLLATE DATABASE_DEFAULT AS [AFFILIATE_BRANCH_CD],
	isnull(T1.AFFILIATE_DEPT_CD,'-9999') 	COLLATE DATABASE_DEFAULT  AS [AFFILIATE_DEPT_CD],
	isnull(T1.AFFILIATE_GL_T1CODE,'-9999') 	COLLATE DATABASE_DEFAULT  AS [AFFILIATE_GL_T1CODE],
	CASE WHEN BranchGroup ='USA' THEN 'USA' WHEN BranchGroup='Bermuda' AND T1.[Product Department Code] <>'C9' THEN 'USA'  ELSE 'INT' END  collate database_default as MasterRegion,
	CASE WHEN Aff.AFFILIATE_BRANCH_GROUP_NAME='USA' THEN 'USA' WHEN Aff.AFFILIATE_BRANCH_GROUP_NAME='Bermuda' AND Aff.AFFILIATE_DEPT_CD<>'C9' THEN 'USA' WHEN ISNULL(Aff.AFFILIATE_BRANCH_GROUP_NAME,'-9999') NOT IN ('-9999','USA') THEN 'INT'  ELSE '-9999' END  collate database_default as AffiliateRegion,
	ISNULL([Assured Country], 'Uncoded') as AssuredCountry,
	ISNULL(RiskLocationCountry,'Uncoded') as RiskLocationCountry,
	ISNULL(SIF_OIF,'Uncoded') as OnShoreFlag,
	CASE WHEN [Product Group Name]='Property' THEN 'P' ELSE 'C' END as PropCasFlag	,
	T1.[Policy Number] as PolicyNumber,
	SUM([Earned Premium (Original)]) as EarnPremOrigCur,
	SUM([Earned Ceded Premium (Original)] ) as EarnCededPremOrigCur,
	OriginalCurrencyCode AS OrigCurCode,
	MBU,
	L01, 
	L02,
	L03,
	CAST(LEFT(@Period,4) as VARCHAR(10)) collate database_default  AS L04, -- L04 should be accidnt year for IBNR
	L05,
	L06,
	L07,
	L08,
	L09,
	L10,
	GD1 collate database_default AS GD1,
	CAST(NULL  AS VARCHAR(15)) AS AllocationSource,
	T1.CededPolicyNumber,
	GD8,
	SUM([Earned Premium (RPTCURR1)]) as EarnPremRpt1,
	SUM([Earned Ceded Premium (RPTCURR1)] ) as EarnCededPremRpt1,
	RPTCURR1_CD AS Rpt1CurCode,
	T1.[Participant Code] AS ParticipantCode,
	t1.LOB_CD AS TransactionLob
INTO
	#IBNR_WorkTable_Monthly_Earnings_Temp
FROM
	EARNINGS.dbo.TBL_EP_GP T1 LEFT OUTER JOIN
	EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE T3 ON T1.FinProdGroup=T3.FINANCIAL_PRODUCT_GRP collate database_default LEFT OUTER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW Aff on T1.[Policy Number]=Aff.PLCY_NBR collate database_default LEFT OUTER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL ON T1.[Policy Number]=ATT_POL.PLCY_NBR collate database_default LEFT JOIN
	#ibnr_columnstore_helper ON 1 = 0
WHERE 
	[AccountingPeriod] BETWEEN @Period_Start AND @Period_End
	AND TransactionREVCD='PRM'
	AND T1.PolicySource NOT IN ('VAULT','STEADFAST')
GROUP BY 
	PolicySource,
	CASE 
		WHEN USBusinessType='International' THEN 'I'
		WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
		WHEN USBusinessType='Brokerage' THEN 'B'
		WHEN USBusinessType='Specialty' THEN 'S'
		WHEN USBusinessType='Reinsurance' THEN 'R'
		ELSE 'X' 
	END	COLLATE DATABASE_DEFAULT ,
	TransactionBranchCode,
	TransactionInsurerCode,
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND PolicySource IN ('DRAGON','PREMIUM') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	COLLATE DATABASE_DEFAULT ,
	CASE  
		WHEN TransactionInsurerCode='DNA' AND RiskLocationCountry='CANADA' AND T3.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T3.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
		WHEN PolicySource='DRAGON' AND T3.RESERVEGROUP IS NOT NULL AND ISNULL(T1.AwwFlag,'N')<>'Y' THEN T3.RESERVEGROUP COLLATE DATABASE_DEFAULT 
		ELSE T1.ActuarialLOB 
	END	COLLATE DATABASE_DEFAULT ,
	ISNULL(FinProdGroup,'Uncoded'),
	T1.YOA,
	CASE WHEN AssumedDirectFlag='Assumed' THEN 'A' 
	WHEN AssumedDirectFlag='Direct' THEN 'D' 
	WHEN AssumedDirectFlag IS NULL THEN '-9999' 
	ELSE AssumedDirectFlag END,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END,
	CASE WHEN TransactionASLOB='Uncoded' THEN '0' ELSE TransactionASLOB END ,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP AS DECIMAL(6,5)) ELSE CAST(0 AS DECIMAL(6,5)) END ,
	solvency_ii_regulatory_key,
    isnull(T1.AwwFlag,'N'), 
    isnull(T1.MasterAffiliateFlag,'-9999') ,
	isnull(T1.[AFFILIATE_BRANCH_CD],'-9999'),
	isnull(T1.[AFFILIATE_DEPT_CD],'-9999') ,
	isnull(T1.[AFFILIATE_GL_T1CODE],'-9999') ,
	CASE WHEN BranchGroup ='USA' THEN 'USA' WHEN BranchGroup='Bermuda' AND T1.[Product Department Code] <>'C9' THEN 'USA'  ELSE 'INT' END ,
	CASE WHEN Aff.AFFILIATE_BRANCH_GROUP_NAME='USA' THEN 'USA' WHEN Aff.AFFILIATE_BRANCH_GROUP_NAME='Bermuda' AND Aff.AFFILIATE_DEPT_CD<>'C9' THEN 'USA' WHEN ISNULL(Aff.AFFILIATE_BRANCH_GROUP_NAME,'-9999') NOT IN ('-9999','USA') THEN 'INT'  ELSE '-9999' END,
	ISNULL([Assured Country], 'Uncoded'),
	ISNULL(RiskLocationCountry,'Uncoded'),
	ISNULL(SIF_OIF,'Uncoded'),
	CASE WHEN [Product Group Name]='Property' THEN 'P' ELSE 'C' END,
	T1.[Policy Number],
	OriginalCurrencyCode,
	MBU,
	L01, 
	L02,
	L03,
	L05,
	L06,
	L07,
	L08,
	L09,
	L10,
	GD1 collate DATABASE_DEFAULT,
	T1.CededPolicyNumber,
	GD8,
	RPTCURR1_CD,
	T1.[Participant Code],
	t1.LOB_CD

-- Update for 

UPDATE #IBNR_WorkTable_Monthly_Earnings_Temp 
SET EarnCededPremUSD=0,
    EarnCededPremOrigCur=0,
	EarnCededPremRpt1=0
FROM #IBNR_WorkTable_Monthly_Earnings_Temp Main 
	INNER JOIN IBNR.admin.CededIbnrAllocationExclusion CedEx ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
WHERE CedEx.AllocationSource = 'Dragon Monthly'



DELETE #IBNR_WorkTable_Monthly_Earnings_Temp WHERE EarnPremUSD=0 and EarnCededPremUSD=0 AND EarnPremOrigCur=0 AND EarnCededPremOrigCur=0 AND  EarnPremRpt1=0 and EarnCededPremRpt1=0

CREATE  INDEX idxTempMonthly ON #IBNR_WorkTable_Monthly_Earnings_Temp (TransactionInsurerCode,TransactionBranchCode,PolicySource,AwwFlag,MasterRegion,Sun_T2_Code)

SELECT DISTINCT TransactionInsurerCode,TransactionBranchCode,PolicySource , ISNULL(AwwFlag,'N') AS AwwFlag, MasterRegion, Sun_T2_Code, CAST(NULL AS VARCHAR(20)) AS AllocationSource INTO #AllocMap FROM #IBNR_WorkTable_Monthly_Earnings_Temp

CREATE  INDEX idxTempMonthly2 ON #AllocMap (TransactionInsurerCode,TransactionBranchCode,PolicySource,AwwFlag,MasterRegion,Sun_T2_Code)

UPDATE 
	#AllocMap
SET
	AllocationSource=LookupAllocSource.AllocationSource
FROM
	#AllocMap Main  
	LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
	OUTER APPLY
	(
		SELECT * FROM IBNR.dbo.GetAllocationSource (TransactionInsurerCode,TransactionBranchCode,PolicySource , ISNULL(AwwFlag,'N'), MasterRegion, Sun_T2_Code)  
	) LookupAllocSource




UPDATE 
	#IBNR_WorkTable_Monthly_Earnings_Temp
SET
	AllocationSource=AllocSrc.AllocationSource
FROM
	#IBNR_WorkTable_Monthly_Earnings_Temp Main 
	JOIN #AllocMap AllocSrc ON
		AllocSrc.TransactionInsurerCode = Main.TransactionInsurerCode
		AND AllocSrc.TransactionBranchCode = Main.TransactionBranchCode
		AND AllocSrc.AwwFlag = Main.AwwFlag
		AND AllocSrc.MasterRegion = Main.MasterRegion
		AND AllocSrc.PolicySource = Main.PolicySource
		AND AllocSrc.Sun_T2_Code = Main.Sun_T2_Code
	LEFT JOIN #ibnr_columnstore_helper ON 1 = 0


DECLARE @Format_Period VARCHAR(10)=REPLACE(@Period_End,'M','/')
	SELECT 
		LossPickFinProdGroup AS FinProdGroup,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit,
		ULAEPercent AS UlaePick,
		LossPickPercent + ISNULL(CatLoad,0) AS LossPick,
		LossPickPercentCeded + ISNULL(CededCatLoad,0) AS LossPickCeded
	INTO 
		#LossPick_Dragon 
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource='Dragon'

	SELECT 
		LossPickT1Code AS SunT1Code, 
		LossPickT2Code AS SunT2Code,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit,
		ULAEPercent AS UlaePick,
		LossPickPercent + ISNULL(CatLoad,0) AS LossPick,
		LossPickPercentCeded + ISNULL(CededCatLoad,0) AS LossPickCeded
	INTO 
		#LossPick_GeniusUS 
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource='Genius US'

	SELECT 
		LossPickT2Code AS SunT2Code,
		LossPickT7Code AS BranchCode,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit,
		ULAEPercent AS UlaePick,
		LossPickPercent + ISNULL(CatLoad,0) AS LossPick,
		LossPickPercentCeded + ISNULL(CededCatLoad,0) AS LossPickCeded
	INTO 
		#LossPick_GeniusINT 
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource='Genius'

	SELECT 
		InsurerCode,
		LossPickT2Code AS SunT2Code,
		LossPickT7Code AS BranchCode,
		YearOfAccount,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit,
		ULAEPercent AS UlaePick,
		LossPickPercent + ISNULL(CatLoad,0) AS LossPick,
		LossPickPercentCeded + ISNULL(CededCatLoad,0) AS LossPickCeded
	INTO 
		#LossPick_Lloyds
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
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
		LossPickPercent + ISNULL(CatLoad,0) AS LossPick,
		LossPickPercentCeded + ISNULL(CededCatLoad,0) AS LossPickCeded
	INTO 
		#LossPick_ActLob
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource IN ('AWW','CANADA','OVERRIDE','LLOYDS OVERRIDE','POLICY','AWW INT')

	-- AsiaPac L01, L03, L06 Loss picks
	SELECT 
		LossPickSource,
		L01,
		L03,
		L06,	
		ULAEPercent AS UlaePick,
		LossPickPercent + ISNULL(CatLoad,0) AS LossPick,
		LossPickPercentCeded + ISNULL(CededCatLoad,0) AS LossPickCeded
	INTO 
		#LossPick_AsiaPac
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource IN ('AsiaPac')
		

		-- Dragon/Finprod related Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Earnings_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded
		FROM
			#IBNR_WorkTable_Monthly_Earnings_Temp Main INNER JOIN 
			#LossPick_Dragon LP ON Main.FinProdGroup=LP.FinProdGroup  LEFT JOIN
			#ibnr_columnstore_helper ON 1 = 0
		WHERE
			AllocationSource IN ('Dragon','Genius INT') AND PolicySource='DRAGON' 
			AND NOT (Main.TransactionInsurerCode='DNA' AND RiskLocationCountry='CANADA')

		-- Genius US related Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Earnings_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded
		FROM
			#IBNR_WorkTable_Monthly_Earnings_Temp Main INNER JOIN 
			#LossPick_GeniusUS LP ON Main.Sun_T1_Code=LP.SunT1Code AND Main.Sun_T2_Code=LP.SunT2Code  
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0		
		WHERE
			AllocationSource IN ('Genius US') AND PolicySource='GENIUS' AND TransactionBranchCode NOT IN ('BDA','BERMUDA') -- Exclude the Bermuda branches as they still use INT loss picks

		-- Genius INT related Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Earnings_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded
		FROM
			#IBNR_WorkTable_Monthly_Earnings_Temp Main INNER JOIN 
			#LossPick_GeniusINT LP ON Main.Sun_T2_Code=LP.SunT2Code AND Main.TransactionBranchCode=LP.BranchCode
			LEFT JOIN 	#ibnr_columnstore_helper ON 1 = 0
		WHERE
			(AllocationSource='Genius Int' AND PolicySource='GENIUS') 
			OR 
			(AllocationSource='Genius US' AND PolicySource='GENIUS' AND TransactionBranchCode IN ('BDA','BERMUDA'))  -- Include Bermuda in INT loss picks
			OR
			(AllocationSource='Genius INT' AND PolicySource='DRAGON' AND TransactionBranchCode IN ('LONDON') AND Sun_T2_Code='C22')

		-- Lloyds related Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Earnings_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded
		FROM
			#IBNR_WorkTable_Monthly_Earnings_Temp Main INNER JOIN 
			#LossPick_Lloyds LP 
				ON Main.Sun_T2_Code=LP.SunT2Code 
				AND Main.TransactionBranchCode=LP.BranchCode
				AND Main.PolicyYear=LP.YearOfAccount
				AND Main.TransactionInsurerCode=LP.InsurerCode
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0		
		WHERE
			AllocationSource IN ('Lloyds','Lloyds US')


		-- Aww USA related Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Earnings_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded
		FROM
			#IBNR_WorkTable_Monthly_Earnings_Temp Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0		
		WHERE
			AllocationSource='AWW Usa'
			AND LP.LossPickSource='AWW'

		-- Aww INT related Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Earnings_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded
		FROM
			#IBNR_WorkTable_Monthly_Earnings_Temp Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0		
		WHERE
			AllocationSource='AWW Int'
			AND LP.LossPickSource='AWW INT'


		-- Canada specific Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Earnings_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded
		FROM
			#IBNR_WorkTable_Monthly_Earnings_Temp Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0		
		WHERE
			AllocationSource='Dragon'
			AND LP.LossPickSource='CANADA'


		-- Lloyds Override
		UPDATE 
			#IBNR_WorkTable_Monthly_Earnings_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded
		FROM
			#IBNR_WorkTable_Monthly_Earnings_Temp Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
				AND	Main.PolicyYear=LP.YearOfAccount
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0		
		WHERE
			AllocationSource='Lloyds'
			AND LP.LossPickSource='LLOYDS OVERRIDE'


		-- Override actuarial lob loss picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Earnings_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded
		FROM
			#IBNR_WorkTable_Monthly_Earnings_Temp Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0		
		WHERE
			LP.LossPickSource='OVERRIDE'
			AND Main.AllocationSource<>'Aww Int'

		-- Override policy loss picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Earnings_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded
		FROM
			#IBNR_WorkTable_Monthly_Earnings_Temp Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.PolicyNumber=LP.PolicyNumber COLLATE database_default
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0		
		WHERE
			LP.LossPickSource='POLICY'

		-- AsiaPac Loss Picks (based on L-codes)
		UPDATE 
			#IBNR_WorkTable_Monthly_Earnings_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded
		FROM
			#IBNR_WorkTable_Monthly_Earnings_Temp Main INNER JOIN 
			#LossPick_AsiaPac LP 
				ON Main.L01=LP.L01 COLLATE database_default
				AND Main.L03=LP.L03 COLLATE database_default
				AND Main.L06=Lp.L06 COLLATE database_default
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0		
		WHERE
			LP.LossPickSource='AsiaPac' AND Main.AllocationSource='AsiaPac'



	



SELECT
	pol.policy_source as PolicySource,
	CASE 
		WHEN RSC.TRANSACTION_INS_CD='DNA' AND POL.RISK_LOC_CTRY_NAME='CANADA' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
		WHEN CLAIM_SOURCE='iVOS' AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP 
		WHEN RSC.L01 IN ('ASC','AHC','AOZ','ALB') AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN rsc.ActuarialLob 
		ELSE ATT_POL.ACTUARIAL_LOB 
	END as ActuarialLOB,
	POL.BRANCH_CD TransactionBranchCode,
	CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END  as TransactionInsurerCode,
	CASE WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='-9999') /* OR POL.BRCHGRP_CD<>'USA')*/ THEN 'I' ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') END as Sun_T1_Code,
	CASE
		WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
		WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD IN ('RET') THEN 'RET'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL. PLCY_LOB_CD ='TRSM' THEN 'TRSM'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD ='FGP' THEN 'FGP'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.POLICY_SOURCE IN ('DRAGON','PREMIUM') THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
		ELSE POL.PLCY_PROD_DEPT_CD 
	END	Sun_T2_Code,
	ISNULL(RSC.FINPRODGROUP,'Uncoded') as FinProdGroup,
	POL.UW__1 as PolicyYear,
	POL.ASSMD_DIRECT_CD as AssumedDirectFlag,
	ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded') as AccidentYear,
	CAST(CASE WHEN ISNULL(POL.RISK_LOC_ST_CD, '-9999')='Not classified at this level' THEN '-9999' ELSE ISNULL(POL.RISK_LOC_ST_CD, '-9999') END as VARCHAR(30)) as StateCode,
	CLM_TXN_ASLOB as TransactionASLOB,
	CAST(ISNULL(TransactionICP,0) as MONEY) as TransactionICP,
	SUM(RSC.CLM_RES_USD) as ClaimReserveUSD,
--	SUM(CASE WHEN FX.ExchangeRate IS NOT NULL THEN RSC.CLM_RES_ORIG * FX.ExchangeRate ELSE RSC.CLM_RES_USD END) as ClaimReserveUSD_FX,
	SUM(rsc.clm_res_usd_GL_monthly) as ClaimReserveUSD_FX,
	SUM(RSC.CLM_RES_RI_USD) as ClaimReserve_RI_USD,
	SUM(rsc.clm_res_ri_usd_GL_monthly) as ClaimReserve_RI_USD_FX,
--	SUM(CASE WHEN FX.ExchangeRate IS NOT NULL THEN RSC.CLM_RES_RI_ORIG * FX.ExchangeRate ELSE RSC.CLM_RES_RI_USD END) as ClaimReserve_RI_USD_FX,
	SUM(RSC.CLM_RES_ORIG) as ClaimReserveOrigCur,
	SUM(RSC.CLM_RES_RI_ORIG) as CededClaimReserveOrigCur,
	SUM(RSC.CLM_PD_ORIG)  as PaidClaimOrigCur,
	SUM(RSC.CLM_PD_RI_ORIG)  as CededPaidClaimOrigCur,
	SUM(RSC.CLM_PD_USD)  as PaidClaim_USD,
	SUM(RSC.CLM_PD_RI_USD)  as PaidClaim_USD_RI,
	solvency_II_regulatory_key Sol2Key,
	isnull(ATT_POL.AwwFlag,'N') as AwwFlag,
    isnull(ATT_POL.MasterAffiliateFlag, '-9999') as MasterAffiliateFlag,
	isnull(AFF.[AFFILIATE_BRANCH_CD], '-9999') as [AFFILIATE_BRANCH_CD],
	isnull(AFF.[AFFILIATE_DEPT_CD], '-9999') as [AFFILIATE_DEPT_CD],
	isnull(AFF.[AFFILIATE_GL_T1CODE], '-9999') as [AFFILIATE_GL_T1CODE],
	CASE WHEN POL.BRCH_GRP_NAME ='USA' THEN 'USA' WHEN Pol.BRCH_GRP_NAME='Bermuda' AND POL.PLCY_PROD_DEPT_CD <>'C9' THEN 'USA' ELSE 'INT' END  collate database_default as MasterRegion,
	CASE WHEN AFF.AFFILIATE_BRANCH_GROUP_NAME='USA' THEN 'USA' WHEN Aff.AFFILIATE_BRANCH_GROUP_NAME='Bermuda' AND Aff.AFFILIATE_DEPT_CD<>'C9' THEN 'USA' WHEN ISNULL(AFF.AFFILIATE_BRANCH_GROUP_NAME,'-9999') NOT IN ('-9999','USA') THEN 'INT'  ELSE '-9999' END  collate database_default as AffiliateRegion,
	ISNULL(POL.ASSRD_CTRY,'Uncoded') as AssuredCountry,
	ISNULL(POL.RISK_LOC_CTRY_NAME,'Uncoded') as RiskLocationCountry,
	ISNULL(SIF_OIF,'Uncoded') as OnShoreFlag	,
	CASE WHEN POL.PROD_GRP_NAME='Property' THEN 'P' ELSE 'C' END as PropCasFlag,
	CURR.ORIG_CURR_CD as OrigCurCode,
	POL.PLCY_NBR as PolicyNumber,
	RSC.MBU,
	RSC.L01, 
	RSC.L02,
	RSC.L03,
	DL4M.L4 AS L04, /*RSC.L04,*/
	RSC.L05,
	RSC.L06,
	RSC.L07,
	RSC.L08,
	RSC.L09,
	RSC.L10,
	CASE 
		WHEN CLAIM_SOURCE='iVOS' THEN 'DRAGON' 
		WHEN CLM.CLAIM_SOURCE='EBAO' AND pol.policy_source='PREMIUM' THEN 'PREMIUM'
		ELSE RSC.GD1 
	END  collate database_default  GD1,
	GD8,
	RSC.RPTCURR1_CD AS Rpt1CurCode,
	SUM(ISNULL(RSC.CLM_RES_ORIG * RSC.RPTCURR1,0)) as ClaimReserveRpt1,
	SUM(ISNULL(RSC.CLM_RES_RI_ORIG * RSC.RPTCURR1,0)) as CededClaimReserveRpt1,
	SUM(ISNULL(RSC.CLM_PD_ORIG * RSC.RPTCURR1,0))  as PaidClaimRpt1,
	SUM(ISNULL(RSC.CLM_PD_RI_ORIG * RSC.RPTCURR1,0))  as CededPaidClaimRpt1,
	CAST(NULL AS VARCHAR(20)) AS AllocationSource,
	MapRi.plcy_nbr AS CededPolicyNumber,
	MapPart.part_cd AS ParticipantCode,
	pol.PLCY_LOB_CD AS TransactionLob
INTO		
	#IBNR_WorkTable_Monthly_Reserves  
FROM 
	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC INNER JOIN 
	EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON CLM.BE_ID=RSC.CLM_SECT_OID INNER JOIN
	EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL ON POL.MSTR_PLCY_CD=ATT_POL.MSTR_PLCY_CD INNER JOIN
	EDW_PREPROD.dbo.MAP_AUTH_STATUS AUTH ON RSC.AUTH_STATUS_OID=AUTH.BE_ID AND AUTH.END_DATE='9999-12-31' INNER JOIN
	EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY CURR ON RSC.ORIG_ORIG_CURR_OID=CURR.BE_ID AND CURR.END_DATE='12/31/9999'  INNER JOIN
	EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG RET ON RSC.AMOUNT_RETAINED_FLAG_OID=RET.BE_ID AND RET.END_DATE='12/31/9999' LEFT OUTER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW AFF ON ATT_POL.PLCY_NBR=AFF.PLCY_NBR 
	LEFT JOIN EDW_PREPROD.dbo.map_participant_edw MapPart ON RSC.part_oid=mappart.be_id
	LEFT JOIN EDW_PREPROD.dbo.map_policy_ri MapRI ON rsc.ceded_mstr_plcy_oid=MapRI.be_id
	LEFT JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE MAP_DRG_ACT_LOB ON RSC.FINPRODGROUP=MAP_DRG_ACT_LOB.FINANCIAL_PRODUCT_GRP COLLATE DATABASE_DEFAULT 
	LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
	OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.L4Mapping DL4M 
				WHERE  ISNULL(NULLIF(DL4M.accidentyear,'%'),ISNULL(YEAR(DT_LOSS_FROM),'') ) = ISNULL(YEAR(DT_LOSS_FROM),'')
					AND ISNULL(NULLIF(CAST(DL4M.cat_key AS VARCHAR(100)),'%'),coalesce(NULLIF(LVL1_CAT_CD,'-9999') COLLATE database_default, NULLIF(LVL2_CAT_CD,'-9999') COLLATE DATABASE_DEFAULT, NULLIF(LVL3_CAT_CD,'-9999') COLLATE database_default,'' COLLATE DATABASE_DEFAULT )) = coalesce(NULLIF(LVL1_CAT_CD,'-9999') COLLATE database_default, NULLIF(LVL2_CAT_CD,'-9999'),NULLIF(LVL3_CAT_CD,'-9999') COLLATE database_default,'' COLLATE database_default )
					AND ISNULL(NULLIF(CAST(DL4M.Source_System AS VARCHAR(100)),'%'),ISNULL(ATT_POL.POLICY_SOURCE,'') COLLATE database_default)= ISNULL(ATT_POL.POLICY_SOURCE,'') COLLATE database_default																	
		ORDER BY Priority_Key DESC  ) DL4M

WHERE
		rsc.accounting_period_date BETWEEN @ReportingStartDate AND @ReportingEndDate
		AND RET.BE_NAME='Not Retained'
		AND AUTH.AUTH_STATUS_NAME<>'Un-Authorised'
		AND ISNULL(RSC.CLM_TXN_HDR,'') NOT LIKE 'PROCEDE%HIST%ADJ'
		AND rsc.source_key NOT IN (12,13)  -- Vault, Steadfast
GROUP BY
	POl.policy_source,
	CASE 
		WHEN RSC.TRANSACTION_INS_CD='DNA' AND POL.RISK_LOC_CTRY_NAME='CANADA' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
		WHEN CLAIM_SOURCE='iVOS' AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP 
		WHEN RSC.L01 IN ('ASC','AHC','AOZ','ALB') AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN rsc.ActuarialLob 
		ELSE ATT_POL.ACTUARIAL_LOB 
	END,
	POL.BRANCH_CD ,
	CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END ,
	POL.BRANCH_CD ,
	CASE WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' /*OR POL.BRCHGRP_CD<>'USA'*/) THEN 'I' ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') END,
	CASE
		WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
		WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD IN ('RET') THEN 'RET'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD ='TRSM' THEN 'TRSM'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD ='FGP' THEN 'FGP'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.POLICY_SOURCE in ('DRAGON','PREMIUM') THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
		ELSE POL.PLCY_PROD_DEPT_CD 
	END,
	ISNULL(RSC.FINPRODGROUP,'Uncoded'),
	POL.UW__1,
	POL.ASSMD_DIRECT_CD,
	ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded'),
	CAST(CASE WHEN ISNULL(POL.RISK_LOC_ST_CD, '-9999')='Not classified at this level' THEN '-9999' ELSE ISNULL(POL.RISK_LOC_ST_CD, '-9999') END as VARCHAR(30)),
	CLM_TXN_ASLOB,
	CAST(ISNULL(TransactionICP,0) as MONEY),
	solvency_II_regulatory_key,
	ATT_POL.AwwFlag,
    ATT_POL.MasterAffiliateFlag,
	AFF.[AFFILIATE_BRANCH_CD],
	AFF.[AFFILIATE_DEPT_CD],
	AFF.[AFFILIATE_GL_T1CODE],
	CASE WHEN POL.BRCH_GRP_NAME ='USA' THEN 'USA' WHEN Pol.BRCH_GRP_NAME='Bermuda' AND POL.PLCY_PROD_DEPT_CD <>'C9' THEN 'USA' ELSE 'INT' END  collate database_default,
	CASE WHEN AFF.AFFILIATE_BRANCH_GROUP_NAME='USA' THEN 'USA' WHEN Aff.AFFILIATE_BRANCH_GROUP_NAME='Bermuda' AND Aff.AFFILIATE_DEPT_CD<>'C9' THEN 'USA' WHEN ISNULL(AFF.AFFILIATE_BRANCH_GROUP_NAME,'-9999') NOT IN ('-9999','USA') THEN 'INT'  ELSE '-9999' END  collate database_default,
	ISNULL(POL.ASSRD_CTRY,'Uncoded'),
	ISNULL(POL.RISK_LOC_CTRY_NAME,'Uncoded'),
	ISNULL(SIF_OIF,'Uncoded') ,
	CASE WHEN POL.PROD_GRP_NAME='Property' THEN 'P' ELSE 'C' END,
--	REPLACE(CLM_PERIOD.MONTH_CODE,'M','/'),
--	FORMAT(rsc.accounting_period_date,'yyyy/MM'),
	CURR.ORIG_CURR_CD,
	POL.PLCY_NBR,
	RSC.MBU,
	RSC.L01, 
	RSC.L02,
	RSC.L03,
	DL4M.L4, /*RSC.L04*/
	RSC.L05,
	RSC.L06,
	RSC.L07,
	RSC.L08,
	RSC.L09,
	RSC.L10,
		CASE 
		WHEN CLAIM_SOURCE='iVOS' THEN 'DRAGON' 
		WHEN CLM.CLAIM_SOURCE='EBAO' AND pol.policy_source='PREMIUM' THEN 'PREMIUM'
		ELSE RSC.GD1 
	END  collate database_default ,
	GD8,
	RSC.RPTCURR1_CD,
	MapRi.plcy_nbr,
	MapPart.part_cd,
	pol.PLCY_LOB_CD


DELETE #IBNR_WorkTable_Monthly_Reserves  
WHERE 	
	ClaimReserveUSD=0 AND
	ClaimReserveUSD_FX=0 AND 
    ClaimReserve_RI_USD=0 AND 
	ClaimReserve_RI_USD_FX=0 AND 
	PaidClaim_USD=0 AND 
	PaidClaimOrigCur=0 AND 
	PaidClaimRpt1=0 and
	PaidClaim_USD_RI=0 AND 
	CededPaidClaimOrigCur=0 AND 
	ClaimReserveRpt1=0 AND 
	CededClaimReserveRpt1 =0 AND 
	PaidClaimRpt1=0 AND 
	CededPaidClaimRpt1=0 AND 
	ClaimReserveOrigCur =0 AND
    CededClaimReserveOrigCur=0


SELECT DISTINCT TransactionInsurerCode,TransactionBranchCode,PolicySource , ISNULL(AwwFlag,'N') AS AwwFlag, MasterRegion, Sun_T2_Code, CAST(NULL AS VARCHAR(20)) AS AllocationSource INTO #AllocMapClaim
	 FROM #IBNR_WorkTable_Monthly_Reserves


UPDATE 
	#AllocMapClaim
SET
	AllocationSource=LookupAllocSource.AllocationSource
FROM
	#AllocMapClaim Main  LEFT JOIN
	#ibnr_columnstore_helper ON 1 = 0
	OUTER APPLY
	(
		SELECT * FROM IBNR.dbo.GetAllocationSource (TransactionInsurerCode,TransactionBranchCode,PolicySource , ISNULL(AwwFlag,'N'), MasterRegion, Sun_T2_Code)  
	) LookupAllocSource



UPDATE 
	#IBNR_WorkTable_Monthly_Reserves
SET
	AllocationSource=AllocSrc.AllocationSource
FROM
	#IBNR_WorkTable_Monthly_Reserves Main 
	JOIN #AllocMapClaim AllocSrc ON
		AllocSrc.TransactionInsurerCode = Main.TransactionInsurerCode
		AND AllocSrc.TransactionBranchCode = Main.TransactionBranchCode
		AND AllocSrc.AwwFlag = Main.AwwFlag
		AND AllocSrc.MasterRegion = Main.MasterRegion
		AND AllocSrc.PolicySource = Main.PolicySource
		AND AllocSrc.Sun_T2_Code = Main.Sun_T2_Code
	LEFT JOIN #ibnr_columnstore_helper ON 1 = 0


SELECT 
		PolicySource, 
		Sun_T1_Code, 
		TransactionBranchCode, 
		TransactionInsurerCode, 
		Sun_T2_Code, 
		ActuarialLOB, 
		CASE WHEN FinProdGroup IN ('7085464','Uncoded') THEN NULL ELSE FinProdGroup END AS FinProdGroup, 
		PolicyYear,
		AssumedDirectFlag,
		CASE WHEN StateCode IN ('-9999','NONE','NOOID') THEN NULL ELSE StateCode END StateCode,
		TransactionASLOB,
		AccidentYear,
		TransactionICP,
		Sol2Key,
		AwwFlag,
		MasterAffiliateFlag,
		AFFILIATE_BRANCH_CD,
		AFFILIATE_DEPT_CD,
		AFFILIATE_GL_T1CODE,
		MasterRegion,
		AffiliateRegion,
		AssuredCountry,
		CASE WHEN RiskLocationCountry IN ('Not classified at this level','Uncoded') THEN NULL ELSE RiskLocationCountry END AS RiskLocationCountry,
		OnShoreFlag,
		PropCasFlag,
		PolicyNumber,
		OrigCurCode,
		LossPickPercentage,
		LossPickPercentageCeded, 
		IBNR_LossPercentage,
		IBNR_AlaePercentage, 
		IBNR_GrossLossChange,
		IBNR_GrossAlaeChange, 
		IBNR_CededLossChange,
		IBNR_CededAlaeChange, 
		GrossIBNRChange, 
		CededIBNRChange,
		IBNR_GrossLossChangeOrigCur,
		IBNR_GrossAlaeChangeOrigCur, 
		IBNR_CededLossChangeOrigCur,
		IBNR_CededAlaeChangeOrigCur, 
		GrossIBNRChangeOrigCur, 
		CededIBNRChangeOrigCur,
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
		SUM(EarnPremUSD) AS EarnPremUSD, 
		SUM(EarnCededPremUSD) AS EarnCededPremUSD, 
		SUM(PaidClaim_USD) as PaidClaim_USD, 
		SUM(PaidClaim_USD_RI) as PaidClaim_USD_RI, 
		SUM(ClaimReserveUSD )  as ClaimReserveUSD, 
		SUM(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
		SUM(ClaimReserve_RI_USD)  as ClaimReserve_RI_USD, 
		SUM(ClaimReserve_RI_USD_FX ) as ClaimReserve_RI_USD_FX, 
		SUM(Accrued_GrossIBNR) as Accrued_GrossIBNR,
		SUM(Accrued_CededIBNR) as Accrued_CededIBNR,
		SUM(Accrued_GrossIBNROrigCur) as Accrued_GrossIBNROrigCur,
		SUM(Accrued_CededIBNROrigCur) as Accrued_CededIBNROrigCur,
		SUM(EarnPremOrigCur) as EarnPremOrigCur, 
		SUM(EarnCededPremOrigCur) as EarnCededPremOrigCur, 
		SUM(PaidClaimOrigCur) as PaidClaimOrigCur, 
		SUM(CededPaidClaimOrigCur) as CededPaidClaimOrigCur, 
		SUM(ClaimReserveOrigCur) as ClaimReserveOrigCur, 
		SUM(CededClaimReserveOrigCur) as CededClaimReserveOrigCur,
		AllocationSource,
		GD8,
		SUM(Accrued_GrossIBNRRpt1) as Accrued_GrossIBNRRpt1,
		SUM(Accrued_CededIBNRRpt1) as Accrued_CededIBNRRpt1,
		SUM(EarnPremRpt1) as EarnPremRpt1, 
		SUM(EarnCededPremRpt1) as EarnCededPremRpt1, 
		SUM(PaidClaimRpt1) as PaidClaimRpt1, 
		SUM(CededPaidClaimRpt1) as CededPaidClaimRpt1, 
		SUM(ClaimReserveRpt1) as ClaimReserveRpt1, 
		SUM(CededClaimReserveRpt1) as CededClaimReserveRpt1,
		Rpt1CurCode,
		GrossIBNRChangeRpt1, 
		CededIBNRChangeRPt1,
		CededPolicyNumber,
		ParticipantCode,
		TransactionLob
INTO 
	#IBNR_WorkTable_Monthly_Final_Temp
FROM 
	(
	SELECT 
		PolicySource COLLATE database_default AS PolicySource , 
		Sun_T1_Code COLLATE database_default 	as Sun_T1_Code, 
		TransactionBranchCode COLLATE database_default AS TransactionBranchCode, 
		TransactionInsurerCode COLLATE database_default as TransactionInsurerCode, 
		Sun_T2_Code COLLATE database_default AS Sun_T2_Code, 
		ActuarialLOB COLLATE database_default as ActuarialLOB, 
		FinProdGroup COLLATE DATABASE_DEFAULT  as FinProdGroup, 
		PolicyYear  as PolicyYear ,
		AssumedDirectFlag  COLLATE database_default as AssumedDirectFlag,
		StateCode COLLATE database_default as StateCode,
		TransactionASLOB COLLATE database_default as TransactionASLOB,
		AccidentYear COLLATE database_default as AccidentYear,
		TransactionICP  as TransactionICP,
		Sol2Key,
		AwwFlag COLLATE database_default  AS AwwFlag,
		MasterAffiliateFlag COLLATE database_default  AS MasterAffiliateFlag,
		AFFILIATE_BRANCH_CD collate database_default as [AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD] collate database_default as  [AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE] collate database_default as [AFFILIATE_GL_T1CODE],
		MasterRegion COLLATE database_default AS MasterRegion,
		AffiliateRegion COLLATE database_default AS AffiliateRegion,
		AssuredCountry collate database_default as AssuredCountry,
		RiskLocationCountry collate database_default as RiskLocationCountry,
		OnShoreFlag collate database_default as OnShoreFlag,
		PropCasFlag collate database_default as PropCasFlag,
		PolicyNumber collate database_default as PolicyNumber,
		OrigCurCode collate database_default as OrigCurCode,
		MBU COLLATE database_default  AS MBU,
		L01 COLLATE database_default  AS L01, 
		L02 COLLATE database_default  AS L02,
		L03 COLLATE database_default AS L03,
		L04 COLLATE database_default AS L04,
		L05 COLLATE database_default AS L05,
		L06 COLLATE database_default AS L06,
		L07 COLLATE database_default AS L07,
		L08 COLLATE database_default AS L08,
		L09 COLLATE database_default AS L09,
		L10 COLLATE database_default AS L10,
		GD1 COLLATE database_default AS GD1,
		CAST(0 AS FLOAT)  as EarnPremUSD, 
		CAST(0 as FLOAT)  as EarnCededPremUSD, 
		CAST(PaidClaim_USD as FLOAT)  as PaidClaim_USD, 
		CAST(PaidClaim_USD_RI as FLOAT) as PaidClaim_USD_RI, 
		CAST(ClaimReserveUSD as FLOAT)  as ClaimReserveUSD, 
		CAST(ClaimReserveUSD_FX as FLOAT) as ClaimReserveUSD_FX, 
		CAST(ClaimReserve_RI_USD as FLOAT)  as ClaimReserve_RI_USD, 
		CAST(ClaimReserve_RI_USD_FX as FLOAT) as ClaimReserve_RI_USD_FX, 
		CAST(0 as FLOAT) as Accrued_GrossIBNR,
		CAST(0 as FLOAT) as Accrued_CededIBNR,
		CAST(0 as FLOAT) as LossPickPercentage,
		CAST(0 as FLOAT) as LossPickPercentageCeded, 
		CAST(0 as FLOAT) as IBNR_LossPercentage,
		CAST(0 as FLOAT) as IBNR_AlaePercentage, 
		CAST(0 as FLOAT) as IBNR_GrossLossChange,
		CAST(0 as FLOAT) as IBNR_GrossAlaeChange, 
		CAST(0 as FLOAT) as IBNR_CededLossChange,
		CAST(0 as FLOAT) as IBNR_CededAlaeChange, 
		CAST(0 as FLOAT) as GrossIBNRChange, 
		CAST(0 as FLOAT) as CededIBNRChange,
		-- OC Additions
		CAST(0 as FLOAT) as IBNR_GrossLossChangeOrigCur,
		CAST(0 as FLOAT) as IBNR_GrossAlaeChangeOrigCur, 
		CAST(0 as FLOAT) as IBNR_CededLossChangeOrigCur,
		CAST(0 as FLOAT) as IBNR_CededAlaeChangeOrigCur, 
		CAST(0 as FLOAT) as GrossIBNRChangeOrigCur, 
		CAST(0 as FLOAT) as CededIBNRChangeOrigCur,
		CAST(0 as FLOAT) as Accrued_GrossIBNROrigCur,
		CAST(0 as FLOAT) as Accrued_CededIBNROrigCur,
		CAST(0 as FLOAT) as EarnPremOrigCur, 
		CAST(0 as FLOAT) as EarnCededPremOrigCur, 
		CAST(PaidClaimOrigCur as FLOAT) as PaidClaimOrigCur, 
		CAST(CededPaidClaimOrigCur as FLOAT) as CededPaidClaimOrigCur, 
		CAST(ClaimReserveOrigCur as FLOAT) as ClaimReserveOrigCur, 
		CAST(CededClaimReserveOrigCur as FLOAT) as CededClaimReserveOrigCur,
		-- End OC Additions
		AllocationSource,
		GD8	COLLATE database_default AS GD8,	
		-- RPT1 Additions
		CAST(0 as FLOAT) as GrossIBNRChangeRpt1, 
		CAST(0 as FLOAT) as CededIBNRChangeRpt1,
		CAST(0 as FLOAT) as Accrued_GrossIBNRRpt1,
		CAST(0 as FLOAT) as Accrued_CededIBNRRpt1,
		CAST(0 as FLOAT) as EarnPremRpt1, 
		CAST(0 as FLOAT) as EarnCededPremRpt1, 
		CAST(PaidClaimRpt1 as FLOAT) as PaidClaimRpt1, 
		CAST(CededPaidClaimRpt1 as FLOAT) as CededPaidClaimRpt1, 
		CAST(ClaimReserveRpt1 as FLOAT) as ClaimReserveRpt1, 
		CAST(CededClaimReserveRpt1 as FLOAT) as CededClaimReserveRpt1,
		Rpt1CurCode,
		CededPolicyNumber COLLATE DATABASE_DEFAULT CededPolicyNumber,
		ParticipantCode  COLLATE DATABASE_DEFAULT ParticipantCode,
		TransactionLob COLLATE DATABASE_DEFAULT TransactionLob

	FROM
 		#IBNR_WorkTable_Monthly_Reserves 
UNION ALL
	SELECT 
		PolicySource COLLATE database_default AS PolicySource , 
		Sun_T1_Code COLLATE database_default 	as Sun_T1_Code, 
		TransactionBranchCode COLLATE database_default AS TransactionBranchCode, 
		TransactionInsurerCode COLLATE database_default as TransactionInsurerCode, 
		Sun_T2_Code COLLATE database_default AS Sun_T2_Code, 
		ActuarialLOB COLLATE database_default as ActuarialLOB, 
		FinProdGroup COLLATE database_default as FinProdGroup, 
		PolicyYear  as PolicyYear ,
		AssumedDirectFlag  COLLATE database_default as AssumedDirectFlag,
		StateCode COLLATE database_default as StateCode,
		TransactionASLOB COLLATE database_default as TransactionASLOB,
		AccidentYear COLLATE database_default as AccidentYear,
		TransactionICP  as TransactionICP,
		Sol2Key,
		AwwFlag COLLATE database_default AS AwwFlag,
		MasterAffiliateFlag COLLATE database_default AS MasterAffiliateFlag,
		AFFILIATE_BRANCH_CD collate database_default as [AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD] collate database_default as  [AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE] collate database_default as [AFFILIATE_GL_T1CODE],
		MasterRegion COLLATE database_default AS MasterRegion,
		AffiliateRegion COLLATE database_default AS AffiliateRegion,
		AssuredCountry collate database_default as AssuredCountry,
		RiskLocationCountry collate database_default as RiskLocationCountry,
		OnShoreFlag collate database_default as OnShoreFlag,
		PropCasFlag collate database_default as PropCasFlag,
		PolicyNumber collate database_default as PolicyNumber,
		OrigCurCode collate database_default as OrigCurCode,
		MBU COLLATE database_default  AS MBU,
		L01 COLLATE database_default  AS L01, 
		L02 COLLATE database_default  AS L02,
		L03 COLLATE database_default AS L03,
		L04 COLLATE database_default AS L04,
		L05 COLLATE database_default AS L05,
		L06 COLLATE database_default AS L06,
		L07 COLLATE database_default AS L07,
		L08 COLLATE database_default AS L08,
		L09 COLLATE database_default AS L09,
		L10 COLLATE database_default AS L10,
		GD1 COLLATE database_default AS GD1,
		CAST(EarnPremUSD AS FLOAT)  as EarnPremUSD, 
		CAST(EarnCededPremUSD as FLOAT)  as EarnCededPremUSD, 
		CAST(0 as FLOAT) as PaidClaim_USD, 
		CAST(0 as FLOAT) as PaidClaim_USD_RI, 
		CAST(0 as FLOAT) as ClaimReserveUSD, 
		CAST(0 as FLOAT) as ClaimReserveUSD_FX, 
		CAST(0 as FLOAT) as ClaimReserve_RI_USD, 
		CAST(0 as FLOAT) as ClaimReserve_RI_USD_FX, 
		CAST((T2.EarnPremUSD * T2.LossPickPercentage) as FLOAT) as Accrued_GrossIBNR,
		CAST((T2.EarnCededPremUSD * T2.LossPickPercentageCeded) as FLOAT) as Accrued_CededIBNR,
		CAST(T2.LossPickPercentage as FLOAT) as LossPickPercentage,
		CAST(T2.LossPickPercentageCeded as FLOAT) as LossPickPercentageCeded, 
		CAST(0 as FLOAT) as IBNR_LossPercentage,
		CAST(0 as FLOAT) as IBNR_AlaePercentage, 
		CAST(0 as FLOAT) as IBNR_GrossLossChange,
		CAST(0 as FLOAT) as IBNR_GrossAlaeChange, 
		CAST(0 as FLOAT) as IBNR_CededLossChange,
		CAST(0 as FLOAT) as IBNR_CededAlaeChange, 
		CAST(0 as FLOAT) as GrossIBNRChange, 
		CAST(0 as FLOAT) as CededIBNRChange,
		-- OC Additions
		CAST(0 as FLOAT) as IBNR_GrossLossChangeOrigCur,
		CAST(0 as FLOAT) as IBNR_GrossAlaeChangeOrigCur, 
		CAST(0 as FLOAT) as IBNR_CededLossChangeOrigCur,
		CAST(0 as FLOAT) as IBNR_CededAlaeChangeOrigCur, 
		CAST(0 as FLOAT) as GrossIBNRChangeOrigCur, 
		CAST(0 as FLOAT) as CededIBNRChangeOrigCur,
		CAST((T2.EarnPremOrigCur * T2.LossPickPercentage) as FLOAT) as Accrued_GrossIBNROrigCur,
		CAST((T2.EarnCededPremOrigCur * T2.LossPickPercentageCeded) as FLOAT) as Accrued_CededIBNROrigCur,
		CAST(EarnPremOrigCur as FLOAT) as EarnPremOrigCur, 
		CAST(EarnCededPremOrigCur as FLOAT) as EarnCededPremOrigCur, 
		CAST(0 as FLOAT) as PaidClaimOrigCur, 
		CAST(0 as FLOAT) as CededPaidClaimOrigCur, 
		CAST(0 as FLOAT) as ClaimReserveOrigCur, 
		CAST(0 as FLOAT) as CededClaimReserveOrigCur,
		AllocationSource		,
		GD8	COLLATE database_default AS GD8	,
		-- RPT1 Additions
		CAST(0 as FLOAT) as GrossIBNRChangeRpt1, 
		CAST(0 as FLOAT) as CededIBNRChangeRpt1,
		CAST((T2.EarnPremRpt1 * T2.LossPickPercentage) as FLOAT) as Accrued_GrossIBNRRpt1,
		CAST((T2.EarnCededPremRpt1 * T2.LossPickPercentageCeded) as FLOAT) as Accrued_CededIBNRRpt1,
		CAST(EarnPremRpt1 as FLOAT) as EarnPremRpt1, 
		CAST(EarnCededPremRpt1 as FLOAT) as EarnCededPremRpt1, 
		CAST(0 as FLOAT) as PaidClaimRpt1, 
		CAST(0 as FLOAT) as CededPaidClaimRpt1, 
		CAST(0 as FLOAT) as ClaimReserveRpt1, 
		CAST(0 as FLOAT) as CededClaimReserveRpt1,
		Rpt1CurCode,
		CededPolicyNumber COLLATE DATABASE_DEFAULT CededPolicyNumber,
		ParticipantCode COLLATE DATABASE_DEFAULT ParticipantCode ,
		TransactionLob COLLATE DATABASE_DEFAULT TransactionLob
	FROM
		#IBNR_WorkTable_Monthly_Earnings_temp /*#IBNR_WorkTable_Monthly_Earnings*/ T2
	) T_Merged
GROUP BY 
		PolicySource , 
		Sun_T1_Code, 
		TransactionBranchCode, 
		TransactionInsurerCode, 
		Sun_T2_Code, 
		ActuarialLOB, 
		CASE WHEN FinProdGroup IN ('7085464','Uncoded') THEN NULL ELSE FinProdGroup END, 
		PolicyYear ,
		AssumedDirectFlag,
		CASE WHEN StateCode IN ('-9999','NONE','NOOID') THEN NULL ELSE StateCode END,
		TransactionASLOB,
		AccidentYear,
		TransactionICP,
		Sol2Key,
		AwwFlag,
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE],
		MasterRegion,
		AffiliateRegion,
		AssuredCountry,
		CASE WHEN RiskLocationCountry IN ('Not classified at this level','Uncoded') THEN NULL ELSE RiskLocationCountry END,
		OnShoreFlag,
		PropCasFlag,
		PolicyNumber,
		OrigCurCode,
		LossPickPercentage,
		LossPickPercentageCeded, 
		IBNR_LossPercentage,
		IBNR_AlaePercentage, 
		IBNR_GrossLossChange,
		IBNR_GrossAlaeChange, 
		IBNR_CededLossChange,
		IBNR_CededAlaeChange, 
		GrossIBNRChange, 
		CededIBNRChange,
		IBNR_GrossLossChangeOrigCur,
		IBNR_GrossAlaeChangeOrigCur, 
		IBNR_CededLossChangeOrigCur,
		IBNR_CededAlaeChangeOrigCur, 
		GrossIBNRChangeOrigCur, 
		CededIBNRChangeOrigCur,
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
		AllocationSource,
		GD8	,
		Rpt1CurCode,
		GrossIBNRChangeRpt1, 
		CededIBNRChangeRpt1,
		CededPolicyNumber,
		ParticipantCode,
		TransactionLob 

		-- Dragon/Finprod related Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Final_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded,
			IBNR_LossPercentage=LP.LossSplit,
			IBNR_AlaePercentage=LP.AlaeSplit
		FROM
			#IBNR_WorkTable_Monthly_Final_Temp Main INNER JOIN 
			#LossPick_Dragon LP ON Main.FinProdGroup=LP.FinProdGroup
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
		WHERE
			AllocationSource IN ('Dragon','Genius INT') AND PolicySource='DRAGON' 
			AND NOT (Main.TransactionInsurerCode='DNA' AND RiskLocationCountry='CANADA')


		-- Genius US related Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Final_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded,
			IBNR_LossPercentage=LP.LossSplit,
			IBNR_AlaePercentage=LP.AlaeSplit
		FROM
			#IBNR_WorkTable_Monthly_Final_Temp Main INNER JOIN 
			#LossPick_GeniusUS LP ON Main.Sun_T1_Code=LP.SunT1Code AND Main.Sun_T2_Code=LP.SunT2Code
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
		WHERE
			AllocationSource IN ('Genius US') AND PolicySource='GENIUS' AND TransactionBranchCode NOT IN ('BDA','BERMUDA') -- Exclude the Bermuda branches as they still use INT loss picks

		-- Genius INT related Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Final_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded,
			IBNR_LossPercentage=LP.LossSplit,
			IBNR_AlaePercentage=LP.AlaeSplit
		FROM
			#IBNR_WorkTable_Monthly_Final_Temp Main INNER JOIN 
			#LossPick_GeniusINT LP ON Main.Sun_T2_Code=LP.SunT2Code AND Main.TransactionBranchCode=LP.BranchCode
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
		WHERE
			(AllocationSource='Genius Int' AND PolicySource='GENIUS') 
			OR 
			(AllocationSource='Genius US' AND PolicySource='GENIUS' AND TransactionBranchCode IN ('BDA','BERMUDA'))  -- Include Bermuda in INT loss picks
			OR
			(AllocationSource='Genius INT' AND PolicySource='DRAGON' AND TransactionBranchCode IN ('LONDON') AND Sun_T2_Code='C22')


		-- Lloyds related Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Final_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded,
			IBNR_LossPercentage=LP.LossSplit,
			IBNR_AlaePercentage=LP.AlaeSplit
		FROM
			#IBNR_WorkTable_Monthly_Final_Temp Main INNER JOIN 
			#LossPick_Lloyds LP 
				ON Main.Sun_T2_Code=LP.SunT2Code 
				AND Main.TransactionBranchCode=LP.BranchCode
				AND Main.PolicyYear=LP.YearOfAccount
				AND Main.TransactionInsurerCode=LP.InsurerCode
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
		WHERE
			AllocationSource IN ('Lloyds','Lloyds US')			


		-- Aww USA related Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Final_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded,
			IBNR_LossPercentage=LP.LossSplit,
			IBNR_AlaePercentage=LP.AlaeSplit
		FROM
			#IBNR_WorkTable_Monthly_Final_Temp Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
		WHERE
			AllocationSource='AWW Usa'
			AND LP.LossPickSource='AWW'

		-- Aww INT related Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Final_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded,
			IBNR_LossPercentage=LP.LossSplit,
			IBNR_AlaePercentage=LP.AlaeSplit
		FROM
			#IBNR_WorkTable_Monthly_Final_Temp Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
		WHERE
			AllocationSource='AWW Int'
			AND LP.LossPickSource='AWW INT'


		-- Canada specific Loss Picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Final_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded,
			IBNR_LossPercentage=LP.LossSplit,
			IBNR_AlaePercentage=LP.AlaeSplit
		FROM
			#IBNR_WorkTable_Monthly_Final_Temp Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
		WHERE
			AllocationSource='Dragon'
			AND LP.LossPickSource='CANADA'


		-- Lloyds Override
		UPDATE 
			#IBNR_WorkTable_Monthly_Final_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded,
			IBNR_LossPercentage=LP.LossSplit,
			IBNR_AlaePercentage=LP.AlaeSplit
		FROM
			#IBNR_WorkTable_Monthly_Final_Temp Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
				AND	Main.PolicyYear=LP.YearOfAccount
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
		WHERE
			AllocationSource='Lloyds'
			AND LP.LossPickSource='LLOYDS OVERRIDE'


		-- Override actuarial lob loss picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Final_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded,
			IBNR_LossPercentage=LP.LossSplit,
			IBNR_AlaePercentage=LP.AlaeSplit
		FROM
			#IBNR_WorkTable_Monthly_Final_Temp Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
		WHERE
			LP.LossPickSource='OVERRIDE'
			AND Main.AllocationSource<>'Aww Int'


		-- Override policy loss picks
		UPDATE 
			#IBNR_WorkTable_Monthly_Final_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded,
			IBNR_LossPercentage=LP.LossSplit,
			IBNR_AlaePercentage=LP.AlaeSplit
		FROM
			#IBNR_WorkTable_Monthly_Final_Temp Main INNER JOIN 
			#LossPick_ActLob LP 
				ON Main.PolicyNumber=LP.PolicyNumber
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
		WHERE
			LP.LossPickSource='POLICY'



		-- AsiaPac Loss Picks (based on L-codes)
		UPDATE 
			#IBNR_WorkTable_Monthly_Final_Temp
		SET
			LossPickPercentage=LP.LossPick,
			LossPickPercentageCeded=LP.LossPickCeded
		FROM
			#IBNR_WorkTable_Monthly_Final_Temp Main INNER JOIN 
			#LossPick_AsiaPac LP 
				ON Main.L01=LP.L01 COLLATE database_default 
				AND Main.L03=LP.L03 COLLATE database_default
				AND Main.L06=Lp.L06 COLLATE database_default
			LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
		WHERE
			LP.LossPickSource='AsiaPac' AND Main.AllocationSource='AsiaPac'




-- Calculate the IBNR now
UPDATE
	#IBNR_WorkTable_Monthly_Final_Temp
SET
	GrossIBNRChange=ISNULL(Accrued_GrossIBNR,0) - ISNULL(PaidClaim_USD,0) - ISNULL(ClaimReserveUSD_FX,0) ,
	CededIBNRChange=ISNULL(Accrued_CededIBNR,0) - ISNULL(PaidClaim_USD_RI,0) - ISNULL(ClaimReserve_RI_USD_FX,0),
	GrossIBNRChangeOrigCur=ISNULL(Accrued_GrossIBNROrigCur,0) - ISNULL(PaidClaimOrigCur,0) - ISNULL(ClaimReserveOrigCur,0) ,
	CededIBNRChangeOrigCur=ISNULL(Accrued_CededIBNROrigCur,0) - ISNULL(CededPaidClaimOrigCur,0) - ISNULL(CededClaimReserveOrigCur,0),
	GrossIBNRChangeRpt1=ISNULL(Accrued_GrossIBNRRpt1,0) - ISNULL(PaidClaimRpt1,0) - ISNULL(ClaimReserveRpt1,0) ,
	CededIBNRChangeRpt1=ISNULL(Accrued_CededIBNRRpt1,0) - ISNULL(CededPaidClaimRpt1,0) - ISNULL(CededClaimReserveRpt1,0)



-- Calcuate the LOSS/ALAE Amounts for Gross and Ceded
UPDATE
	#IBNR_WorkTable_Monthly_Final_Temp
SET
	IBNR_GrossLossChange=GrossIBNRChange * IBNR_LossPercentage,
	IBNR_GrossAlaeChange=GrossIBNRChange * IBNR_AlaePercentage,
	IBNR_CededLossChange=CededIBNRChange * IBNR_LossPercentage,
	IBNR_CededAlaeChange=CededIBNRChange * IBNR_AlaePercentage,
	IBNR_GrossLossChangeOrigCur=GrossIBNRChangeOrigCur * IBNR_LossPercentage,
	IBNR_GrossAlaeChangeOrigCur=GrossIBNRChangeOrigCur * IBNR_AlaePercentage,
	IBNR_CededLossChangeOrigCur=CededIBNRChangeOrigCur * IBNR_LossPercentage,
	IBNR_CededAlaeChangeOrigCur=CededIBNRChangeOrigCur * IBNR_AlaePercentage

-- Backil RPT amounts for AsiaPac with USD currency
UPDATE
	#IBNR_WorkTable_Monthly_Final_Temp
SET	
	GrossIBNRChangeRpt1  = GrossIBNRChange, 
	CededIBNRChangeRpt1 = CededIBNRChange,
	Accrued_GrossIBNRRpt1 = Accrued_GrossIBNR,
	Accrued_CededIBNRRpt1 = Accrued_CededIBNR,
	EarnPremRpt1 = EarnPremUSD, 
	EarnCededPremRpt1 = EarnCededPremUSD, 
	PaidClaimRpt1 = PaidClaim_USD, 
	CededPaidClaimRpt1 = PaidClaim_USD_RI, 
	ClaimReserveRpt1 = ClaimReserveUSD_FX, 
	CededClaimReserveRpt1 = ClaimReserve_RI_USD_FX,
	Rpt1CurCode='USD'
WHERE
	AllocationSource='AsiaPac' AND L01='ALB'


-- Ensure all ceded policy numbers and participants have been mapped in IBNR map schema
	----------------------------------------------------
	-- Ceded Policy 
	----------------------------------------------------
	MERGE INTO 
		IBNR.map.CededPolicy AS CededPolTarget
	 USING (SELECT DISTINCT PLCY_NBR AS CededPolicyNumber FROM EDW_PREPROD.dbo.MAP_POLICY_RI WHERE ISNULL(PLCY_NBR,'Uncoded') NOT IN ('Not Classified at this level','Uncoded')) CededPolicySRC
		ON CededPolicySRC.CededPolicyNumber = CededPolTarget.CededPolicyNumber COLLATE database_default
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(CededPolicySRC.CededPolicyNumber)
		OUTPUT GETDATE(),'CededPolicy',Inserted.CededPolicyID, Inserted.CededPolicyNumber,NULL,NULL INTO IBNR.map.LastMergedData; 

----------------------------------------------------
-- Transaction LOB
----------------------------------------------------

	MERGE INTO 
		IBNR.map.TransactionLOB AS LobTarget
	 USING (SELECT DISTINCT TRANSACTION_LINE_OF_BUSIN COLLATE database_default AS TransactionLob FROM EDW_PREPROD.dbo.MAP_TRANSACTION_LOB WHERE END_DATE='9999-12-31'
			 AND TRANSACTION_LINE_OF_BUSIN<>'Not classified at this level'
			) LobSRC
		ON LobSRC.TransactionLOB = LobTarget.TransactionLOB 
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(LobSRC.TransactionLOB)
		OUTPUT GETDATE(),'TransactionLOB',Inserted.TransactionLOBID, Inserted.TransactionLOB,NULL,NULL INTO IBNR.map.LastMergedData; 


	----------------------------------------------------
	-- Paricitpant
	----------------------------------------------------

	SELECT DISTINCT 
		LTRIM(RTRIM(PART_CD)) COLLATE database_default AS ParticipantCode, 
		LTRIM(RTRIM(PART_LEGAL_NM)) COLLATE database_default AS ParticipantName,
		LTRIM(RTRIM(PART_CTRY)) COLLATE database_default AS ParticipantCountry
	INTO 
		#PartName
	FROM 
		EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW
	WHERE 
		END_DATE='9999-12-31'
		AND PART_CD NOT IN ( 'Not Classified at this level','TOKI0838')

	-- remove any participant code dupes (has sometimes been the case since Procede implementation)
	IF EXISTS (SELECT ParticipantCode, COUNT(0) AS RowCnt FROM #PartName GROUP BY ParticipantCode HAVING COUNT(0)>1)
	BEGIN
		-- remove dupes
		DECLARE @PartCode VARCHAR(25)=NULL
		DECLARE @RowCnt INT=0
		SELECT ParticipantCode, COUNT(0) AS RowCnt INTO #tmpFix FROM #PartName GROUP BY ParticipantCode HAVING COUNT(0)>1

		DECLARE rsDupeList CURSOR FOR SELECT ParticipantCode, RowCnt FROM #tmpFIx
		OPEN rsDupeList
		FETCH NEXT FROM rsDupeList INTO @PartCode,@RowCnt
		WHILE @@FETCH_STATUS=0
		BEGIN
			DELETE TOP (@RowCnt-1) FROM #PartName WHERE ParticipantCode=@PartCode
			FETCH NEXT FROM rsDupeList INTO @PartCode,@RowCnt
		END
		CLOSE rsDupeList
		DEALLOCATE rsDupeList
	END


	MERGE INTO  
		IBNR.map.Participant AS PartTarget
	 USING #PartName PartSRC
		ON PartSRC.ParticipantCode = PartTarget.ParticipantCode
	 WHEN MATCHED AND (PartSRC.ParticipantName<> PartTarget.ParticipantName OR PartSRC.ParticipantCountry<>PartTarget.ParticipantCountry) THEN 
		UPDATE
		 SET 
			PartTarget.ParticipantName = PartSRC.ParticipantName,
			PartTarget.ParticipantCountry = ISNULL(PartSRC.ParticipantCountry,'Uncoded')
	 WHEN NOT MATCHED THEN 
		INSERT VALUES( PartSRC.ParticipantCode, PartSRC.ParticipantName, ISNULL(PartSRC.ParticipantCountry,'Uncoded') )
		OUTPUT GETDATE(),'ParticipantInsert',Inserted.ParticipantID, Inserted.ParticipantCode,Inserted.ParticipantName,Inserted.ParticipantCountry INTO IBNR.map.LastMergedData; 
-- End Mapping 


-- Override AY/L04's prior to 2002 for Premium SG and Premium HK
UPDATE 
	#IBNR_WorkTable_Monthly_Final_Temp 
SET 
	AccidentYear=2002,
	L04='2002'
WHERE
	PolicySource='PREMIUM'
	AND AccidentYear<2002
-- End Override

-- Special handling for Covid CAT as it doesn't follow typical L04 rules (per US actuarial as they don't want CAT IBNR for any actuarial lobs outside of 'Bermuda GP' and 'Property')
	UPDATE 
		#IBNR_WorkTable_Monthly_Final_Temp
	SET
		L04=AccidentYear
	WHERE
		(AllocationSource IN ('Dragon','Aww USA') and L04='2020CAT01' AND ActuarialLOB <> 'Property')
		OR
		(AllocationSource IN ('Genius US') and L04='2020CAT01' AND ActuarialLOB <> 'Bermuda GP')
-- End special rule for Covid IBNR USD Cats


			
DELETE IBNR.dbo.IBNR_WorkTable_Monthly_Final WHERE SunPeriod=@Period 

INSERT INTO IBNR.dbo.IBNR_WorkTable_Monthly_Final
	(
	SunPeriod, 
	PolicySource, 
	Sun_T1_Code, 
	TransactionBranchCode, 
	TransactionInsurerCode, 
	Sun_T2_Code, 
	ActuarialLOB, 
	FinProdGroup, 
	PolicyYear, 
	AssumedDirectFlag, 
	StateCode, 
	TransactionASLOB, 
	AccidentYear, 
	TransactionICP,
	EarnPremUSD, 
	EarnCededPremUSD, 
	PaidClaim_USD, 
	PaidClaim_USD_RI, 
	ClaimReserve_USD, 
	ClaimReserve_USD_FX, 
	ClaimReserve_RI_USD, 
	ClaimReserve_RI_USD_FX, 
	Accrued_GrossIBNR,
	Accrued_CededIBNR,
	LossPickPercentage,
	LossPickPercentageCeded, 
	IBNR_LossPercentage, 
	IBNR_AlaePercentage, 
	IBNR_GrossLossChange,
	IBNR_GrossAlaeChange, 
	IBNR_CededLossChange,
	IBNR_CededAlaeChange, 
	GrossIBNRChange, 
	CededIBNRChange, 
	Sol2Key,
	AwwFlag,    
	MasterAffiliateFlag,	
	AFFILIATE_BRANCH_CD,	
	AFFILIATE_DEPT_CD,	
	AFFILIATE_GL_T1CODE ,
	MasterRegion, 
	AffiliateRegion, 
	AssuredCountry, 
	RiskLocationCountry,
	LloydsFlag,
	OnShoreFlag , 
	PropCasFlag,
	PolicyNumber,
	AllocationSource,
	OrigCurCode,
	IBNR_GrossLossChangeOrigCur,
	IBNR_GrossAlaeChangeOrigCur, 
	IBNR_CededLossChangeOrigCur,
	IBNR_CededAlaeChangeOrigCur, 
	GrossIBNRChangeOrigCur, 
	CededIBNRChangeOrigCur,
	Accrued_GrossIBNROrigCur,
	Accrued_CededIBNROrigCur,
	EarnPremOrigCur, 
	EarnCededPremOrigCur, 
	PaidClaimOrigCur, 
	CededPaidClaimOrigCur, 
	ClaimReserveOrigCur, 
	CededClaimReserveOrigCur,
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
	GD8,
	GrossIBNRChangeRpt1, 
	CededIBNRChangeRpt1,
	Accrued_GrossIBNRRpt1,
	Accrued_CededIBNRRpt1,
	EarnPremRpt1, 
	EarnCededPremRpt1, 
	PaidClaimRpt1, 
	CededPaidClaimRpt1, 
	ClaimReserveRpt1, 
	CededClaimReserveRpt1,
	Rpt1CurCode,
	CededPolicyNumberID,
	ParticipantID,
	TransactionLobID
	 )
SELECT 
	@Period, 
	PolicySource, 
	Sun_T1_Code, 
	TransactionBranchCode, 
	Main.TransactionInsurerCode, 
	Sun_T2_Code, 
	ISNULL(ActuarialLOB,'Uncoded') as ActuarialLob, 
	FinProdGroup, 
	PolicyYear, 
	AssumedDirectFlag, 
	StateCode, 
	TransactionASLOB, 
	AccidentYear, 
	TransactionICP,
	SUM(EarnPremUSD) as EarnPremUSD, 
	SUM(EarnCededPremUSD) as EarnCededPremUSD, 
	SUM(PaidClaim_USD) as PaidClaim_USD, 
	SUM(PaidClaim_USD_RI) as PaidClaim_USD_RI, 
	SUM(ClaimReserveUSD) as ClaimReserve_USD, 
	SUM(ClaimReserveUSD_FX) as ClaimReserve_USD_FX, 
	SUM(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
	SUM(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX, 
	SUM(Accrued_GrossIBNR) as Accrued_GrossIBNR,
	SUM(Accrued_CededIBNR) as Accrued_CededIBNR,
	LossPickPercentage, 
	LossPickPercentageCeded,
	IBNR_LossPercentage, 
	IBNR_AlaePercentage, 
	SUM(IBNR_GrossLossChange) as IBNR_GrossLossChange,
	SUM(IBNR_GrossAlaeChange) as IBNR_GrossAlaeChange, 
	SUM(IBNR_CededLossChange) as IBNR_CededLossChange,
	SUM(IBNR_CededAlaeChange) as IBNR_CededAlaeChange, 
	SUM(GrossIBNRChange) as GrossIBNRChange,
	SUM(CededIBNRChange) as CededIBNRChange,
	Sol2Key,
	AwwFlag,
    MasterAffiliateFlag,
	[AFFILIATE_BRANCH_CD],
	[AFFILIATE_DEPT_CD],
	[AFFILIATE_GL_T1CODE] ,
	MasterRegion, 
	AffiliateRegion,
	AssuredCountry, 
	RiskLocationCountry,
	CASE WHEN Main.TransactionInsurerCode IN ('AWAL','AWLL') THEN 1 ELSE 0 END LloydsFlag,
	OnShoreFlag,
	PropCasFlag,
	PolicyNumber,
	AllocationSource,
	OrigCurCode,
	SUM(IBNR_GrossLossChangeOrigCur) AS IBNR_GrossLossChangeOrigCur,
	SUM(IBNR_GrossAlaeChangeOrigCur) AS IBNR_GrossAlaeChangeOrigCur, 
	SUM(IBNR_CededLossChangeOrigCur) AS IBNR_CededLossChangeOrigCur,
	SUM(IBNR_CededAlaeChangeOrigCur) AS IBNR_CededAlaeChangeOrigCur, 
	SUM(GrossIBNRChangeOrigCur) AS GrossIBNRChangeOrigCur, 
	SUM(CededIBNRChangeOrigCur) AS CededIBNRChangeOrigCur,
	SUM(Accrued_GrossIBNROrigCur) AS Accrued_GrossIBNROrigCur,
	SUM(Accrued_CededIBNROrigCur) AS Accrued_CededIBNROrigCur,
	SUM(EarnPremOrigCur) AS EarnPremOrigCur, 
	SUM(EarnCededPremOrigCur) EarnCededPremOrigCur, 
	SUM(PaidClaimOrigCur) AS PaidClaimOrigCur, 
	SUM(CededPaidClaimOrigCur) CededPaidClaimOrigCur, 
	SUM(ClaimReserveOrigCur) ClaimReserveOrigCur, 
	SUM(CededClaimReserveOrigCur) AS CededClaimReserveOrigCur,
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
	GD8,
	SUM(GrossIBNRChangeRpt1 ) AS GrossIBNRChangeRpt1, 
	SUM(CededIBNRChangeRpt1) AS CededIBNRChangeRpt1,
	SUM(Accrued_GrossIBNRRpt1) AS Accrued_GrossIBNRRpt1,
	SUM(Accrued_CededIBNRRpt1) AS Accrued_CededIBNRRpt1,
	SUM(EarnPremRpt1) AS EarnPremRpt1, 
	SUM(EarnCededPremRpt1) AS EarnCededPremRpt1, 
	SUM(PaidClaimRpt1) AS PaidClaimRpt1, 
	SUM(CededPaidClaimRpt1) AS CededPaidClaimRpt1, 
	SUM(ClaimReserveRpt1) AS ClaimReserveRpt1, 
	SUM(CededClaimReserveRpt1) AS CededClaimReserveRpt1,
	Rpt1CurCode,
	CededPolicyID,
	ParticipantID,
	MapLob.TransactionLobID
FROM
	#IBNR_WorkTable_Monthly_Final_Temp Main INNER JOIN
	IBNR.map.TransactionInsurer MapInsurer ON Main.TransactionInsurerCode=MapInsurer.TransactionInsurerCode
	LEFT JOIN ibnr.map.CededPolicy CedPol ON Main.CededPolicyNumber=CedPol.CededPolicyNumber
	LEFT JOIN ibnr.map.Participant MapPart ON Main.ParticipantCode=MapPart.ParticipantCode
	LEFT JOIN ibnr.map.TransactionLob MapLob ON Main.TransactionLob=MapLob.TransactionLob
	LEFT JOIN #ibnr_columnstore_helper ON 1 = 0
GROUP BY
	PolicySource, Sun_T1_Code, TransactionBranchCode, 
	Main.TransactionInsurerCode, Sun_T2_Code, 
	ISNULL(ActuarialLOB,'Uncoded'), FinProdGroup, PolicyYear, AssumedDirectFlag, StateCode, TransactionASLOB, AccidentYear,
	TransactionICP,	LossPickPercentage, LossPickPercentageCeded,
	IBNR_LossPercentage, IBNR_AlaePercentage, Sol2Key,
	AwwFlag, MasterAffiliateFlag,[AFFILIATE_BRANCH_CD],	[AFFILIATE_DEPT_CD],[AFFILIATE_GL_T1CODE] ,MasterRegion, AffiliateRegion,
	AssuredCountry, RiskLocationCountry, OnShoreFlag, PropCasFlag,PolicyNumber,
	CASE WHEN Main.TransactionInsurerCode IN ('AWAL','AWLL') THEN 1 ELSE 0 END,
	AllocationSource,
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
	GD8,
	Rpt1CurCode,
	CededPolicyID,
	ParticipantID,
	TransactionLobID

--Populate Validation Checks table to faciliate faster validations queries
TRUNCATE TABLE IBNR.dbo.IBNR_WorkTable_Monthly_Final_ValidationChecks

INSERT INTO IBNR.dbo.IBNR_WorkTable_Monthly_Final_ValidationChecks 
SELECT DISTINCT
	SunPeriod,
	AllocationSource,
	actuariallob, 
	AccidentYear,
	L04,
	PolicySource
FROM IBNR.dbo.IBNR_WorkTable_Monthly_Final
WHERE SunPeriod=@Period 

-- END OF MONTHLY IBNR CALC
SET NOCOUNT OFF
END

