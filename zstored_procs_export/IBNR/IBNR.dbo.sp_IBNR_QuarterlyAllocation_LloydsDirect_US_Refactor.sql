-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_LloydsDirect_US_Refactor

 
-- sp_IBNR_QuarterlyAllocation_LloydsDirect_US_Refactor '2024006',0
CREATE   PROC [dbo].[sp_IBNR_QuarterlyAllocation_LloydsDirect_US_Refactor]
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT=0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_LloydsDirect_Key_OC_Refactor

	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2017-09-06	Gray Eastaugh	Initial version
	**      2024-11-12  Infosys         Modified Sp to optimize execution time and created permanent table
	******************************************************************************/

BEGIN

DECLARE @LastDayPeriod SMALLDATETIME		-- THe last day of the YTD period
SET @LastDayPeriod=DATEADD(m,1,CAST((RIGHT(@Period,2) + '/01/' + LEFT(@Period,4)) as DATETIME))-1


-- Determine the Act Lobs that are relevant for this allocation
	SELECT DISTINCT
		ActuarialLob
	INTO 
		#ActuarialIBNR
	FROM
		IBNR.dbo.Adjustments_Qtr_LloydsDirect (NOLOCK)
	WHERE
		SunPeriod=@Period AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		AND MasterRegion='USA'


	SELECT DISTINCT 
		T1.PLCY_NBR , 
		T1.BRANCH_CD  collate database_default BRANCH_CD, 
		T1.INSRD_CD  collate database_default INSRD_CD,
		ISNULL(T2.SIF_OIF,'') collate database_default as OnShoreFlag,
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
		END	collate database_default Sun_T2_Code,
		CAST(T1.UW__1  AS VARCHAR(4)) +
		CAST(CASE	
			WHEN INSRD_CD='AWLL' THEN CASE WHEN T2.SIF_OIF='OIF' THEN 'OFGTF' WHEN T2.SIF_OIF='SIF' THEN 'SGTF' END 
			ELSE ''
		END AS VARCHAR(5)) AS L10

	INTO 
		#tmpPolicyBranch  
	FROM 
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT T1 (NOLOCK) INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_EDW T2 (NOLOCK)
			ON T1.PLCY_NBR=T2.PLCY_NBR INNER JOIN
		#ActuarialIBNR ActIBNR (NOLOCK)
			ON T2.ACTUARIAL_LOB=ActIBNR.ActuarialLob collate database_default INNER JOIN
		DM_DataStandard.dbo.DirectL6Mapping D6 (NOLOCK) ON T1.BRANCH_CD= D6.branchcode COLLATE database_default OUTER APPLY
		(SELECT L1,MBU FROM EDW_PREPROD.dbo.GET_DirectL1Mapping (T1.INSRD_CD,T1.BRANCH_CD ,T1.RISK_LOC_CTRY_CD)) L1_Lookup  OUTER APPLY
		(SELECT L2 FROM EDW_PREPROD.dbo.GET_DirectL2Mapping (BRANCH_CD,T2.AwwFlag,ASSMD_DIRECT_CD,T1.PLCY_PROD_DEPT_CD)) L2_Lookup OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping (T1.PLCY_PROD_DEPT_CD ,T1.PLCY_LOB_CD,T1.INSRD_CD,T1.BRANCH_CD,T2.US_BUSINESS_TYPE_FLAG)) L3_Lookup

--determine if worktable requires reload
DECLARE @AllocationSourceID SMALLINT 
DECLARE @LastBuildIBNR SMALLDATETIME
DECLARE @LastBuildEDW SMALLDATETIME	
DECLARE @ForceRebuild SMALLINT

SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Lloyds US'
SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild WHERE AllocationSourceID=@AllocationSourceID and AdhocAllocationFlag = @AdhocAllocationFlag
SELECT TOP 1 @LastBuildEDW = ISNULL(process_end_datetime,'1987-10-08') FROM ETL.dbo.etl_controller WITH (NOLOCK) WHERE group_name='earnings' AND (is_active=1 OR active='Y') ORDER BY group_sequence_number DESC,process_sequence_number desc

SET @ForceRebuild=	CASE WHEN @LastBuildEDW < @LastBuildIBNR THEN 0 
						 ELSE 1
					END

IF @ForceRebuild=1 
BEGIN

TRUNCATE TABLE IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US;

INSERT INTO IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US WITH (TABLOCK)
SELECT
	@Period as [SunPeriod],
	PolicySource collate database_default as PolicySource,
	[Policy Number] collate database_default as PolicyNumber,
	CededPolicyNumber collate database_default as CededPolicyNumber, 
	[Participant Code] collate database_default as ParticipantCode,
	COALESCE(Earn.YOA,YEAR(EARN.[Inception Date])) as PolicyYear,
	Earn.ActuarialLOB collate database_default   as ActuarialLOB,
	PolBranch.INSRD_CD collate database_default as TransactionInsurerCode,
	PolBranch.BRANCH_CD collate database_default as TransactionBranchCode,
	CASE 
		WHEN Earn.USBusinessType='Brokerage' THEN 'B'
		WHEN Earn.USBusinessType='Specialty' THEN 'S'
		WHEN Earn.USBusinessType='Runoff' THEN 'X'
		WHEN Earn.USBusinessType='Reinsurance' THEN 'R'
		ELSE 'I' END
	 as Sun_T1_Code,
	Sun_T2_Code,
	YEAR(Earn.[Accounting Period Date]) as AccidentYear,
	Earn.TransactionASLOB,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END as StateCode,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END  as TransactionICP,
	LEFT(EARN.transactionICPFlag,1) AS TransactionICPFlag,
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
	WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
	WHEN Earn.AssumedDirectFlag IS NULL THEN '-9999' 
	ELSE Earn.AssumedDirectFlag END as AssumedDirectFlag,
 	SUM([Earned Premium (USD)]) as EarnPremUSD,
	SUM([Earned Ceded Premium (USD)]) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(0 as FLOAT) as GroupTotal_GrossIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as GrossIBNR ,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as CededIBNR ,
	LOB_CD as TransactionLOB,
	EARN.solvency_II_regulatory_key as Sol2Key,
	ISNULL([Assured Country], 'Uncoded') as AssuredCountry,
	ISNULL(RiskLocationCountry,'Uncoded') as RiskLocationCountry,
	ISNULL(SIF_OIF,'Uncoded')  collate database_default as OnShoreFlag,
	CASE WHEN [Product Group Name]='Property' THEN 'P' ELSE 'C' END  collate database_default as PropCasFlag,
	OriginalCurrencyCode AS OrigCurCode,
	SUM([Earned Premium (Original)]) AS EarnPremOrigCur,
	SUM([Earned Ceded Premium (Original)]) AS EarnCededPremOrigCur,
	PolBranch.MBU, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	PolBranch.L01, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	PolBranch.L02, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	PolBranch.L03, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	YEAR(Earn.[Accounting Period Date]) AS L04,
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
--Replaced Temporary table #IBNR_Current_WorkTable_LloydsDirect with Permanent table IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US
--INTO 
--	#IBNR_Current_WorkTable_LloydsDirect 
FROM  
	AW_EDW.legacy.genius_earnings Earn (NOLOCK) INNER JOIN
	#tmpPolicyBranch PolBranch (NOLOCK) ON [Accounting Period Date] <= @LastDayPeriod
	AND 	isnull(Earn.AwwFlag,'N') ='N'
	AND Earn.TransactionREVCD='PRM' AND Earn.[Policy Number]=PolBranch.PLCY_NBR collate database_default INNER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL (NOLOCK)
		ON Earn.[Policy Number]=ATT_POL.PLCY_NBR COLLATE database_default 
--Replaced Where clause with Join condition (IBNR Refactor)
--WHERE 
--	[Accounting Period Date] <= @LastDayPeriod
--	AND 	isnull(Earn.AwwFlag,'N') ='N'
--	AND Earn.TransactionREVCD='PRM'
GROUP BY
	PolicySource collate database_default,
	[Policy Number] collate database_default,
	COALESCE(Earn.YOA,YEAR(EARN.[Inception Date])),
	Earn.ActuarialLOB collate database_default,
	PolBranch.INSRD_CD collate database_default,
	PolBranch.BRANCH_CD collate database_default,
	CASE 
		WHEN Earn.USBusinessType='Brokerage' THEN 'B'
		WHEN Earn.USBusinessType='Specialty' THEN 'S'
		WHEN Earn.USBusinessType='Runoff' THEN 'X'
		WHEN Earn.USBusinessType='Reinsurance' THEN 'R'
		ELSE 'I' END,
	Sun_T2_Code ,
	YEAR(Earn.[Accounting Period Date]),
	Earn.TransactionASLOB,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END ,
	LEFT(EARN.transactionICPFlag,1),
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
	WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
	WHEN Earn.AssumedDirectFlag IS NULL THEN '-9999' 
	ELSE Earn.AssumedDirectFlag END,
	LOB_CD,
	EARN.solvency_II_regulatory_key,
	CededPolicyNumber collate database_default, 
	[Participant Code] collate database_default,
	ISNULL([Assured Country], 'Uncoded') ,
	ISNULL(RiskLocationCountry,'Uncoded'),
	ISNULL(ATT_POL.SIF_OIF,'Uncoded') collate database_default,
	CASE WHEN [Product Group Name]='Property' THEN 'P' ELSE 'C' END  collate database_default,
	OriginalCurrencyCode,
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
	

-- Aviation fix for ceded earnings that were topsided in the GL for 2013 accident year
INSERT INTO 
	IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US
SELECT
	@Period as SunPeriod,
	PolicySource collate database_default as PolicySource,
	[Policy Number] collate database_default as PolicyNumber,
	CededPolicyNumber collate database_default as CededPolicyNumber, 
	[Participant Code] collate database_default as ParticipantCode,
	YEAR(EARN.[Inception Date]) as YearOfAccount,
	Earn.ActuarialLOB collate database_default   as ActuarialLOB,
	TransactionInsurerCode collate database_default as TransactionInsurerCode,
	TransactionBranchCode collate database_default as TransactionBranchCode,
	CASE 
		WHEN Earn.BranchGroup<>'USA' THEN 'I'
		WHEN Earn.USBusinessType='Brokerage' THEN 'B'
		WHEN Earn.USBusinessType='Specialty' THEN 'S'
		WHEN Earn.USBusinessType='Runoff' THEN 'X'
		WHEN Earn.USBusinessType='Reinsurance' THEN 'R'
		ELSE 'I' END
	 as Sun_T1_Code,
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
	END	collate database_default Sun_T2_Code,
	YEAR(Earn.[Accounting Period Date]) as AccidentYear,
	Earn.TransactionASLOB,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END as StateCode,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END as TransactionICP,
	LEFT(EARN.transactionICPFlag,1),
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
	WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
	WHEN Earn.AssumedDirectFlag IS NULL THEN '-9999' 
	ELSE Earn.AssumedDirectFlag END as AssumedDirectFlag,
 	SUM([Earned Premium (USD)]) as EarnPremUSD,
	SUM([Earned Ceded Premium (USD)]) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(0 as FLOAT) as GroupTotal_GrossIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as GrossIBNR ,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as CededIBNR ,
	LOB_CD as TransactionLOBCode,
	EARN.solvency_II_regulatory_key as Sol2Key,
	ISNULL([Assured Country], 'Uncoded') as AssuredCountry,
	ISNULL(RiskLocationCountry,'Uncoded') as RiskLocationCountry,
	ISNULL(SIF_OIF,'Uncoded')  collate database_default as OnShoreFlag,
	CASE WHEN [Product Group Name]='Property' THEN 'P' ELSE 'C' END  collate database_default as PropCasFlag,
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
	CAST(0 as FLOAT) as GrossLossRatio,
	CAST(0 as FLOAT) as GrossIbnrOrigCur,
	CAST(0 as FLOAT) as CededLossRatio,
	CAST(0 as FLOAT) as CededIbnrOrigCur
FROM  
	IBNR.dbo.AviationFix2013 Earn  (NOLOCK)  INNER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL  (NOLOCK) 
		ON [Accounting Period Date] <= @LastDayPeriod AND Earn.[Policy Number]=ATT_POL.PLCY_NBR COLLATE database_default INNER JOIN
	#ActuarialIBNR ActLob  (NOLOCK) on Earn.ActuarialLOB=ActLob.ActuarialLob
	--Replaced Where clause with Join condition (IBNR Refactor)
--WHERE 
--	[Accounting Period Date] <= @LastDayPeriod
GROUP BY
	PolicySource collate database_default,
	[Policy Number] collate database_default,
	YEAR(EARN.[Inception Date]),
	Earn.ActuarialLOB collate database_default,
	TransactionInsurerCode collate database_default,
	TransactionBranchCode collate database_default,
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
	END	collate database_default ,
	YEAR(Earn.[Accounting Period Date]),
	Earn.TransactionASLOB,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END ,
	LEFT(EARN.transactionICPFlag,1),
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
		WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
		WHEN Earn.AssumedDirectFlag IS NULL THEN '-9999' 
		ELSE Earn.AssumedDirectFlag END,
	LOB_CD,
	EARN.solvency_II_regulatory_key,
	CededPolicyNumber collate database_default, 
	[Participant Code] collate database_default,
	ISNULL([Assured Country], 'Uncoded') ,
	ISNULL(RiskLocationCountry,'Uncoded'),
	ISNULL(ATT_POL.SIF_OIF,'Uncoded') collate database_default,
	CASE WHEN [Product Group Name]='Property' THEN 'P' ELSE 'C' END  collate database_default,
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
		[Policy Number] COLLATE DATABASE_default AS PolicyNumber,
		TransactionInsurerCode COLLATE DATABASE_default AS TransactionInsurerCode, 
		TransactionBranchCode COLLATE DATABASE_default AS TransactionBranchCode,
		CASE
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			ELSE [Product Department Code] 
		END	collate database_default Sun_T2_Code,
		YEAR([Accounting Period Date]) AS AccidentYear,
		SUM([Earned Premium (USD)]) as EP,
		SUM([Earned Ceded Premium (USD)]) as CEP
	FROM 
		EARNINGS.dbo.tbl_ep_gp EP_GP (NOLOCK) where --Replaced join table logic with Where clause to reduce execution time (IBNR Refactor)
		EP_GP.ActuarialLob COLLATE database_default in (Select DISTINCT ActuarialLOB from #ActuarialIBNR (NOLOCK) ) 
--				#ActuarialIBNR ActLobList ON EP_GP.ActuarialLOB=ActLobList.ActuarialLob COLLATE database_default
	group by 
		[Policy Number] COLLATE DATABASE_default,
		TransactionInsurerCode COLLATE DATABASE_default, 
		TransactionBranchCode COLLATE DATABASE_default,
		CASE
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			ELSE [Product Department Code] 
		END	collate database_default,
		YEAR([Accounting Period Date]) 
	UNION
	SELECT 
		[Policy Number] COLLATE DATABASE_default AS PolicyNumber,
		TransactionInsurerCode COLLATE DATABASE_default AS TransactionInsurerCode, 
		TransactionBranchCode COLLATE DATABASE_default AS TransactionBranchCode,
		CASE
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			ELSE [Product Department Code] 
		END	collate database_default Sun_T2_Code,
		YEAR([Accounting Period Date]) AS AccidentYear,
		SUM([Earned Premium (USD)]) as EP,
		SUM([Earned Ceded Premium (USD)]) as CEP
	FROM  
		IBNR.dbo.AviationFix2013 Earn  (NOLOCK) INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL  (NOLOCK) 
			ON Earn.[Policy Number]=ATT_POL.PLCY_NBR COLLATE database_default INNER JOIN
		#ActuarialIBNR ActLob  (NOLOCK) on Earn.ActuarialLOB=ActLob.ActuarialLob
	group by 
		[Policy Number] COLLATE DATABASE_default,
		TransactionInsurerCode COLLATE DATABASE_default, 
		TransactionBranchCode COLLATE DATABASE_default,
		CASE
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			ELSE [Product Department Code] 
		END	collate database_default,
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
	#tmpPOL  (NOLOCK) 
GROUP BY
	PolicyNumber,AccidentYear
HAVING
	COUNT(0)>1
-- END OF Policy Exclusions


	DELETE 	IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US WHERE PolicyNumber IN (SELECT PolicyNumber FROM #tmpPolicyExclusions (NOLOCK) )

	UPDATE 
		IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US
	SET
		ActuarialLOB=COALESCE(T2.ActuarialLob,T1.ActuarialLob)
	FROM	
		IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US T1 LEFT OUTER JOIN
		IBNR.dbo.MAP_ActuarialLob T2 ON T1.TransactionBranchCode=T2.BranchCode AND T1.Sun_T2_Code=T2.Sun_T2_Code

END


SELECT 
--	Earn.PolicySource,
	ActuarialLob,
	AccidentYear,
	PolicyYear,
	CAST(0 as FLOAT) as ADJGrossIBNR,
	CAST(0 as FLOAT) as ADJCededIBNR,
	SUM(EarnPremUSD) as GroupEarnedPremUSD,
	SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD 
INTO
	#IBNR_Current_WorkTable_GroupEarnings_LloydsDirect
FROM
	IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US Earn  (NOLOCK) 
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
		ON ADJ.SunPeriod=@Period 
		AND ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag
	AND ISNULL(ADJ.MasterRegion,'')='USA' AND
			T1.AccidentYear=ADJ.AccidentYear AND
			T1.PolicyYear=ADJ.YearOfAccount AND
			T1.ActuarialLOB=ADJ.ActuarialLob  collate database_default
--Replaced Where clause with Join condition (IBNR Refactor)
--WHERE
--	ADJ.SunPeriod=@Period
--	AND ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag
--	AND ISNULL(ADJ.MasterRegion,'')='USA'
	

UPDATE 
	IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US
SET
	GroupTotal_EarnedPremUSD = GroupEarnedPremUSD,
	GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD,
	GroupTotal_GrossIBNR=ADJGrossIBNR,
	GroupTotal_CededIBNR=ADJCededIBNR
FROM
	IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_LloydsDirect  T2 
		ON 
		T1.ActuarialLOB=t2.ActuarialLOB 
		AND t1.AccidentYear=t2.AccidentYear
		AND T1.PolicyYear=T2.PolicyYear


UPDATE 
	IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	GrossIBNR= (CASE WHEN GroupTotal_EarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_GrossIBNR as FLOAT),
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END,
	CededIBNR= (CASE WHEN GroupTotal_EarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_CededIBNR as FLOAT)
FROM 
	IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US

-- OC Calculation
UPDATE 
	IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END





	--DECLARE @AllocationSourceID TINYINT
	DECLARE @AllocationSourceChar VARCHAR(3)
	--SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Lloyds US'
	SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))

	-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
	EXEC admin.spCreatPartitionWorkTables 'Lloyds_US' -- No spaces allowed, the proc will remove them

	-- Swap any existing data from this partition out
	DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
	DECLARE @create_constraint_sql NVARCHAR(2000) 
	DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
	-- Determine the Partition Key
	SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  

	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_Lloyds_US_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_Lloyds_US_IN
		DROP CONSTRAINT IBNR_History_Swap_Lloyds_US_PartitionKey
	END	

	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_Lloyds_US_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_Lloyds_US_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_Lloyds_US_OUT

	PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

	INSERT INTO
		IBNR.work.IBNR_History_Swap_Lloyds_US_IN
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
			IBNR.work.IBNR_Current_WorkTable_LloydsDirect_US Main  (NOLOCK) INNER JOIN
			IBNR.map.TransactionInsurer Insurer  (NOLOCK) ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  INNER JOIN
			IBNR.map.TransactionBranch Branch  (NOLOCK) ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  INNER JOIN
			IBNR.map.PolicySource PS  (NOLOCK) ON Main.PolicySource=PS.PolicySource  COLLATE database_default  INNER JOIN
			IBNR.map.SunT1Code SunT1  (NOLOCK) ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default INNER JOIN
			IBNR.map.SunT2Code SunT2  (NOLOCK) ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default INNER JOIN
			IBNR.map.ActuarialLob ActLob  (NOLOCK) ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default LEFT OUTER JOIN
			IBNR.map.CededPolicy MapCedPol  (NOLOCK) ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT OUTER JOIN
			IBNR.map.Participant MapPart  (NOLOCK) ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
			IBNR.map.Country AsrdCountry  (NOLOCK) ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
			IBNR.map.Country RiskCountry  (NOLOCK) ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT OUTER JOIN
			IBNR.map.TransactionASLOB ASLOB  (NOLOCK) ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
			IBNR.map.TransactionLOB LOB  (NOLOCK) ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
			IBNR.map.StateCode MapState  (NOLOCK) ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
			IBNR.map.OnShoreFlag MapOnShore  (NOLOCK) ON Main.StateCode=MapOnShore.OnShoreFlag  COLLATE database_default
		WHERE
			GrossIBNR<>0 or CededIBNR<>0


-- Since the entire partition was switched out it may also include adhoc/non-adhoc.  We need to include any adhoc/non-adhoc allocation
-- data in the flip back in.  ie.  if the current allocation proc run is for Adhoc only if we don't include the existing non-adhoc that was in 
-- the history partition table it won't be included in the switch back in of the current IN partition (unless the insert below is processes as well).
 	DECLARE @AdhocAllocationFlag_Inclusion BIT 
	SET @AdhocAllocationFlag_Inclusion=CASE WHEN @AdhocAllocationFlag=1 THEN 0 ELSE 1 END 


	INSERT INTO
		IBNR.work.IBNR_History_Swap_Lloyds_US_IN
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
			work.IBNR_History_Swap_Lloyds_US_OUT 
		WHERE
			AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion


	ALTER TABLE work.IBNR_History_Swap_Lloyds_US_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 


PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 
--Update Last Build Date for workperiod reload check
UPDATE 
	IBNR.admin.LastBuild 
SET 
	LastBuildDate= GETDATE()
WHERE
	AllocationSourceID=@AllocationSourceID
	and AdhocAllocationFlag = @AdhocAllocationFlag

PRINT @AllocationSourceID
PRINT @AdhocAllocationFlag

END

