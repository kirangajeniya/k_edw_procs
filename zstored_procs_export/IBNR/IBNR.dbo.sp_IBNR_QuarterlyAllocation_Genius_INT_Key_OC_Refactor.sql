-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_Genius_INT_Key_OC_Refactor


-- [sp_IBNR_QuarterlyAllocation_INT_AWW_Key_OC_Refactor] '2024006',0
 CREATE   PROC [dbo].[sp_IBNR_QuarterlyAllocation_Genius_INT_Key_OC_Refactor]
	@Period VARCHAR(10), @AdhocAllocationFlag SMALLINT=0
AS 

/*****************************************************************************
**		Name:	dbo.sp_IBNR_QuarterlyAllocation_Genius_INT_Key_OC_Refactor
**
**		Date:		Author:					Description:
**		----------	------------	---------------------------------------
**		07/14/2014	Gray Eastaugh			Initial version
		12/15/2015	Gray Eastaugh			Addition of Bermuda-reorg changes
		04/23/2015	Gray Eastaugh			Keyed version of the history table for optimization
		06/15/2015	Gray Eastaugh			Update to use partition switching
		06/23/2015	Gray Eastaugh			Update to include Dragon Int Branches
		8/20/2015	Gray Eastaugh			Update to include new L codes
		08/27/2015	Gray Eastaugh			Update to override L06 to match policy branch code
		01/06/2016	Gray Eastaugh			Update to override the L01
		01/18/2016	Gray Eastaugh			Update to include ceded policy exclusions
		03/16/2016	Gray Eastaugh			Update to exclude Ceded Policy/Participants from Ceded IBNR allocation (As per Allan)
		10/05/2016	Gray Eastaugh			Update to specifically select only PRM TransactionREVCD
		2018-05-11	Maxwell Hill			Add allocation on incurred claims where no earnings
		2018-12-24	Gray Eastaugh			Optimize speed by using prebuilt earnedpremium summary table
		2019-01-18	Gray Eastaugh			Include filter on branch group to resolve allocation issue for M&A across USA and Euro branches
		2019-12-29	Grray Eastaugh			Update to include filter on Premium (exclusion for the addition of Labuan Premium in new AsiaPac allocation stream)
		2024-06-20  Gray Eastaugh			Update to exclude Websure source from allocation, new Euro Lon CombCom business in Genius causing allocation issues with Websure
		2024-06-21  Kevin Broderick			Adding comment to force hotfix deploy
		2024-10-04	Infosys					Modified the SP to optimize the execution time
******************************************************************************/

BEGIN
SET NOCOUNT ON
---Refreshing the views (IBNR Refactor)
---Added the views to avoid fetching data at run time  (IBNR Refactor)
EXEC sys.sp_refreshview 'dbo.VW_IBNR_Actuarial_INT_Key_OC';
EXEC sys.sp_refreshview 'dbo.VW_IBNR_Policy_Branch_INT_Key_OC';

-- GROSS IBNR PROCESS
DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)

DECLARE @LastDayPeriod DATETIME		-- THe last day of the YTD period
SET @LastDayPeriod=DATEADD(m,1,CAST((RIGHT(@Period,2) + '/01/' + LEFT(@Period,4)) AS DATETIME))-1

-- Check to see if the work.EarnedPremiumSummary needs to be rebuilt
	DECLARE @PeriodInt INT = CAST(@Period AS INT)
	EXEC IBNR.admin.spBuildEarnedSummary @PeriodINT

-- Determine the Act Lobs that are relevant for this allocation

SELECT
	ActuarialLob,
	AccidentYear,
	GroupTotal_GrossIBNR,   
	GroupTotal_CededIBNR   
INTO
	#ActuarialIBNR
FROM
	IBNR.dbo.VW_IBNR_Actuarial_INT_Key_OC (NOLOCK) ---- first view (IBNR Refactor)
WHERE
	Adj_Qtr_Period=@Period_ITD AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag

SELECT DISTINCT
	PLCY_NBR,
	BRANCH_CD,
	INSRD_CD,
	OnShoreFlag,
	L06,
	L01,
	MBU,
	L02
INTO
	#tmpPolicyBranch  
FROM
	#ActuarialIBNR ActIBNR (NOLOCK) INNER JOIN
	IBNR.dbo.VW_IBNR_Policy_Branch_INT_Key_OC PB (NOLOCK)  ---- second view (IBNR Refactor)
ON PB.ACTUARIAL_LOB=ActIBNR.ActuarialLob collate database_default

CREATE NONCLUSTERED COLUMNSTORE INDEX idxTempPolBranch ON #tmpPolicyBranch (PLCY_NBR)

PRINT 'Start Main Earn:' +  CAST(GETDATE() as VARCHAR(100)) 

-- Create detailed allocation table - based on Policy Source and Allocation Type
--determine if worktable requires reload
DECLARE @AllocationSourceID TINYINT 
DECLARE @LastBuildIBNR SMALLDATETIME
DECLARE @LastBuildEDW SMALLDATETIME	
DECLARE @ForceRebuild SMALLINT

SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Genius INT'
SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild WHERE AllocationSourceID=@AllocationSourceID and AdhocAllocationFlag = @AdhocAllocationFlag
SELECT TOP 1 @LastBuildEDW = ISNULL(process_end_datetime,'1987-10-08') FROM ETL.dbo.etl_controller WITH (NOLOCK) WHERE group_name='earnings' AND (is_active=1 OR active='Y') ORDER BY group_sequence_number DESC,process_sequence_number desc

SET @ForceRebuild=	CASE WHEN @LastBuildEDW < @LastBuildIBNR THEN 0 
						 ELSE 1
					END

IF @ForceRebuild=1 
BEGIN
		IF EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_tmp_ActLOB')
		DROP INDEX IDX_tmp_ActLOB ON [work].[IBNR_Current_WorkTable_Genius_INT];

		TRUNCATE TABLE IBNR.work.IBNR_Current_WorkTable_Genius_INT;
		
		INSERT INTO IBNR.work.IBNR_Current_WorkTable_Genius_INT WITH (TABLOCK)
		SELECT
			@Period  AS [SunPeriod],
			Earn.PolicySource,
			Earn.PolicyNumber,
			Earn.CededPolicyNumber,
			Earn.PolicyYear,
			Earn.ActuarialLOB ,
			CASE WHEN Earn.PolicySource='DRAGON' THEN Earn.TransactionInsurerCode ELSE PolBranch.INSRD_CD END AS TransactionInsurerCode,
			CASE WHEN Earn.PolicySource='DRAGON' THEN Earn.TransactionBranchCode ELSE PolBranch.BRANCH_CD END AS TransactionBranchCode,
			Earn.Sun_T1_Code,
			Earn.Sun_T2_Code,
			Earn.AccidentYear,
			Earn.TransactionASLOB,
			Earn.StateCode,
			Earn.TransactionICP,
			Earn.TransactionICPFlag,
			Earn.AssumedDirectFlag,
		 	SUM(Earn.EarnPremUSD) as EarnPremUSD,
			CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
			CAST(ActIBNR.GroupTotal_GrossIBNR as FLOAT) as GroupTotal_GrossIBNR,
			CAST(0 as FLOAT) as GrossRatio,
			CAST(0 as FLOAT) as GrossIBNR ,
			SUM(Earn.EarnCededPremUSD) as EarnCededPremUSD,
			CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
			CAST(ActIBNR.GroupTotal_CededIBNR as FLOAT) as GroupTotal_CededIBNR,	
			CAST(0 as FLOAT) as CededRatio,
			CAST(0 as FLOAT) as CededIBNR,
			Earn.ParticipantCode,
			Earn.Sol2Key,
			Earn.AssuredCountry,
			Earn.RiskLocationCountry,
			Earn.TransactionLob,	
			PolBranch.OnShoreFlag as OnShoreFlag,
			Earn.FinProdGroup,
			CAST(null as DECIMAL(5,4)) as AlaePercentage,
			CAST(null as DECIMAL(5,4)) as LossPercentage,
			Earn.OrigCurCode,
			SUM(Earn.EarnPremOrigCur) AS EarnPremOrigCur,
			SUM(Earn.EarnCededPremOrigCur) AS EarnCededPremOrigCur,
			CASE WHEN Earn.PolicySource='DRAGON' THEN Earn.MBU ELSE PolBranch.MBU END MBU,
			CASE WHEN Earn.PolicySource='DRAGON' THEN Earn.L01 ELSE PolBranch.L01 END L01, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
			CASE WHEN Earn.PolicySource='DRAGON' THEN Earn.L02 ELSE PolBranch.L02 END L02, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
			L03,
			Earn.AccidentYear AS L04,
			L05,
			CASE WHEN Earn.PolicySource='DRAGON' THEN Earn.L06 ELSE PolBranch.L06 END L06, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
			L07,
			L08,
			L09,
			L10,
			GD1,
			CAST(0 as FLOAT) as GrossLossRatio,
			CAST(0 as FLOAT) as GrossIbnrOrigCur ,
			CAST(0 as FLOAT) as CededLossRatio,
			CAST(0 as FLOAT) as CededIbnrOrigCur,
			CAST(0 as FLOAT) as GrossAlaeIBNR,
			CAST(0 as FLOAT) as GrossLossIBNR,
			CAST(0 as FLOAT) as CededAlaeIBNR,
			CAST(0 as FLOAT) as CededlossIBNR
		--INTO
		--	#IBNR_Current_WorkTable_Genius_INT
		FROM  
			#ActuarialIBNR ActIBNR (NOLOCK)
			JOIN IBNR.work.EarnedPremiumSummary Earn (NOLOCK)
				ON Earn.ActuarialLOB=ActIBNR.ActuarialLob
				AND Earn.AccidentYear=ActIBNR.AccidentYear and Earn.BranchGroup<>'USA'
				AND  earn.PolicySource NOT IN ('PREMIUM','WEBSURE') 
			LEFT JOIN #tmpPolicyBranch PolBranch (NOLOCK)
				ON Earn.PolicyNumber=PolBranch.PLCY_NBR
		-- Replace where clause with Join condition (IBNR Refactor)
		--WHERE	
		--	Earn.BranchGroup<>'USA'
		--	AND  earn.PolicySource NOT IN ('PREMIUM','WEBSURE')
			--AND earn.PolicySource<>'PREMIUM'
			--AND earn.PolicySource<>'WEBSURE'
		GROUP BY
			Earn.PolicySource,
			Earn.PolicyNumber,
			Earn.CededPolicyNumber,
			Earn.PolicyYear,
			Earn.ActuarialLOB ,
			CASE WHEN Earn.PolicySource='DRAGON' THEN Earn.TransactionInsurerCode ELSE PolBranch.INSRD_CD END,
			CASE WHEN Earn.PolicySource='DRAGON' THEN Earn.TransactionBranchCode ELSE PolBranch.BRANCH_CD END,
			Earn.Sun_T1_Code,
			Earn.Sun_T2_Code,
			Earn.AccidentYear,
			Earn.TransactionASLOB,
			Earn.StateCode,
			Earn.TransactionICP,
			Earn.TransactionICPFlag,
			Earn.AssumedDirectFlag,
			CAST(ActIBNR.GroupTotal_GrossIBNR as FLOAT),
			CAST(ActIBNR.GroupTotal_CededIBNR as FLOAT),	
			Earn.ParticipantCode,
			Earn.Sol2Key,
			Earn.AssuredCountry,
			Earn.RiskLocationCountry,
			Earn.TransactionLob,	
			PolBranch.OnShoreFlag,
			Earn.FinProdGroup,
			Earn.OrigCurCode,
			Earn.MBU,
			PolBranch.MBU,
			Earn.L01,
			PolBranch.L01,
			Earn.L02,
			PolBranch.L02,
			L03,
			L05,
			Earn.L06,
			PolBranch.L06,
			L07,
			L08,
			L09,
			L10,
			GD1
		HAVING
			SUM(Earn.EarnPremUSD) <>0	OR SUM(Earn.EarnCededPremUSD)<>0

-- Aviation fix for ceded earnings that were topsided in the GL for 2013 accident year

INSERT INTO
	IBNR.work.IBNR_Current_WorkTable_Genius_INT
	(
	SunPeriod,
	PolicySource,
	PolicyNumber,
	CededPolicyNumber,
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
	GroupTotal_EarnedPremUSD,
	GroupTotal_GrossIBNR,
	GrossRatio,
	GrossIBNR ,
	EarnCededPremUSD,
	GroupTotal_EarnedCededPremUSD,
	GroupTotal_CededIBNR,	
	CededRatio,
	CededIBNR,
	ParticipantCode,
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	TransactionLob,	
	OnShoreFlag,
	FinProdGroup,
	AlaePercentage,
	LossPercentage,
	OrigCurCode,
	EarnPremOrigCur,
	EarnCededPremOrigCur,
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
	GrossLossRatio,
	GrossIbnrOrigCur ,
	CededLossRatio,
	CededIbnrOrigCur,
	GrossAlaeIBNR,
	GrossLossIBNR,
	CededAlaeIBNR,
	CededlossIBNR
	)

SELECT
	@period as SunPeriod,
	Earn.PolicySource COLLATE DATABASE_DEFAULT AS PolicySource,
	[Policy Number]  COLLATE DATABASE_DEFAULT AS  PolicyNumber,
	CededPolicyNumber  COLLATE DATABASE_DEFAULT AS CededPolicyNumber,
	YEAR(EARN.[Inception Date]) AS PolicyYear,
	Earn.ActuarialLOB COLLATE DATABASE_DEFAULT   AS ActuarialLOB,
	Earn.TransactionInsurerCode COLLATE DATABASE_DEFAULT AS TransactionInsurerCode,
	Earn.TransactionBranchCode COLLATE DATABASE_DEFAULT AS TransactionBranchCode,
	CASE
		WHEN Earn.BranchGroup<>'USA' THEN 'I'
		WHEN Earn.USBusinessType='Brokerage' THEN 'B'
		WHEN Earn.USBusinessType='Specialty' THEN 'S'
		WHEN Earn.USBusinessType='Runoff' THEN 'X'
		WHEN Earn.USBusinessType='Reinsurance' THEN 'R'
		ELSE 'I' END  COLLATE DATABASE_DEFAULT  
	 AS Sun_T1_Code,
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND Earn.PolicySource='DRAGON' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code]
	END	COLLATE DATABASE_DEFAULT Sun_T2_Code,
	YEAR(Earn.[Accounting Period Date]) AS AccidentYear,
	Earn.TransactionASLOB  COLLATE DATABASE_DEFAULT AS  TransactionASLOB,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END  COLLATE DATABASE_DEFAULT AS  StateCode,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP AS MONEY) ELSE CAST(0 AS MONEY) END AS TransactionICP,
	LEFT(EARN.transactionICPFlag,1)  COLLATE DATABASE_DEFAULT AS TransactionICPFlag,
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A'
	WHEN Earn.AssumedDirectFlag='Direct' THEN 'D'
	WHEN Earn.AssumedDirectFlag IS NULL THEN ''
	ELSE Earn.AssumedDirectFlag END  COLLATE DATABASE_DEFAULT AS AssumedDirectFlag,
 	SUM([Earned Premium (USD)]) AS EarnPremUSD,
	CAST(0 AS FLOAT) AS GroupTotal_EarnedPremUSD,
	CAST(ActIBNR.GroupTotal_GrossIBNR AS FLOAT) AS GroupTotal_GrossIBNR,
	CAST(0 AS FLOAT) AS GrossRatio,
	CAST(0 AS FLOAT) AS GrossIBNR ,
	SUM([Earned Ceded Premium (USD)]) AS EarnCededPremUSD,
	CAST(0 AS FLOAT) AS GroupTotal_EarnedCededPremUSD,
	CAST(ActIBNR.GroupTotal_CededIBNR AS FLOAT) AS GroupTotal_CededIBNR,	
	CAST(0 AS FLOAT) AS CededRatio,
	CAST(0 AS FLOAT) AS CededIBNR,
	[Participant Code]  COLLATE DATABASE_DEFAULT AS ParticipantCode,
	EARN.solvency_II_regulatory_key AS Sol2Key,
	ISNULL([Assured Country], '')  COLLATE DATABASE_DEFAULT AS AssuredCountry,
	ISNULL(RiskLocationCountry,'')  COLLATE DATABASE_DEFAULT AS RiskLocationCountry,
	LOB_CD  COLLATE DATABASE_DEFAULT AS TransactionLob,	
	PolBranch.OnShoreFlag AS OnShoreFlag,
	NULL AS FinProdGroup,
	CAST(NULL AS DECIMAL(5,4)) AS AlaePercentage,
	CAST(NULL AS DECIMAL(5,4)) AS LossPercentage,
	OriginalCurrencyCode,
	SUM([Earned Premium (Original)]) AS EarnPremOrigCur,
	SUM([Earned Ceded Premium (Original)]) AS EarnCededPremOrigCur,
	Earn.MBU,
	Earn.L01,
	Earn.L02,
	L03,
	YEAR(Earn.[Accounting Period Date]) AS L04,
	L05,
	Earn.L06,
	L07,
	L08,
	L09,
	L10,
	GD1,
	CAST(0 AS FLOAT) AS GrossLossRatio,
	CAST(0 AS FLOAT) AS GrossIbnrOrigCur ,
	CAST(0 AS FLOAT) AS CededLossRatio,
	CAST(0 AS FLOAT) AS CededIbnrOrigCur,
	CAST(0 AS FLOAT) AS GrossAlaeIBNR,
	CAST(0 AS FLOAT) AS GrossLossIBNR,
	CAST(0 AS FLOAT) AS CededAlaeIBNR,
	CAST(0 AS FLOAT) AS CededlossIBNR
FROM  
	IBNR.dbo.AviationFix2013 Earn (NOLOCK) INNER JOIN
	#tmpPolicyBranch PolBranch (NOLOCK) ON Earn.[Policy Number]=PolBranch.PLCY_NBR COLLATE DATABASE_DEFAULT  INNER JOIN
	#ActuarialIBNR ActIBNR (NOLOCK)
		ON Earn.ActuarialLOB=ActIBNR.ActuarialLob COLLATE DATABASE_DEFAULT
		AND YEAR(Earn.[Accounting Period Date])=ActIBNR.AccidentYear
GROUP BY
	Earn.PolicySource COLLATE DATABASE_DEFAULT,
	[Policy Number]  COLLATE DATABASE_DEFAULT,
	CededPolicyNumber  COLLATE DATABASE_DEFAULT,
	YEAR(EARN.[Inception Date]),
	Earn.ActuarialLOB COLLATE DATABASE_DEFAULT  ,
	Earn.TransactionInsurerCode COLLATE DATABASE_DEFAULT,
	Earn.TransactionBranchCode COLLATE DATABASE_DEFAULT,
	CASE
		WHEN Earn.BranchGroup<>'USA' THEN 'I'
		WHEN Earn.USBusinessType='Brokerage' THEN 'B'
		WHEN Earn.USBusinessType='Specialty' THEN 'S'
		WHEN Earn.USBusinessType='Runoff' THEN 'X'
		WHEN Earn.USBusinessType='Reinsurance' THEN 'R'
		ELSE 'I' END  COLLATE DATABASE_DEFAULT ,
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND Earn.PolicySource='DRAGON' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code]
	END	COLLATE DATABASE_DEFAULT,
	YEAR(Earn.[Accounting Period Date]),
	Earn.TransactionASLOB  COLLATE DATABASE_DEFAULT,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP AS MONEY) ELSE CAST(0 AS MONEY) END,
	LEFT(EARN.transactionICPFlag,1)  COLLATE DATABASE_DEFAULT ,
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A'
	WHEN Earn.AssumedDirectFlag='Direct' THEN 'D'
	WHEN Earn.AssumedDirectFlag IS NULL THEN ''
	ELSE Earn.AssumedDirectFlag END  COLLATE DATABASE_DEFAULT,
	[Participant Code]  COLLATE DATABASE_DEFAULT,
	EARN.solvency_II_regulatory_key,
	ISNULL([Assured Country], '')  COLLATE DATABASE_DEFAULT,
	ISNULL(RiskLocationCountry,'')  COLLATE DATABASE_DEFAULT,
	LOB_CD  COLLATE DATABASE_DEFAULT,
	PolBranch.OnShoreFlag,
	ActIBNR.GroupTotal_GrossIBNR,
	ActIBNR.GroupTotal_CededIBNR,
	OriginalCurrencyCode,
	Earn.MBU,
	Earn.L01,
	Earn.L02,
	L03,
	L04,
	L05,
	Earn.L06,
	L07,
	L08,
	L09,
	L10,
	GD1


PRINT 'End Main Earn:' +  CAST(GETDATE() AS VARCHAR(100)) 

PRINT 'Start Policy exclusion:' +  CAST(GETDATE() AS VARCHAR(100)) 

-- Exlcude Policies that change companies as this causes
-- issues with the policy level allocation process
-- when calculation quarterly changes due to the transactional nature of the policy


SELECT
	PolicyNumber,
	TransactionInsurerCode,
	TransactionBranchCode,
	Sun_t2_Code,
	AccidentYear,
	SUM(EarnPremUSD) AS EP,
	SUM(EarnCededPremUSD) AS CEP
INTO
	#tmpPOL
FROM
	IBNR.work.IBNR_Current_WorkTable_Genius_INT  (NOLOCK)
WHERE
	PolicySource<>'DRAGON' /* Exclude the Dragon policies because the finprodgroup makes actuarial lob transactional*/
GROUP BY
	PolicyNumber,
	TransactionInsurerCode,
	TransactionBranchCode,
	Sun_t2_Code,
	AccidentYear
--HAVING
	--(SUM(EarnPremUSD) <>0 OR	SUM(EarnCededPremUSD)<>0) 


---Created CTE logic to avoid creating the temp tables (IBNR Refactor)
;WITH CTE_tmpPolicyExclusions AS (
SELECT
	PolicyNumber,AccidentYear
--INTO
--	#tmpPolicyExclusions
FROM	
	#tmpPOL (NOLOCK)
GROUP BY
	PolicyNumber,AccidentYear
HAVING
	COUNT(0)>1 )
-- END OF Policy Exclusions

--DELETE 	#IBNR_Current_WorkTable_Genius_INT WHERE PolicyNumber IN (SELECT PolicyNumber FROM #tmpPolicyExclusions)  ---- Replace the Temp table to CTE (IBNR Refactor)
DELETE 	IBNR.work.IBNR_Current_WorkTable_Genius_INT  WHERE PolicyNumber IN (SELECT PolicyNumber FROM CTE_tmpPolicyExclusions)

PRINT 'End Policy exclusion:' +  CAST(GETDATE() AS VARCHAR(100)) 

PRINT 'Start index:' +  CAST(GETDATE() AS VARCHAR(100)) 

IF NOT EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_tmp_ActLOB')
CREATE NONCLUSTERED COLUMNSTORE INDEX IDX_tmp_ActLOB ON work.IBNR_Current_WorkTable_Genius_INT  (ActuarialLob,AccidentYear)

PRINT 'ENd index:' +  CAST(GETDATE() AS VARCHAR(100)) 

 

-- FIX L03 codes for Property that had the T2 remapped

UPDATE
	IBNR.work.IBNR_Current_WorkTable_Genius_INT
SET	
	L03=L3_Lookup.L3
FROM IBNR.work.IBNR_Current_WorkTable_Genius_INT  Main
OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping ('P1',Main.Sun_T2_Code,Main.TransactionInsurerCode,Main.TransactionBranchCode,Main.Sun_T1_Code)) L3_Lookup
WHERE
	Main.L03<>L3_Lookup.L3 COLLATE DATABASE_DEFAULT
	AND Main.Sun_T2_Code IN ('GEN','ENER','INT','FGP','RET')

--- Ceded allocation exclusions

UPDATE
	IBNR.work.IBNR_Current_WorkTable_Genius_INT  
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	IBNR.work.IBNR_Current_WorkTable_Genius_INT  Main INNER JOIN
	IBNR.admin.CededIbnrAllocationExclusion CedEx
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode
WHERE
	CedEx.AllocationSource LIKE '%Genius Int%'			

-- END Ceded allocation Exclusions

PRINT 'Start Earn summary:' +  CAST(GETDATE() AS VARCHAR(100)) 

 END
-- Added logic to check if IBNR_Current_WorkTable_Genius_INT contain current quarter data then update the actuarial gross IBNR and ceded IBNR (IBNR Refactor)
ELSE IF @ForceRebuild=0
	BEGIN

		UPDATE WK
		SET WK.GroupTotal_GrossIBNR= ACT.GroupTotal_GrossIBNR, WK.GroupTotal_CededIBNR= ACT.GroupTotal_CededIBNR
		FROM IBNR.work.IBNR_Current_WorkTable_Genius_INT WK
		INNER JOIN #ActuarialIBNR ACT
		ON WK.ActuarialLOB= ACT.ActuarialLob
		AND WK.AccidentYear= ACT.AccidentYear
		AND WK.GroupTotal_GrossIBNR <> ACT.GroupTotal_GrossIBNR 
		AND WK.GroupTotal_CededIBNR <> ACT.GroupTotal_CededIBNR



	END

SELECT
	ActuarialLob,
	AccidentYear,
--Changing to decimal 16,2 to eliminate tiny decimals from group total, these will now just be 0
	--SUM(EarnPremUSD) AS GroupEarnedPremUSD,
	--SUM(EarnCededPremUSD) AS GroupEarnedCededPremUSD 
	CAST(SUM(EarnPremUSD) AS DECIMAL(16,2)) AS GroupEarnedPremUSD,
	CAST(SUM(EarnCededPremUSD) AS DECIMAL(16,2)) AS GroupEarnedCededPremUSD 
INTO
	#IBNR_Current_WorkTable_GroupEarnings_Genius_INT
FROM
	IBNR.work.IBNR_Current_WorkTable_Genius_INT  Earn (NOLOCK)
GROUP BY
	ActuarialLob,
	AccidentYear


PRINT 'End Earn summary:' +  CAST(GETDATE() as VARCHAR(100)) 

PRINT 'Start IBNR Calc:' +  CAST(GETDATE() as VARCHAR(100))






UPDATE
	IBNR.work.IBNR_Current_WorkTable_Genius_INT
SET
	GroupTotal_EarnedPremUSD = GroupEarnedPremUSD,
	GroupTotal_EarnedCededPremUSD = GroupEarnedCededPremUSD,
	GrossRatio=CASE WHEN GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupEarnedPremUSD as FLOAT) ELSE 0 END,
	GrossIBNR= (CASE WHEN GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupEarnedPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_GrossIBNR as FLOAT),
	CededRatio=CASE WHEN GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupEarnedCededPremUSD as FLOAT) ELSE 0 END,
	CededIBNR= (CASE WHEN GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupEarnedCededPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_CededIBNR as FLOAT)
FROM
	IBNR.work.IBNR_Current_WorkTable_Genius_INT  T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_Genius_INT  T2
	ON T1.ActuarialLOB=t2.ActuarialLOB AND t1.AccidentYear=t2.AccidentYear

	 

-- OC Calculation
UPDATE
	IBNR.work.IBNR_Current_WorkTable_Genius_INT  
SET
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END,
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END

PRINT 'End IBNR calc:' +  CAST(GETDATE() as VARCHAR(100)) 




-------------------------No Earnings-Start----------------------------

SELECT	ADJ.ActuarialLob,
		ADJ.AccidentYear,
		ADJGrossIBNR = CASE WHEN SUM(ISNULL(GroupEarnedPremUSD,0)) = 0 THEN ADJ.GroupTotal_GrossIBNR ELSE 0 END,
		ADJCededIBNR = CASE WHEN SUM(ISNULL(GroupEarnedCededPremUSD,0)) = 0 THEN ADJ.GroupTotal_CededIBNR ELSE 0 END
INTO	#UseClaims
FROM	#ActuarialIBNR ADJ (NOLOCK)
LEFT JOIN #IBNR_Current_WorkTable_GroupEarnings_Genius_INT  wt (NOLOCK) ON wt.AccidentYear = ADJ.AccidentYear
	AND	wt.ActuarialLOB = ADJ.ActuarialLob collate database_default					
GROUP BY ADJ.ActuarialLob,
		ADJ.AccidentYear,
		ADJ.GroupTotal_GrossIBNR,
		ADJ.GroupTotal_CededIBNR
HAVING  (SUM(ISNULL(GroupEarnedPremUSD,0)) = 0 AND NOT ABS(SUM(ISNULL(ADJ.GroupTotal_GrossIBNR,0))) < 1)
OR		(SUM(ISNULL(GroupEarnedCededPremUSD,0)) = 0 AND NOT ABS(SUM(ISNULL(ADJ.GroupTotal_CededIBNR,0))) < 1)

SELECT				
	ap.POLICY_SOURCE collate database_default as PolicySource,			
	mpd.[PLCY_NBR] collate database_default as PolicyNumber,			
	mpr.[PLCY_NBR]  collate database_default as CededPolicyNumber, 			
	mpd.UW__1 as PolicyYear,			
	ap.ACTUARIAL_LOB collate database_default as ActuarialLOB,			
	PolBranch.INSRD_CD collate database_default  as TransactionInsurerCode,
	PolBranch.BRANCH_CD collate database_default as TransactionBranchCode,			
	CASE 			
		WHEN ap.US_BUSINESS_TYPE='International' THEN 'I'		
		WHEN ap.US_BUSINESS_TYPE IN ('Runoff','Uncoded') THEN 'X'		
		WHEN ap.US_BUSINESS_TYPE='Brokerage' THEN 'B'		
		WHEN ap.US_BUSINESS_TYPE='Specialty' THEN 'S'		
		WHEN ap.US_BUSINESS_TYPE='Reinsurance' THEN 'R'		
		ELSE 'X' END		
	 as Sun_T1_Code,			
	CASE			
		WHEN mpd.[PLCY_NBR]='P000075' THEN 'GEN'		
		WHEN mpd.[PLCY_NBR] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND mpd.PLCY_LOB_CD IN ('RET') THEN 'RET'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND mpd.PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND mpd.PLCY_LOB_CD ='ENER' THEN 'ENER'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND mpd.PLCY_LOB_CD ='TRSM' THEN 'TRSM'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND mpd.PLCY_LOB_CD ='FGP' THEN 'FGP'		
 		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND ap.POLICY_SOURCE='DRAGON' THEN 'GEN'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'		
		ELSE mpd.PLCY_PROD_DEPT_CD 		
	END	collate database_default Sun_T2_Code,		
	YEAR(clm.[ACCIDENT_DATE]) as AccidentYear,			
	[CLM_TXN_ASLOB] TransactionASLOB,			
	NULLIF(mpd.[RISK_LOC_ST_CD], 'Not classified at this level') as StateCode,			
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END  as TransactionICP,			
	LEFT(dc.transactionICPFlag,1) AS TransactionICPFlag,			
	CASE WHEN mpd.[ASSMD_DIRECT_NAME]='Assumed' THEN 'A' 			
	WHEN mpd.[ASSMD_DIRECT_NAME]='Direct' THEN 'D' 			
	WHEN mpd.[ASSMD_DIRECT_NAME] IS NULL THEN '-9999' 			
	ELSE mpd.[ASSMD_DIRECT_NAME] END as AssumedDirectFlag,			
	part.[PART_CD] collate database_default as ParticipantCode,			
	dc.solvency_II_regulatory_key as Sol2Key,			
	ISNULL(mpd.ASSRD_CTRY, 'Uncoded') as AssuredCountry,			
	ISNULL(mpd.RISK_LOC_CTRY_NAME,'Uncoded') as RiskLocationCountry,			
	mpd.PLCY_LOB_CD as TransactionLOB,			
	CASE WHEN SIF_OIF IN ('-9999','Uncoded') THEN NULL ELSE SIF_OIF END  collate database_default as OnShoreFlag,	
	CAST(NULL AS VARCHAR(20)) AS FinProdGroup,			
	CAST(null as DECIMAL(5,4)) as AlaePercentage,			
	CAST(null as DECIMAL(5,4)) as LossPercentage,			
	cur.ORIG_CURR_CD AS OrigCurCode,			
	SUM(ISNULL([CLM_RES_ORIG],0)+ISNULL([CLM_PD_ORIG],0)) as IncurredOrigCur,			
	SUM(ISNULL([CLM_RES_RI_ORIG],0) + ISNULL([CLM_PD_RI_ORIG],0)) as CededIncurredOrigCur,			
	PolBranch.MBU, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes			
	PolBranch.L01, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes			
	PolBranch.L02, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes			
	L03, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes			
	YEAR(clm.[ACCIDENT_DATE]) AS L04,			
	L05,			
	PolBranch.L06,  -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes			
	L07,			
	L08,			
	L09,			
	L10,			
	GD1,			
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
	CAST(0 as FLOAT) as GrossLossRatio,
	CAST(0 as FLOAT) as GrossIbnrOrigCur ,
	CAST(0 as FLOAT) as CededLossRatio,
	CAST(0 as FLOAT) as CededIbnrOrigCur
INTO	#IncurredClaims_Current_WorkTable_Genius_INT
FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM dc (NOLOCK)
JOIN	EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd (NOLOCK) ON mpd.BE_ID = dc.DIRECT_MSTR_PLCY_OID 
JOIN	EDW_PREPROD.dbo.ATT_PLCY_EDW ap (NOLOCK) ON ap.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD 
JOIN	EDW_PREPROD.dbo.MAP_CLM_EDW clm (NOLOCK) ON dc.CLM_SECT_OID = clm.BE_ID
JOIN	#tmpPolicyBranch PolBranch  (NOLOCK) ON mpd.PLCY_NBR = PolBranch.PLCY_NBR COLLATE DATABASE_DEFAULT
JOIN	#UseClaims UseClaims (NOLOCK) ON ap.ACTUARIAL_LOB collate database_default = UseClaims.ActuarialLOB COLLATE DATABASE_DEFAULT
							AND	YEAR(clm.ACCIDENT_DATE) = UseClaims.AccidentYear
JOIN	EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW part (NOLOCK) on part.BE_ID = dc.PART_OID AND part.END_DATE = '9999-12-31'
JOIN	EDW_PREPROD.dbo.MAP_POLICY_RI mpr (NOLOCK) ON dc.CEDED_MSTR_PLCY_OID = mpr.BE_ID
JOIN	EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY cur (NOLOCK) ON cur.BE_ID = dc.ORIG_ORIG_CURR_OID
WHERE 	
	dc.accounting_period_date <= @LastDayPeriod
	AND 	isnull(ap.AwwFlag, 'N') = 'N'
	AND mpd.policy_source<>'PREMIUM'
GROUP BY
	ap.POLICY_SOURCE collate database_default,			
	mpd.[PLCY_NBR] collate database_default,			
	mpr.[PLCY_NBR]  collate database_default, 			
	mpd.UW__1,			
	ap.ACTUARIAL_LOB collate database_default,			
	PolBranch.INSRD_CD collate database_default ,			
	PolBranch.BRANCH_CD collate database_default,			
	CASE 			
		WHEN ap.US_BUSINESS_TYPE='International' THEN 'I'		
		WHEN ap.US_BUSINESS_TYPE IN ('Runoff','Uncoded') THEN 'X'		
		WHEN ap.US_BUSINESS_TYPE='Brokerage' THEN 'B'		
		WHEN ap.US_BUSINESS_TYPE='Specialty' THEN 'S'		
		WHEN ap.US_BUSINESS_TYPE='Reinsurance' THEN 'R'		
		ELSE 'X' END,			
	CASE			
		WHEN mpd.[PLCY_NBR]='P000075' THEN 'GEN'		
		WHEN mpd.[PLCY_NBR] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND mpd.PLCY_LOB_CD IN ('RET') THEN 'RET'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND mpd.PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND mpd.PLCY_LOB_CD ='ENER' THEN 'ENER'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND mpd.PLCY_LOB_CD ='TRSM' THEN 'TRSM'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND mpd.PLCY_LOB_CD ='FGP' THEN 'FGP'		
 		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND ap.POLICY_SOURCE='DRAGON' THEN 'GEN'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'		
		WHEN mpd.PLCY_PROD_DEPT_CD= 'P1' AND ap.ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'		
		ELSE mpd.PLCY_PROD_DEPT_CD 		
	END	collate database_default ,		
	YEAR(clm.[ACCIDENT_DATE]),			
	[CLM_TXN_ASLOB],			
	NULLIF(mpd.[RISK_LOC_ST_CD], 'Not classified at this level'),			
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END,			
	LEFT(dc.transactionICPFlag,1),			
	CASE WHEN mpd.[ASSMD_DIRECT_NAME]='Assumed' THEN 'A' 			
		WHEN mpd.[ASSMD_DIRECT_NAME]='Direct' THEN 'D' 			
		WHEN mpd.[ASSMD_DIRECT_NAME] IS NULL THEN '-9999' 			
		ELSE mpd.[ASSMD_DIRECT_NAME] END,					
	ADJGrossIBNR,						
	ADJCededIBNR,					
	part.[PART_CD] collate database_default,			
	dc.solvency_II_regulatory_key,			
	ISNULL(mpd.ASSRD_CTRY, 'Uncoded'),			
	ISNULL(mpd.RISK_LOC_CTRY_NAME,'Uncoded'),			
	mpd.PLCY_LOB_CD,			
	CASE WHEN SIF_OIF IN ('-9999','Uncoded') THEN NULL ELSE SIF_OIF END  collate database_default,	
	cur.ORIG_CURR_CD,					
	PolBranch.MBU, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes			
	PolBranch.L01, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes			
	PolBranch.L02, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes			
	L03, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes			
	YEAR(clm.[ACCIDENT_DATE]) ,			
	L05,			
	PolBranch.L06,  -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes			
	L07,			
	L08,			
	L09,			
	L10,			
	GD1
HAVING	SUM(ISNULL([CLM_RES_USD],0)+ISNULL([CLM_PD_USD],0)) <> 0
OR		SUM(ISNULL([CLM_RES_RI_USD],0) + ISNULL([CLM_PD_RI_USD],0)) <> 0


SELECT
	ActuarialLob,
	AccidentYear,
	SUM(IncurredUSD) as GroupIncurredUSD,
	SUM(IncurredCededUSD) as GroupIncurredCededUSD
INTO
	#IBNR_Current_WorkTable_GroupClaims_Genius_INT
FROM
	#IncurredClaims_Current_WorkTable_Genius_INT   (NOLOCK)
GROUP BY
	ActuarialLob,
	AccidentYear

UPDATE
	#IncurredClaims_Current_WorkTable_Genius_INT
SET
	GroupTotal_IncurredUSD = GroupIncurredUSD,
	GroupTotal_IncurredCededUSD=GroupIncurredCededUSD
FROM
	#IncurredClaims_Current_WorkTable_Genius_INT T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupClaims_Genius_INT  T2
		ON
		T1.ActuarialLOB=t2.ActuarialLOB
		AND t1.AccidentYear=t2.AccidentYear

UPDATE
	#IncurredClaims_Current_WorkTable_Genius_INT
SET

GrossRatio	= (CASE WHEN GroupTotal_IncurredUSD <> 0 THEN CAST(IncurredUSD as FLOAT)/CAST(GroupTotal_IncurredUSD as FLOAT) ELSE 0 END),
GrossIBNR	= (CASE WHEN GroupTotal_IncurredUSD <> 0 THEN CAST(IncurredUSD as FLOAT)/CAST(GroupTotal_IncurredUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_GrossIBNR as FLOAT),
CededRatio	= (CASE WHEN GroupTotal_IncurredCededUSD <> 0 THEN CAST(IncurredCededUSD as FLOAT)/CAST(GroupTotal_IncurredCededUSD as FLOAT) ELSE 0 END),
CededIBNR	= (CASE WHEN GroupTotal_IncurredCededUSD <> 0 THEN CAST(IncurredCededUSD as FLOAT)/CAST(GroupTotal_IncurredCededUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_CededIBNR as FLOAT)

FROM
	#IncurredClaims_Current_WorkTable_Genius_INT

	 

-- OC Calculation
UPDATE
	#IncurredClaims_Current_WorkTable_Genius_INT
SET
	GrossLossRatio=CASE WHEN IncurredUSD <>0 THEN grossIBNR/IncurredUSD ELSE 0 END,
	CededLossRatio=CASE WHEN IncurredCededUSD<>0 THEN  CededIBNR/IncurredCededUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN IncurredUSD <>0 THEN (GrossIBNR/IncurredUSD) * IncurredOrigCur ELSE 0 END,
	CededIbnrOrigCur=CASE WHEN IncurredCededUSD<>0 THEN (CededIBNR/IncurredCededUSD) * CededIncurredOrigCur ELSE 0 END


	
--IF @ForceRebuild=1 
--BEGIN

IF EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_tmp_ActLOB')
DROP INDEX IDX_tmp_ActLOB ON [work].[IBNR_Current_WorkTable_Genius_INT];

INSERT INTO	WORK.IBNR_Current_WorkTable_Genius_INT
(	SunPeriod,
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
SELECT
	@period,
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
FROM #IncurredClaims_Current_WorkTable_Genius_INT (NOLOCK)

IF NOT EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_tmp_ActLOB')
CREATE NONCLUSTERED COLUMNSTORE INDEX IDX_tmp_ActLOB ON work.IBNR_Current_WorkTable_Genius_INT  (ActuarialLob,AccidentYear)

--END





-------------------------No Earnings-End----------------------------

--- ALAE/LOSS percentages applied
-- Loss Picks for Dragon  

-- Replace the variable @format_period with @period_ITD -- multiple instance  (IBNR Refactor)
--DECLARE @Format_Period VARCHAR(10)=SUBSTRING(@Period,1,4) + '/' + SUBSTRING(@Period,6,2)

SELECT
	LossPickFinProdGroup AS FinProdGroup,
	ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
	ISNULL(LossPickLossPercent,0) AS LossSplit
INTO
	#LossPick_Dragon
FROM
	IBNR.dbo.LossPick (NOLOCK)
WHERE
--  @Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod
	@Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  --   (IBNR Refactor)
	AND LossPickSource='Dragon'

-- US Trade Credit related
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
	IBNR.dbo.LossPick (NOLOCK)
WHERE
--  @Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod
	@Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  -- (IBNR Refactor)
	AND LossPickSource='Genius'



-- Dragon Related ALAE Picks
UPDATE
	IBNR.work.IBNR_Current_WorkTable_Genius_INT  
SET
		LossPercentage=LP.LossSplit,
		AlaePercentage=LP.AlaeSplit,
		GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
		GrossLossIBNR=GrossIBNR * LP.LossSplit,
		CededLOSSIBNR=CededIBNR * LP.LossSplit,
		CededALAEIBNR=CededIBNR * LP.AlaeSplit
FROM
	IBNR.work.IBNR_Current_WorkTable_Genius_INT  Main INNER JOIN
	IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode  INNER JOIN
	#LossPick_Dragon LP ON Main.FinProdGroup=LP.FinProdGroup
WHERE
	MapIns.USA=1



-- US Trade Credit related ALAE picks
-- Genius INT related Loss Picks
UPDATE
	IBNR.work.IBNR_Current_WorkTable_Genius_INT
SET
		LossPercentage=LP.LossSplit,
		AlaePercentage=LP.AlaeSplit,
		GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
		GrossLossIBNR=GrossIBNR * LP.LossSplit,
		CededLOSSIBNR=CededIBNR * LP.LossSplit,
		CededALAEIBNR=CededIBNR * LP.AlaeSplit
FROM
	IBNR.work.IBNR_Current_WorkTable_Genius_INT  Main INNER JOIN
	IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode  INNER JOIN
	#LossPick_GeniusINT LP ON Main.Sun_T2_Code=LP.SunT2Code AND Main.TransactionBranchCode=LP.BranchCode
WHERE
	PolicySource='GENIUS'
	AND MapIns.USA=1


	

--DECLARE @AllocationSourceID TINYINT
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Genius INT'
SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))
SELECT @AllocationSourceID,@AllocationSourceChar

-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
EXEC admin.spCreatPartitionWorkTables 'Genius_INT' -- No spaces allowed, the proc will remove them

-- Swap any existing data from this partition out
DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
DECLARE @create_constraint_sql NVARCHAR(2000)
DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
-- Determine the Partition Key
SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  
	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_Genius_INT_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_Genius_INT_IN
		DROP CONSTRAINT IBNR_History_Swap_Genius_INT_PartitionKey
	END	

SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_Genius_INT_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_Genius_INT_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
EXEC sys.sp_executesql @create_constraint_sql

-- Get the partition number for the current period being processed
SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_Genius_INT_OUT

PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

INSERT INTO
	IBNR.work.IBNR_History_Swap_Genius_INT_IN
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
		FinProdGroupID,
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
		CededIbnrOrigCur,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededAlaeIBNR,
		CededlossIBNR,
		AlaePercentage,
		LossPercentage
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
		MapFinProd.FinProdGroupID,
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
		CededIbnrOrigCur,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededAlaeIBNR,
		CededlossIBNR,
		AlaePercentage,
		LossPercentage
	FROM
		IBNR.work.IBNR_Current_WorkTable_Genius_INT  Main (NOLOCK) INNER JOIN
		IBNR.map.TransactionInsurer Insurer (NOLOCK) ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default   JOIN
		IBNR.map.TransactionBranch Branch (NOLOCK) ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  JOIN
		IBNR.map.ActuarialLob ActLob (NOLOCK) ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default  JOIN
		IBNR.map.PolicySource PS (NOLOCK) ON Main.PolicySource=PS.PolicySource  COLLATE database_default   JOIN
		IBNR.map.SunT1Code SunT1 (NOLOCK) ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default   JOIN
		IBNR.map.SunT2Code SunT2 (NOLOCK) ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default  LEFT  JOIN
		IBNR.map.StateCode MapState (NOLOCK) ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT  JOIN
		IBNR.map.OnShoreFlag MapOnShore (NOLOCK) ON Main.OnShoreFlag=MapOnShore.OnShoreFlag  COLLATE database_default  LEFT  JOIN
		IBNR.map.TransactionASLOB ASLOB (NOLOCK) ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT  JOIN
		IBNR.map.TransactionLOB LOB (NOLOCK) ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT  JOIN
		IBNR.map.CededPolicy MapCedPol (NOLOCK) ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT  JOIN
		IBNR.map.Participant MapPart (NOLOCK) ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT  JOIN
		IBNR.map.Country AsrdCountry (NOLOCK) ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT  JOIN
		IBNR.map.Country RiskCountry (NOLOCK) ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT  JOIN
		IBNR.Map.FinProdGroup MapFinProd (NOLOCK) ON Main.FinProdGroup=MapFinProd.FinProdGroup COLLATE DATABASE_DEFAULT
	WHERE
		GrossIBNR<>0 or CededIBNR<>0 OR GrossIbnrOrigCur<>0 OR CededIbnrOrigCur <>0

--Update Last Build Date for workperiod reload check
UPDATE 
	IBNR.admin.LastBuild 
SET 
	LastBuildDate= GETDATE()
WHERE
	AllocationSourceID=@AllocationSourceID
	and AdhocAllocationFlag = @AdhocAllocationFlag

-- Since the entire partition was switched out it may also include adhoc/non-adhoc.  We need to include any adhoc/non-adhoc allocation
-- data in the flip back in.  ie.  if the current allocation proc run is for Adhoc only if we don't include the existing non-adhoc that was in
-- the history partition table it won't be included in the switch back in of the current IN partition (unless the insert below is processes as well).
 	DECLARE @AdhocAllocationFlag_Inclusion BIT
	SET @AdhocAllocationFlag_Inclusion=CASE WHEN @AdhocAllocationFlag=1 THEN 0 ELSE 1 END 

INSERT INTO
	IBNR.work.IBNR_History_Swap_Genius_INT_IN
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
		FinProdGroupID,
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
		CededIbnrOrigCur,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededAlaeIBNR,
		CededlossIBNR,
		AlaePercentage,
		LossPercentage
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
		FinProdGroupID,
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
		CededIbnrOrigCur,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededAlaeIBNR,
		CededlossIBNR,
		AlaePercentage,
		LossPercentage
	FROM
		work.IBNR_History_Swap_Genius_INT_OUT (NOLOCK)
	WHERE
		AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion

PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

PRINT 'Start Genius INT Partition Switch IN/OUT:' +  CAST(GETDATE() as VARCHAR(100)) 

ALTER TABLE work.IBNR_History_Swap_Genius_INT_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID
PRINT 'END Genius INT Partition Switch IN/OUT:' +  CAST(GETDATE() as VARCHAR(100)) 

-- Empty the swap table to free up space

--	TRUNCATE TABLE work.IBNR_History_Swap_Genius_INT_OUT

-- END GROSS IBNR ALLOCATION
SET NOCOUNT OFF

END

