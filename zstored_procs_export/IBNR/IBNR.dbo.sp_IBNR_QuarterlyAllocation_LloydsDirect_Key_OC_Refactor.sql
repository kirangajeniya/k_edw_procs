-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_LloydsDirect_Key_OC_Refactor


-- [sp_IBNR_QuarterlyAllocation_INT_AWW_Key_OC_Refactor] '2024006',0
 CREATE   PROC [dbo].[sp_IBNR_QuarterlyAllocation_LloydsDirect_Key_OC_Refactor]
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT=0
AS 
	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_LloydsDirect_Key_OC_Refactor

	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		01/20/2014	Gray Eastaugh	Initial version
			04/08/2014	Gray Eastaugh	Update to exclude policies that cross transaction boundaries (insurer, branch, product)
			09/16/2014	Gray Eastaugh	Update for Bermuda retrocession (AWAC on ceded transaction but AWAL,AWLL on gross transaction
			12/18/2014	Gray Eastaugh	Adhoc allocation update
			01/02/2015	Gray Eastaugh	Fix adhoc allocation parameter
			04/24/2015	Gray Eastaugh	Change to use Key history table
			06/15/2015	Gray Eastaugh	Update to use partition switching
			08/27/2015	Gray Eastaugh	Update for L-Code additions
			10/22/2015	Gray Eastaugh	Update for original currency codes
			02/01/2016	Gray Eastaugh	Update to recode for policy level items to match actuarial lob
			10/11/2016	Gray Eastaugh	Update to only include PRM TransactionRevCD from earnings
			2017-09-06	Gray Eastaugh	Update to split Lloyds US and Lloyds Int
			2018-05-04	Maxwell Hill	Add allocation on incurred claims where no earnings
			2019-04-07  Gray Eastaugh	Fix for allocation on incurred claims
			2024-06-20	Gray Eastaugh	Update to use work.EarnedPremium Summary table, will allow for allocations with no earnings
	******************************************************************************/

BEGIN

DECLARE @LastDayPeriod SMALLDATETIME		-- THe last day of the YTD period
SET @LastDayPeriod=DATEADD(m,1,CAST((RIGHT(@Period,2) + '/01/' + LEFT(@Period,4)) AS DATETIME))-1
SELECT @LastDayPeriod

-- Check to see if the work.EarnedPremiumSummary needs to be rebuilt
	DECLARE @PeriodInt INT = CAST(@Period AS INT)
	EXEC IBNR.admin.spBuildEarnedSummary @PeriodINT

-- Determine the Act Lobs that are relevant for this allocation

	SELECT DISTINCT
	ActuarialLob
	INTO 
		#ActuarialIBNR
	FROM
		IBNR.dbo.Adjustments_Qtr_LloydsDirect (NOLOCK)
	WHERE
		SunPeriod=@Period AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		AND MasterRegion='INT'


	SELECT DISTINCT 
		T1.PLCY_NBR COLLATE DATABASE_DEFAULT AS PLCY_NBR, 
		T1.BRANCH_CD  COLLATE DATABASE_DEFAULT BRANCH_CD, 
		T1.INSRD_CD  COLLATE DATABASE_DEFAULT INSRD_CD,
		ISNULL(T2.SIF_OIF,'') COLLATE DATABASE_DEFAULT AS OnShoreFlag,
		D6.L6 AS L06,
		L1_Lookup.L1 AS L01,
		L1_Lookup.MBU AS MBU,
		L2_Lookup.L2 AS L02,
		L3_Lookup.L3 AS L03,
		CASE
			WHEN PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('RET') THEN 'RET'
			WHEN PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='ENER' THEN 'ENER'
			WHEN PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='TRSM' THEN 'TRSM'
			ELSE PLCY_PROD_DEPT_CD 
		END	COLLATE DATABASE_DEFAULT Sun_T2_Code,
		CAST(T1.UW__1  AS VARCHAR(4)) +
		CAST(CASE	
			WHEN INSRD_CD='AWLL' THEN CASE WHEN T2.SIF_OIF='OIF' THEN 'OFGTF' WHEN T2.SIF_OIF='SIF' THEN 'SGTF' END 
			ELSE ''
		END AS VARCHAR(5)) AS L10

	INTO 
		#tmpPolicyBranch  
	FROM 
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT T1 (NOLOCK) INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_EDW T2(NOLOCK) ON T1.PLCY_NBR=T2.PLCY_NBR INNER JOIN
		#ActuarialIBNR ActIBNR (NOLOCK)	ON T2.ACTUARIAL_LOB=ActIBNR.ActuarialLob COLLATE DATABASE_DEFAULT INNER JOIN
		DM_DataStandard.dbo.DirectL6Mapping D6(NOLOCK) ON T1.BRANCH_CD= D6.branchcode COLLATE DATABASE_DEFAULT OUTER APPLY
		(SELECT L1 COLLATE DATABASE_DEFAULT L1,MBU COLLATE DATABASE_DEFAULT MBU FROM EDW_PREPROD.dbo.GET_DirectL1Mapping (T1.INSRD_CD,T1.BRANCH_CD ,T1.RISK_LOC_CTRY_CD)) L1_Lookup  OUTER APPLY
		(SELECT L2 FROM EDW_PREPROD.dbo.GET_DirectL2Mapping (BRANCH_CD,T2.AwwFlag,ASSMD_DIRECT_CD,T1.PLCY_PROD_DEPT_CD)) L2_Lookup OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping (T1.PLCY_PROD_DEPT_CD ,T1.PLCY_LOB_CD,T1.INSRD_CD,T1.BRANCH_CD,T2.US_BUSINESS_TYPE_FLAG)) L3_Lookup

	

--determine if worktable requires reload
DECLARE @AllocationSourceID SMALLINT 
DECLARE @LastBuildIBNR SMALLDATETIME
DECLARE @LastBuildEDW SMALLDATETIME	
DECLARE @ForceRebuild SMALLINT

SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Lloyds'
SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild WHERE AllocationSourceID=@AllocationSourceID and AdhocAllocationFlag = @AdhocAllocationFlag
SELECT TOP 1 @LastBuildEDW = ISNULL(process_end_datetime,'1987-10-08') FROM ETL.dbo.etl_controller WITH (NOLOCK) WHERE group_name='earnings' AND (is_active=1 OR active='Y') ORDER BY group_sequence_number DESC,process_sequence_number desc

SET @ForceRebuild=	CASE WHEN @LastBuildEDW < @LastBuildIBNR THEN 0 
						 ELSE 1
					END

IF @ForceRebuild=1 
BEGIN


TRUNCATE TABLE work.IBNR_Current_WorkTable_LloydsDirect_Key_OC

INSERT INTO work.IBNR_Current_WorkTable_LloydsDirect_Key_OC WITH (TABLOCK)
SELECT
	@Period AS SunPeriod,
	Earn.PolicySource,
	Earn.PolicyNumber,
	Earn.CededPolicyNumber, 
	Earn.ParticipantCode,
	Earn.PolicyYear,
	Earn.ActuarialLOB,
	PolBranch.INSRD_CD AS TransactionInsurerCode,
	PolBranch.BRANCH_CD  AS TransactionBranchCode,
	Earn.Sun_T1_Code,
	PolBranch.Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	Earn.TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag,
 	SUM(Earn.EarnPremUSD) AS EarnPremUSD,
	SUM(earn.EarnCededPremUSD) AS EarnCededPremUSD,
	CAST(0 AS FLOAT) AS GroupTotal_EarnedPremUSD,
	CAST(0 AS FLOAT) AS GroupTotal_GrossIBNR,
	CAST(0 AS FLOAT) AS GrossRatio,
	CAST(0 AS FLOAT) AS GrossIBNR ,
	CAST(0 AS FLOAT) AS GroupTotal_EarnedCededPremUSD,
	CAST(0 AS FLOAT) AS GroupTotal_CededIBNR,
	CAST(0 AS FLOAT) AS CededRatio,
	CAST(0 AS FLOAT) AS CededIBNR ,
	Earn.TransactionLOB,
	Earn.Sol2Key,
	Earn.AssuredCountry,
	Earn.RiskLocationCountry,
	PolBranch.OnShoreFlag,
	LEFT(PolBranch.Sun_T2_Code,1) AS PropCasFlag,
	Earn.OrigCurCode,
	SUM(Earn.EarnPremOrigCur) AS EarnPremOrigCur,
	SUM(earn.EarnCededPremOrigCur) AS EarnCededPremOrigCur,
	PolBranch.MBU, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	PolBranch.L01, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	PolBranch.L02, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	PolBranch.L03, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	Earn.AccidentYear AS L04,
	earn.L05,
	PolBranch.L06,  -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	earn.L07,
	earn.L08,
	earn.L09,
	PolBranch.L10,
	earn.GD1,
	CAST(0 AS FLOAT) AS GrossLossRatio,
	CAST(0 AS FLOAT) AS GrossIbnrOrigCur ,
	CAST(0 AS FLOAT) AS CededLossRatio,
	CAST(0 AS FLOAT) AS CededIbnrOrigCur
--INTO
	--#IBNR_Current_WorkTable_LloydsDirect
--Replaced temp table with permanent table(work.IBNR_Current_WorkTable_LloydsDirect_Key_OC)--(IBNR Refactor)
FROM  
	/*AW_EDW.legacy.genius_earnings Earn INNER JOIN*/
	ibnr.work.EarnedPremiumSummary Earn (NOLOCK) INNER JOIN
	#tmpPolicyBranch PolBranch (NOLOCK) ON Earn.PolicyNumber=PolBranch.PLCY_NBR 
GROUP BY
	Earn.PolicySource,
	Earn.PolicyNumber,
	Earn.CededPolicyNumber, 
	Earn.ParticipantCode,
	Earn.PolicyYear,
	Earn.ActuarialLOB,
	PolBranch.INSRD_CD,
	PolBranch.BRANCH_CD,
	Earn.Sun_T1_Code,
	PolBranch.Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	Earn.TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag,
	Earn.TransactionLOB,
	Earn.Sol2Key,
	Earn.AssuredCountry,
	Earn.RiskLocationCountry,
	PolBranch.OnShoreFlag,
	LEFT(PolBranch.Sun_T2_Code,1) ,
	Earn.OrigCurCode,
	PolBranch.MBU, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	PolBranch.L01, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	PolBranch.L02, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	PolBranch.L03, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	Earn.AccidentYear ,
	earn.L05,
	PolBranch.L06,  -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	earn.L07,
	earn.L08,
	earn.L09,
	PolBranch.L10,
	earn.GD1

-- Aviation fix for ceded earnings that were topsided in the GL for 2013 accident year

INSERT INTO 
	Work.IBNR_Current_WorkTable_LloydsDirect_Key_OC WITH (TABLOCK)
SELECT
	@Period AS SunPeriod,
	PolicySource COLLATE DATABASE_DEFAULT AS PolicySource,
	[Policy Number] COLLATE DATABASE_DEFAULT AS PolicyNumber,
	CededPolicyNumber COLLATE DATABASE_DEFAULT AS CededPolicyNumber, 
	[Participant Code] COLLATE DATABASE_DEFAULT AS ParticipantCode,
	YEAR(EARN.[Inception Date]) AS YearOfAccount,
	Earn.ActuarialLOB COLLATE DATABASE_DEFAULT   AS ActuarialLOB,
	TransactionInsurerCode COLLATE DATABASE_DEFAULT AS TransactionInsurerCode,
	TransactionBranchCode COLLATE DATABASE_DEFAULT AS TransactionBranchCode,
	CASE 
		WHEN Earn.BranchGroup<>'USA' THEN 'I'
		WHEN Earn.USBusinessType='Brokerage' THEN 'B'
		WHEN Earn.USBusinessType='Specialty' THEN 'S'
		WHEN Earn.USBusinessType='Runoff' THEN 'X'
		WHEN Earn.USBusinessType='Reinsurance' THEN 'R'
		ELSE 'I' END
	 AS Sun_T1_Code,
	CASE
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	COLLATE DATABASE_DEFAULT Sun_T2_Code,
	YEAR(Earn.[Accounting Period Date]) AS AccidentYear,
	Earn.TransactionASLOB,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END AS StateCode,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP AS MONEY) ELSE CAST(0 AS MONEY) END AS TransactionICP,
	LEFT(EARN.transactionICPFlag,1),
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
	WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
	WHEN Earn.AssumedDirectFlag IS NULL THEN '-9999' 
	ELSE Earn.AssumedDirectFlag END AS AssumedDirectFlag,
 	SUM([Earned Premium (USD)]) AS EarnPremUSD,
	SUM([Earned Ceded Premium (USD)]) AS EarnCededPremUSD,
	CAST(0 AS FLOAT) AS GroupTotal_EarnedPremUSD,
	CAST(0 AS FLOAT) AS GroupTotal_GrossIBNR,
	CAST(0 AS FLOAT) AS GrossRatio,
	CAST(0 AS FLOAT) AS GrossIBNR ,
	CAST(0 AS FLOAT) AS GroupTotal_EarnedCededPremUSD,
	CAST(0 AS FLOAT) AS GroupTotal_CededIBNR,
	CAST(0 AS FLOAT) AS CededRatio,
	CAST(0 AS FLOAT) AS CededIBNR ,
	LOB_CD AS TransactionLOBCode,
	EARN.solvency_II_regulatory_key AS Sol2Key,
	ISNULL([Assured Country], 'Uncoded') AS AssuredCountry,
	ISNULL(RiskLocationCountry,'Uncoded') AS RiskLocationCountry,
	ISNULL(SIF_OIF,'Uncoded')  COLLATE DATABASE_DEFAULT AS OnShoreFlag,
	CASE WHEN [Product Group Name]='Property' THEN 'P' ELSE 'C' END  COLLATE DATABASE_DEFAULT AS PropCasFlag,
	OriginalCurrencyCode AS OrigCurCode,
	SUM([Earned Premium (Original)]) AS EarnPremOrigCur,
	SUM([Earned Ceded Premium (Original)]) AS EarnCededPremOrigCur,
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
	CAST(0 AS FLOAT) AS GrossLossRatio,
	CAST(0 AS FLOAT) AS GrossIbnrOrigCur ,
	CAST(0 AS FLOAT) AS CededLossRatio,
	CAST(0 AS FLOAT) AS CededIbnrOrigCur
FROM  
	IBNR.dbo.AviationFix2013 Earn (NOLOCK) INNER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL (NOLOCK) ON Earn.[Policy Number]=ATT_POL.PLCY_NBR COLLATE DATABASE_DEFAULT INNER JOIN
	#ActuarialIBNR ActLob (NOLOCK) ON Earn.ActuarialLOB=ActLob.ActuarialLob
	WHERE [Accounting Period Date] <= @LastDayPeriod
GROUP BY
	PolicySource COLLATE DATABASE_DEFAULT,
	[Policy Number] COLLATE DATABASE_DEFAULT,
	YEAR(EARN.[Inception Date]),
	Earn.ActuarialLOB COLLATE DATABASE_DEFAULT,
	TransactionInsurerCode COLLATE DATABASE_DEFAULT,
	TransactionBranchCode COLLATE DATABASE_DEFAULT,
	CASE 
		WHEN Earn.BranchGroup<>'USA' THEN 'I'
		WHEN Earn.USBusinessType='Brokerage' THEN 'B'
		WHEN Earn.USBusinessType='Specialty' THEN 'S'
		WHEN Earn.USBusinessType='Runoff' THEN 'X'
		WHEN Earn.USBusinessType='Reinsurance' THEN 'R'
		ELSE 'I' END,
	CASE
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	COLLATE DATABASE_DEFAULT ,
	YEAR(Earn.[Accounting Period Date]),
	Earn.TransactionASLOB,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP AS MONEY) ELSE CAST(0 AS MONEY) END ,
	LEFT(EARN.transactionICPFlag,1),
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
		WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
		WHEN Earn.AssumedDirectFlag IS NULL THEN '-9999' 
		ELSE Earn.AssumedDirectFlag END,
	LOB_CD,
	EARN.solvency_II_regulatory_key,
	CededPolicyNumber COLLATE DATABASE_DEFAULT, 
	[Participant Code] COLLATE DATABASE_DEFAULT,
	ISNULL([Assured Country], 'Uncoded') ,
	ISNULL(RiskLocationCountry,'Uncoded'),
	ISNULL(ATT_POL.SIF_OIF,'Uncoded') COLLATE DATABASE_DEFAULT,
	CASE WHEN [Product Group Name]='Property' THEN 'P' ELSE 'C' END  COLLATE DATABASE_DEFAULT,
	OriginalCurrencyCode,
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
	GD1

SELECT 
		PolicyNumber,
		TransactionInsurerCode, 
		TransactionBranchCode,
		Sun_T2_Code,
		AccidentYear,
		SUM(EP) AS EP,
		SUM(CEP) AS CEP
	INTO 
		#tmpPOL
	FROM 
	(
	SELECT 
		[Policy Number] COLLATE DATABASE_DEFAULT AS PolicyNumber,
		TransactionInsurerCode COLLATE DATABASE_DEFAULT AS TransactionInsurerCode, 
		TransactionBranchCode COLLATE DATABASE_DEFAULT AS TransactionBranchCode,
		CASE
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			ELSE [Product Department Code] 
		END	COLLATE DATABASE_DEFAULT Sun_T2_Code,
		YEAR([Accounting Period Date]) AS AccidentYear,
		SUM([Earned Premium (USD)]) AS EP,
		SUM([Earned Ceded Premium (USD)]) AS CEP
	FROM 
		EARNINGS.dbo.tbl_ep_gp EP_GP (NOLOCK) INNER JOIN
		#ActuarialIBNR ActLobList (NOLOCK) ON EP_GP.ActuarialLOB=ActLobList.ActuarialLob COLLATE DATABASE_DEFAULT
	GROUP BY 
		[Policy Number] COLLATE DATABASE_DEFAULT,
		TransactionInsurerCode COLLATE DATABASE_DEFAULT, 
		TransactionBranchCode COLLATE DATABASE_DEFAULT,
		CASE
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			ELSE [Product Department Code] 
		END	COLLATE DATABASE_DEFAULT,
		YEAR([Accounting Period Date]) 
	UNION
	SELECT 
		[Policy Number] COLLATE DATABASE_DEFAULT AS PolicyNumber,
		TransactionInsurerCode COLLATE DATABASE_DEFAULT AS TransactionInsurerCode, 
		TransactionBranchCode COLLATE DATABASE_DEFAULT AS TransactionBranchCode,
		CASE
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			ELSE [Product Department Code] 
		END	COLLATE DATABASE_DEFAULT Sun_T2_Code,
		YEAR([Accounting Period Date]) AS AccidentYear,
		SUM([Earned Premium (USD)]) AS EP,
		SUM([Earned Ceded Premium (USD)]) AS CEP
	FROM  
		IBNR.dbo.AviationFix2013 Earn (NOLOCK) INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL (NOLOCK)
			ON Earn.[Policy Number]=ATT_POL.PLCY_NBR COLLATE DATABASE_DEFAULT INNER JOIN
		#ActuarialIBNR ActLob (NOLOCK)ON Earn.ActuarialLOB=ActLob.ActuarialLob
	GROUP BY 
		[Policy Number] COLLATE DATABASE_DEFAULT,
		TransactionInsurerCode COLLATE DATABASE_DEFAULT, 
		TransactionBranchCode COLLATE DATABASE_DEFAULT,
		CASE
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			ELSE [Product Department Code] 
		END	COLLATE DATABASE_DEFAULT,
		YEAR([Accounting Period Date]) 
	) ALL_EP
	GROUP BY 
		PolicyNumber,
		TransactionInsurerCode, 
		TransactionBranchCode,
		Sun_T2_Code,
		AccidentYear
	HAVING 
		(SUM(EP) <>0 OR	SUM(CEP)<>0) 


	
SELECT
	PolicyNumber,AccidentYear
INTO
	#tmpPolicyExclusions
FROM	
	#tmpPOL (NOLOCK)
GROUP BY
	PolicyNumber,AccidentYear
HAVING
	COUNT(0)>1
-- END OF Policy Exclusions

	DELETE #tmpPolicyExclusions WHERE PolicyNumber IN ('P041845/001','P29876K24A','P26422A20A','P24807D19A')


	DELETE 	work.IBNR_Current_WorkTable_LloydsDirect_Key_OC WHERE PolicyNumber IN (SELECT PolicyNumber FROM #tmpPolicyExclusions)


	UPDATE 
		work.IBNR_Current_WorkTable_LloydsDirect_Key_OC
	SET
		ActuarialLOB=COALESCE(T2.ActuarialLob,T1.ActuarialLob)
	FROM	
		work.IBNR_Current_WorkTable_LloydsDirect_Key_OC T1 LEFT OUTER JOIN
		IBNR.dbo.MAP_ActuarialLob T2 ON T1.TransactionBranchCode=T2.BranchCode AND T1.Sun_T2_Code=T2.Sun_T2_Code


END


	



SELECT 
--	Earn.PolicySource,
	ActuarialLob,
	AccidentYear,
	PolicyYear,
	CAST(0 AS FLOAT) AS ADJGrossIBNR,
	CAST(0 AS FLOAT) AS ADJCededIBNR,
--Changing to decimal 16,2 to eliminate tiny decimals from group total, these will now just be 0
	--SUM(EarnPremUSD) AS GroupEarnedPremUSD,
	--SUM(EarnCededPremUSD) AS GroupEarnedCededPremUSD 
	CAST(SUM(EarnPremUSD) AS DECIMAL(16,2)) AS GroupEarnedPremUSD,
	CAST(SUM(EarnCededPremUSD) AS DECIMAL(16,2)) AS GroupEarnedCededPremUSD 
INTO
	#IBNR_Current_WorkTable_GroupEarnings_LloydsDirect
FROM
	work.IBNR_Current_WorkTable_LloydsDirect_Key_OC Earn (NOLOCK)
GROUP BY
--	Earn.PolicySource,
	ActuarialLob,
	AccidentYear,
	PolicyYear 

UPDATE
	#IBNR_Current_WorkTable_GroupEarnings_LloydsDirect
SET
	ADJGrossIBNR=ADJ.ADJGrossIBNR,
	ADJCededIBNR=ADJ.ADJCededIBNR
FROM
	#IBNR_Current_WorkTable_GroupEarnings_LloydsDirect T1 INNER JOIN
	IBNR.dbo.Adjustments_Qtr_LloydsDirect ADJ 
		ON 
			T1.AccidentYear=ADJ.AccidentYear AND
			T1.PolicyYear=ADJ.YearOfAccount AND
			T1.ActuarialLOB=ADJ.ActuarialLob  COLLATE DATABASE_DEFAULT 
WHERE
	ADJ.SunPeriod=@Period
	AND ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag
	AND ISNULL(ADJ.MasterRegion,'')='INT'
	
UPDATE 
	WORK.IBNR_Current_WorkTable_LloydsDirect_Key_OC
SET
	GroupTotal_EarnedPremUSD = GroupEarnedPremUSD,
	GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD,
	GroupTotal_GrossIBNR=ADJGrossIBNR,
	GroupTotal_CededIBNR=ADJCededIBNR
FROM
	WORK.IBNR_Current_WorkTable_LloydsDirect_Key_OC T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_LloydsDirect  T2 
		ON 
		T1.ActuarialLOB=t2.ActuarialLOB 
		AND t1.AccidentYear=t2.AccidentYear
		AND T1.PolicyYear=T2.PolicyYear


UPDATE 
	WORK.IBNR_Current_WorkTable_LloydsDirect_Key_OC
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <> 0 THEN CAST(EarnPremUSD AS FLOAT)/CAST(GroupTotal_EarnedPremUSD AS FLOAT) ELSE 0 END,
	GrossIBNR= (CASE WHEN GroupTotal_EarnedPremUSD <> 0 THEN CAST(EarnPremUSD AS FLOAT)/CAST(GroupTotal_EarnedPremUSD AS FLOAT) ELSE 0 END) * CAST(GroupTotal_GrossIBNR AS FLOAT),
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD AS FLOAT)/CAST(GroupTotal_EarnedCededPremUSD AS FLOAT) ELSE 0 END,
	CededIBNR= (CASE WHEN GroupTotal_EarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD AS FLOAT)/CAST(GroupTotal_EarnedCededPremUSD AS FLOAT) ELSE 0 END) * CAST(GroupTotal_CededIBNR AS FLOAT)
FROM 
	WORK.IBNR_Current_WorkTable_LloydsDirect_Key_OC

-- OC Calculation

UPDATE 
	WORK.IBNR_Current_WorkTable_LloydsDirect_Key_OC
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END


-------------------------No Earnings-Start----------------------------

SELECT	ADJ.ActuarialLob,
		ADJ.AccidentYear,
		ADJ.YearOfAccount,
		ADJGrossIBNR = CASE WHEN SUM(ISNULL(GroupEarnedPremUSD,0)) = 0 THEN ADJ.ADJGrossIBNR ELSE 0 END,
		ADJCededIBNR = CASE WHEN SUM(ISNULL(GroupEarnedCededPremUSD,0)) = 0 THEN ADJ.ADJCededIBNR ELSE 0 END
INTO	#UseClaims
FROM	IBNR.dbo.Adjustments_Qtr_LloydsDirect ADJ (NOLOCK)
LEFT JOIN #IBNR_Current_WorkTable_GroupEarnings_LloydsDirect  T1 (NOLOCK) ON T1.AccidentYear = ADJ.AccidentYear 
																AND	T1.PolicyYear = ADJ.YearOfAccount 
																AND	T1.ActuarialLOB = ADJ.ActuarialLob COLLATE DATABASE_DEFAULT

WHERE	ADJ.SunPeriod=@Period AND ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag
AND		ADJ.MasterRegion='INT'
GROUP BY ADJ.ActuarialLob,
		ADJ.AccidentYear,
		ADJ.YearOfAccount,
		ADJ.ADJGrossIBNR,
		ADJ.ADJCededIBNR
HAVING  (SUM(ISNULL(GroupEarnedPremUSD,0)) = 0 AND NOT ABS(SUM(ISNULL(ADJ.ADJGrossIBNR,0))) < 1)
OR		(SUM(ISNULL(GroupEarnedCededPremUSD,0)) = 0 AND NOT ABS(SUM(ISNULL(ADJ.ADJCededIBNR,0))) < 1)

SELECT
	@Period AS SunPeriod,
	ap.POLICY_SOURCE COLLATE DATABASE_DEFAULT AS PolicySource,
	mpd.[PLCY_NBR] COLLATE DATABASE_DEFAULT AS PolicyNumber,
	mpr.[PLCY_NBR]  COLLATE DATABASE_DEFAULT AS CededPolicyNumber, 
	part.[PART_CD] COLLATE DATABASE_DEFAULT AS ParticipantCode,
	mpd.UW__1 AS PolicyYear,
	ap.ACTUARIAL_LOB COLLATE DATABASE_DEFAULT   AS ActuarialLOB,
	PolBranch.INSRD_CD COLLATE DATABASE_DEFAULT AS TransactionInsurerCode,
	PolBranch.BRANCH_CD COLLATE DATABASE_DEFAULT AS TransactionBranchCode,
	CASE 
		WHEN ap.US_BUSINESS_TYPE='Brokerage' THEN 'B'
		WHEN ap.US_BUSINESS_TYPE='Specialty' THEN 'S'
		WHEN ap.US_BUSINESS_TYPE='Runoff' THEN 'X'
		WHEN ap.US_BUSINESS_TYPE='Reinsurance' THEN 'R'
		ELSE 'I' END
	 AS Sun_T1_Code,
	PolBranch.Sun_T2_Code,
	YEAR(clm.DT_LOSS_FROM) AS AccidentYear,
	[CLM_TXN_ASLOB] TransactionASLOB,
	NULLIF(mpd.[RISK_LOC_ST_CD], 'Not classified at this level') AS StateCode,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP AS MONEY) ELSE CAST(0 AS MONEY) END  AS TransactionICP,
	LEFT(dc.transactionICPFlag,1) AS TransactionICPFlag,
	CASE WHEN mpd.[ASSMD_DIRECT_NAME]='Assumed' THEN 'A' 
	WHEN mpd.[ASSMD_DIRECT_NAME]='Direct' THEN 'D' 
	WHEN mpd.[ASSMD_DIRECT_NAME] IS NULL THEN '-9999' 
	ELSE mpd.[ASSMD_DIRECT_NAME] END as AssumedDirectFlag,
 	SUM(ISNULL([CLM_RES_USD],0)+ISNULL([CLM_PD_USD],0)) as IncurredUSD,
	SUM(ISNULL([CLM_RES_RI_USD],0) + ISNULL([CLM_PD_RI_USD],0)) as IncurredCededUSD,
	CAST(0 as FLOAT)  as GroupTotal_IncurredUSD,
	ADJGrossIBNR as GroupTotal_GrossIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as GrossIBNR ,
	CAST(0 as FLOAT) as GroupTotal_IncurredCededUSD,
	ADJCededIBNR as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as CededIBNR ,
	mpd.PLCY_LOB_CD as TransactionLOB,
	dc.solvency_II_regulatory_key as Sol2Key,
	ISNULL(mpd.ASSRD_CTRY, 'Uncoded') as AssuredCountry,
	ISNULL(mpd.RISK_LOC_CTRY_NAME,'Uncoded') as RiskLocationCountry,
	ISNULL(SIF_OIF,'Uncoded')  collate database_default as OnShoreFlag,
	CASE WHEN mpd.PLCY_PROD_GRP_NAME='Property' THEN 'P' ELSE 'C' END  collate database_default as PropCasFlag,
	cur.ORIG_CURR_CD AS OrigCurCode,
 	SUM(ISNULL([CLM_RES_ORIG],0)+ISNULL([CLM_PD_ORIG],0)) as IncurredOrigCur,
	SUM(ISNULL([CLM_RES_RI_ORIG],0) + ISNULL([CLM_PD_RI_ORIG],0)) as CededIncurredOrigCur,
	PolBranch.MBU, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	PolBranch.L01, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	PolBranch.L02, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	PolBranch.L03, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	YEAR(clm.DT_LOSS_FROM) AS L04,
	L05,
	PolBranch.L06,  -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L07,
	L08,
	L09,
	PolBranch.L10,
	GD1,
	CAST(0 as FLOAT) as GrossLossRatio,
	CAST(0 as FLOAT) as GrossIbnrOrigCur ,
	CAST(0 as FLOAT) as CededLossRatio,
	CAST(0 as FLOAT) as CededIbnrOrigCur
INTO	#IncurredClaims_Current_WorkTable_LloydsDirect 
FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM dc
JOIN	EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = dc.DIRECT_MSTR_PLCY_OID AND mpd.END_DATE = '9999-12-31'  --filter facts without dimension records
JOIN	EDW_PREPROD.dbo.ATT_PLCY_EDW ap ON ap.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD 
JOIN	EDW_PREPROD.dbo.MAP_CLM_EDW clm ON dc.CLM_SECT_OID = clm.BE_ID
JOIN	#tmpPolicyBranch PolBranch ON mpd.PLCY_NBR = PolBranch.PLCY_NBR COLLATE DATABASE_DEFAULT 
JOIN	#UseClaims UseClaims ON ap.ACTUARIAL_LOB collate database_default = UseClaims.ActuarialLOB COLLATE DATABASE_DEFAULT
							AND	YEAR(clm.DT_LOSS_FROM) = UseClaims.AccidentYear
							AND mpd.UW__1 = UseClaims.YearOfAccount
JOIN	EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW part on part.BE_ID = dc.PART_OID AND part.END_DATE = '9999-12-31'
JOIN	EDW_PREPROD.dbo.MAP_POLICY_RI mpr ON dc.CEDED_MSTR_PLCY_OID = mpr.BE_ID
JOIN	EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY cur ON cur.BE_ID = dc.ORIG_ORIG_CURR_OID
WHERE 	dc.accounting_period_date <= @LastDayPeriod
AND 	isnull(ap.AwwFlag, 'N') = 'N'
GROUP BY
	ap.POLICY_SOURCE collate database_default,
	mpd.[PLCY_NBR] collate database_default,
	YEAR(clm.DT_LOSS_FROM),
	ap.ACTUARIAL_LOB collate database_default,
	PolBranch.INSRD_CD collate database_default,
	PolBranch.BRANCH_CD collate database_default,
	CASE 
		WHEN ap.US_BUSINESS_TYPE='Brokerage' THEN 'B'
		WHEN ap.US_BUSINESS_TYPE='Specialty' THEN 'S'
		WHEN ap.US_BUSINESS_TYPE='Runoff' THEN 'X'
		WHEN ap.US_BUSINESS_TYPE='Reinsurance' THEN 'R'
		ELSE 'I' END,
	PolBranch.Sun_T2_Code ,
	[CLM_TXN_ASLOB],
	NULLIF(mpd.[RISK_LOC_ST_CD], 'Not classified at this level'),
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END ,
	LEFT(dc.transactionICPFlag,1),
	CASE WHEN mpd.[ASSMD_DIRECT_NAME] = 'Assumed' THEN 'A' 
	WHEN mpd.[ASSMD_DIRECT_NAME]='Direct' THEN 'D' 
	WHEN mpd.[ASSMD_DIRECT_NAME] IS NULL THEN '-9999' 
	ELSE mpd.[ASSMD_DIRECT_NAME] END,
	mpd.PLCY_LOB_CD,
	dc.solvency_II_regulatory_key,
	mpr.[PLCY_NBR] collate database_default, 
	part.[PART_CD] collate database_default,
	mpd.UW__1,
	ISNULL(mpd.ASSRD_CTRY, 'Uncoded') ,
	ISNULL(mpd.RISK_LOC_CTRY_NAME,'Uncoded'),
	ISNULL(ap.SIF_OIF,'Uncoded') collate database_default,
	CASE WHEN mpd.PLCY_PROD_GRP_NAME ='Property' THEN 'P' ELSE 'C' END  collate database_default,
	cur.ORIG_CURR_CD,
	PolBranch.MBU,
	PolBranch.L01, 
	PolBranch.L02,
	PolBranch.L03,
	L05,
	PolBranch.L06, 
	L07,
	L08,
	L09,
	PolBranch.L10,
	GD1
	,ADJGrossIBNR,ADJCededIBNR
HAVING	SUM(ISNULL([CLM_RES_USD],0)+ISNULL([CLM_PD_USD],0)) <> 0
OR		SUM(ISNULL([CLM_RES_RI_USD],0) + ISNULL([CLM_PD_RI_USD],0)) <> 0

	
SELECT 
	ActuarialLob,
	AccidentYear,
	PolicyYear,
	SUM(IncurredUSD) as GroupIncurredUSD,
	SUM(IncurredCededUSD) as GroupIncurredCededUSD 
INTO
	#IBNR_Current_WorkTable_GroupClaims_LloydsDirect
FROM
	#IncurredClaims_Current_WorkTable_LloydsDirect (NOLOCK) 
GROUP BY
	ActuarialLob,
	AccidentYear,
	PolicyYear

UPDATE 
	#IncurredClaims_Current_WorkTable_LloydsDirect
SET
	GroupTotal_IncurredUSD = GroupIncurredUSD,
	GroupTotal_IncurredCededUSD=GroupIncurredCededUSD
FROM
	#IncurredClaims_Current_WorkTable_LloydsDirect T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupClaims_LloydsDirect  T2 
		ON 
		T1.ActuarialLOB=t2.ActuarialLOB 
		AND t1.AccidentYear=t2.AccidentYear
		AND T1.PolicyYear=T2.PolicyYear

UPDATE 
	#IncurredClaims_Current_WorkTable_LloydsDirect
SET

	GrossRatio	= (CASE WHEN GroupTotal_IncurredUSD <> 0 THEN CAST(IncurredUSD as FLOAT)/CAST(GroupTotal_IncurredUSD as FLOAT) ELSE 0 END),
	GrossIBNR	= (CASE WHEN GroupTotal_IncurredUSD <> 0 THEN CAST(IncurredUSD as FLOAT)/CAST(GroupTotal_IncurredUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_GrossIBNR as FLOAT),
	CededRatio	= (CASE WHEN GroupTotal_IncurredCededUSD <> 0 THEN CAST(IncurredCededUSD as FLOAT)/CAST(GroupTotal_IncurredCededUSD as FLOAT) ELSE 0 END),
	CededIBNR	= (CASE WHEN GroupTotal_IncurredCededUSD <> 0 THEN CAST(IncurredCededUSD as FLOAT)/CAST(GroupTotal_IncurredCededUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_CededIBNR as FLOAT)
FROM 
	#IncurredClaims_Current_WorkTable_LloydsDirect

-- OC Calculation

UPDATE 
	#IncurredClaims_Current_WorkTable_LloydsDirect 
SET 
	GrossLossRatio=CASE WHEN IncurredUSD <>0 THEN grossIBNR/IncurredUSD ELSE 0 END,
	CededLossRatio=CASE WHEN IncurredCededUSD<>0 THEN  CededIBNR/IncurredCededUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN IncurredUSD <>0 THEN (GrossIBNR/IncurredUSD) * IncurredOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN IncurredCededUSD<>0 THEN (CededIBNR/IncurredCededUSD) * CededIncurredOrigCur ELSE 0 END


INSERT INTO	WORK.IBNR_Current_WorkTable_LloydsDirect_Key_OC
(
	SunPeriod,
	PolicySource,
	PolicyNumber,
	CededPolicyNumber, 
	ParticipantCode,
	PolicyYear,
	ActuarialLOB,
	TransactionInsurerCode,
	TransactionBranchCode,
	Sun_T1_Code,
	Sun_T2_Code,
	AccidentYear,
	TransactionASLOB,
	StateCode,
	TransactionICP,
	TransactionICPFlag,
	AssumedDirectFlag,
 	EarnPremUSD,
	EarnCededPremUSD,
	GroupTotal_EarnedPremUSD,
	GroupTotal_GrossIBNR,
	GrossRatio,
	GrossIBNR ,
	GroupTotal_EarnedCededPremUSD,
	GroupTotal_CededIBNR,
	CededRatio,
	CededIBNR ,
	TransactionLOB,
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	OnShoreFlag,
	PropCasFlag,
	OrigCurCode,
	EarnPremOrigCur,
	EarnCededPremOrigCur,
	MBU, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L01, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L02, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L03, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L04,
	L05,
	L06,  -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L07,
	L08,
	L09,
	L10,
	GD1,
	GrossLossRatio,
	GrossIbnrOrigCur,
	CededLossRatio,
	CededIbnrOrigCur
	)
SELECT SunPeriod,
	PolicySource,
	PolicyNumber,
	CededPolicyNumber, 
	ParticipantCode,
	PolicyYear,
	ActuarialLOB,
	TransactionInsurerCode,
	TransactionBranchCode,
	Sun_T1_Code,
	Sun_T2_Code,
	AccidentYear,
	TransactionASLOB,
	StateCode,
	TransactionICP,
	TransactionICPFlag,
	AssumedDirectFlag,
 	0 EarnPremUSD,
	0 EarnCededPremUSD,
	0 GroupTotal_EarnedPremUSD,
	GroupTotal_GrossIBNR,
	GrossRatio,
	GrossIBNR ,
	0 GroupTotal_EarnedCededPremUSD,
	GroupTotal_CededIBNR,
	CededRatio,
	CededIBNR ,
	TransactionLOB,
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	OnShoreFlag,
	PropCasFlag,
	OrigCurCode,
	0 EarnPremOrigCur,
	0 EarnCededPremOrigCur,
	MBU, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L01, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L02, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L03, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L04,
	L05,
	L06,  -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L07,
	L08,
	L09,
	L10,
	GD1,
	GrossLossRatio,
	GrossIbnrOrigCur,
	CededLossRatio,
	CededIbnrOrigCur
FROM #IncurredClaims_Current_WorkTable_LloydsDirect (NOLOCK)

-------------------------No Earnings-End----------------------------


	--DECLARE @AllocationSourceID TINYINT
	DECLARE @AllocationSourceChar VARCHAR(3)
	--SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Lloyds'
	SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))

	-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
	EXEC admin.spCreatPartitionWorkTables 'Lloyds' -- No spaces allowed, the proc will remove them

	-- Swap any existing data from this partition out
	DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
	DECLARE @create_constraint_sql NVARCHAR(2000) 
	DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
	-- Determine the Partition Key
	SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  

	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_Lloyds_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_Lloyds_IN
		DROP CONSTRAINT IBNR_History_Swap_Lloyds_PartitionKey
	END	

	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_Lloyds_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_Lloyds_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_Lloyds_OUT

	PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

	INSERT INTO
		IBNR.work.IBNR_History_Swap_Lloyds_IN
		(
			PartitionKey,
			SunPeriod, 
			AllocationSourceID, 
			PolicySourceID, 
			PolicyNumber, 
			CededPolicyNumberID, 
			ActuarialLOBID, 
			TransactionInsurerID, 
			TransactionBranchID, 
			SunT1CodeID, 
			SunT2CodeID, 
			AssumedDirectFlag, 
			PolicyYear, 
			TransactionASLOBID, 
			StateCodeID, 
			TransactionICP, 
			TransactionICPFlag, 
			AccidentYear, 
			Sol2Key, 
			AwwFlag, 
			AssuredCountryID, 
			RiskLocationCountryID, 
			TransactionLobID, 
			ParticipantID, 
			OnShoreFlagID, 
			CatAllocation, 
			CatCode,
			EarnPremUSD, 
			EarnCededPremUSD, 
			GrossIBNR, 
			CededIBNR, 
			AdhocAllocationFlag,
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
			GrossIbnrOrigCur,
			CededIbnrOrigCur
		)
		SELECT
			@PartitionKey,
			@Period AS SunPeriod, 
			@AllocationSourceID, 
			PolicySourceID, 
			PolicyNumber, 
			MapCedPol.CededPolicyID, 
			ActLob.ActuarialLOBID, 
			Insurer.TransactionInsurerID, 
			Branch.TransactionBranchID, 
			SunT1.SunT1CodeID, 
			SunT2.SunT2CodeID, 
			AssumedDirectFlag, 
			PolicyYear, 
			ASLOB.TransactionASLOBID, 
			MapState.StateCodeID, 
			TransactionICP, 
			TransactionICPFlag, 
			AccidentYear, 
			Sol2Key, 
			'N' AS AwwFlag, 
			AsrdCountry.CountryID AS AssuredCountryID, 
			RiskCountry.CountryID AS RiskLocationCountryID, 
			LOB.TransactionLobID, 
			MapPart.ParticipantID, 
			MapOnShore.OnShoreFlagID, 
			0 AS CatAllocation, 
			'' AS CatCode,
			EarnPremUSD, 
			EarnCededPremUSD, 
			GrossIBNR, 
			CededIBNR, 
			@AdhocAllocationFlag,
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
			GrossIbnrOrigCur,
			CededIbnrOrigCur
		FROM
			WORK.IBNR_Current_WorkTable_LloydsDirect_Key_OC (NOLOCK) Main INNER JOIN
			IBNR.map.TransactionInsurer Insurer (NOLOCK)ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  INNER JOIN
			IBNR.map.TransactionBranch Branch (NOLOCK)ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  INNER JOIN
			IBNR.map.PolicySource PS (NOLOCK)ON Main.PolicySource=PS.PolicySource  COLLATE database_default  INNER JOIN
			IBNR.map.SunT1Code SunT1 (NOLOCK)ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default INNER JOIN
			IBNR.map.SunT2Code SunT2 (NOLOCK)ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default INNER JOIN
			IBNR.map.ActuarialLob ActLob (NOLOCK)ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default LEFT OUTER JOIN
			IBNR.map.CededPolicy MapCedPol (NOLOCK)ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT OUTER JOIN
			IBNR.map.Participant MapPart (NOLOCK)ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
			IBNR.map.Country AsrdCountry (NOLOCK)ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
			IBNR.map.Country RiskCountry (NOLOCK)ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT OUTER JOIN
			IBNR.map.TransactionASLOB ASLOB (NOLOCK)ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
			IBNR.map.TransactionLOB LOB (NOLOCK)ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
			IBNR.map.StateCode MapState (NOLOCK)ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
			IBNR.map.OnShoreFlag MapOnShore (NOLOCK)ON Main.StateCode=MapOnShore.OnShoreFlag  COLLATE database_default
		WHERE
			GrossIBNR<>0 or CededIBNR<>0


-- Since the entire partition was switched out it may also include adhoc/non-adhoc.  We need to include any adhoc/non-adhoc allocation
-- data in the flip back in.  ie.  if the current allocation proc run is for Adhoc only if we don't include the existing non-adhoc that was in 
-- the history partition table it won't be included in the switch back in of the current IN partition (unless the insert below is processes as well).
 	DECLARE @AdhocAllocationFlag_Inclusion BIT 
	SET @AdhocAllocationFlag_Inclusion=CASE WHEN @AdhocAllocationFlag=1 THEN 0 ELSE 1 END 


	INSERT INTO
		IBNR.work.IBNR_History_Swap_Lloyds_IN
		(
			PartitionKey,
			SunPeriod, 
			AllocationSourceID, 
			PolicySourceID, 
			PolicyNumber, 
			CededPolicyNumberID, 
			ActuarialLOBID, 
			TransactionInsurerID, 
			TransactionBranchID, 
			SunT1CodeID, 
			SunT2CodeID, 
			AssumedDirectFlag, 
			PolicyYear, 
			TransactionASLOBID, 
			StateCodeID, 
			TransactionICP, 
			TransactionICPFlag, 
			AccidentYear, 
			AccidentQuarter, 
			AccidentMonth, 
			PolicyQuarter, 
			PolicyMonth, 
			Sol2Key, 
			AwwFlag, 
			AssuredCountryID, 
			RiskLocationCountryID, 
			TransactionLobID, 
			ParticipantID, 
			OnShoreFlagID, 
			CatAllocation, 
			CatCode,
			EarnPremUSD, 
			EarnCededPremUSD, 
			GrossIBNR, 
			CededIBNR, 
			AdhocAllocationFlag,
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
			GrossIbnrOrigCur,
			CededIbnrOrigCur
		)
		SELECT
			PartitionKey,
			SunPeriod, 
			AllocationSourceID, 
			PolicySourceID, 
			PolicyNumber, 
			CededPolicyNumberID, 
			ActuarialLOBID, 
			TransactionInsurerID, 
			TransactionBranchID, 
			SunT1CodeID, 
			SunT2CodeID, 
			AssumedDirectFlag, 
			PolicyYear, 
			TransactionASLOBID, 
			StateCodeID, 
			TransactionICP, 
			TransactionICPFlag, 
			AccidentYear, 
			AccidentQuarter, 
			AccidentMonth, 
			PolicyQuarter, 
			PolicyMonth, 
			Sol2Key, 
			AwwFlag, 
			AssuredCountryID, 
			RiskLocationCountryID, 
			TransactionLobID, 
			ParticipantID, 
			OnShoreFlagID, 
			CatAllocation, 
			CatCode,
			EarnPremUSD, 
			EarnCededPremUSD, 
			GrossIBNR, 
			CededIBNR, 
			AdhocAllocationFlag,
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
			GrossIbnrOrigCur,
			CededIbnrOrigCur
		FROM
			work.IBNR_History_Swap_Lloyds_OUT (NOLOCK)
		WHERE
			AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion


	ALTER TABLE work.IBNR_History_Swap_Lloyds_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 


PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

--Update lastbuilddate for rebuild flag
UPDATE 
	IBNR.admin.LastBuild 
SET 
	LastBuildDate= GETDATE()
WHERE
	AllocationSourceID=@AllocationSourceID
	and AdhocAllocationFlag = @AdhocAllocationFlag
PRINT 'LastBuildUpdate'

END

