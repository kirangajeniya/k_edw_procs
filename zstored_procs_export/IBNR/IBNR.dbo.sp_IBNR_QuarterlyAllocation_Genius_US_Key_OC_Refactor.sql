-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_Genius_US_Key_OC_Refactor




CREATE PROCEDURE [dbo].[sp_IBNR_QuarterlyAllocation_Genius_US_Key_OC_Refactor]
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT=0
AS 

/*****************************************************************************
**		Name:	dbo.sp_IBNR_QuarterlyAllocation_Genius_US_Key_OC_Refactor
**
**		Date:		Author:			Description:
**		----------	------------	---------------------------------------
**		07/22/2014	Gray Eastaugh	Initial version
		09/18/2014	Gray Eastaugh	Changes to incorporate Bermuda retrocession
		11/14/2014	Gray Eastaugh	Changes to include ALAE/LOSS data for reporting needs
		11/14/2014	Gray Eastaugh	Changes to include option for Adhoc Allocation
		04/27/2015  Gray Eastaugh	Changes to use Key detail table for performance improvement
		06/15/2015	Gray Eastaugh	Update to use partition switching
		10/14/2015	Gray Eastaugh	Update to include GL6 fields and original currency
		01/11/2016	Gray Eastaugh	Update to remap L1, L03, L06 for Genius INT Policy Insured, T2, etc.
		03/14/2016	Gray Eastaugh	Update to exclude Ceded Policy/Participants from Ceded IBNR allocation (As per Allan)
		07/18/2016	Gray Eastaugh	Update to resolve period issue for ALAE loss pick selection
		10/11/2016	Gray Eastaugh	Update to only include PRM TransactionRevCD from earnings
		2018-12-24	Gray Eastaugh	Update to use EarnedPremium staging table and update to allow allocation exclusions
		2024-10-05  Infosys         Modified the SP to optimize the execution time
******************************************************************************/

BEGIN

SET NOCOUNT ON
---Refreshing the views (IBNR Refactor)
---Added the views to avoid fetching data at run time  (IBNR Refactor)
EXEC sys.sp_refreshview 'dbo.VW_IBNR_Actuarial_US_KEY';
EXEC sys.sp_refreshview 'dbo.VW_IBNR_Policy_Branch_US_KEY';

-- GROSS IBNR PROCESS
DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)

DECLARE @LastDayPeriod DATETIME		-- THe last day of the YTD period
SET @LastDayPeriod=DATEADD(m,1,CAST((RIGHT(@Period,2) + '/01/' + LEFT(@Period,4)) as DATETIME))-1

-- Determine the Act Lobs that are relevant for this allocation

SELECT
	ActuarialLob,
	AccidentYear,
	GroupTotal_GrossIBNR,
	GroupTotal_CededIBNR
INTO
	#ActuarialIBNR
FROM
	IBNR.dbo.VW_IBNR_Actuarial_US_KEY  (NOLOCK) --1st View (IBNR Refactor)
WHERE
	Adj_Qtr_Period=@Period_ITD
	AND ISNULL(AdhocAllocationFlag,0)= @AdhocAllocationFlag

--- BEGIN Addition for Bermuda to remove problem policies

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
	#ActuarialIBNR ActIBNR   (NOLOCK) INNER JOIN
	IBNR.dbo.VW_IBNR_Policy_Branch_US_KEY T2  (NOLOCK) --2nd View (IBNR Refactor)
ON T2.ACTUARIAL_LOB=ActIBNR.ActuarialLob collate database_default  

--- END Addition for Bermuda to remove problem policies

-- Check to see if the work.EarnedPremiumSummary needs to be rebuilt
	DECLARE @PeriodInt INT = CAST(@Period AS INT)
	EXEC IBNR.admin.spBuildEarnedSummary @PeriodINT
   
PRINT 'Start Earn:' +  CAST(GETDATE() as VARCHAR(100))
-- Create detailed allocation table - based on Policy Source and Allocation Type

--determine if worktable requires reload
DECLARE @AllocationSourceID TINYINT 
DECLARE @LastBuildIBNR SMALLDATETIME
DECLARE @LastBuildEDW SMALLDATETIME	
DECLARE @ForceRebuild SMALLINT

SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Genius US'
SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild WHERE AllocationSourceID=@AllocationSourceID and AdhocAllocationFlag = @AdhocAllocationFlag
SELECT TOP 1 @LastBuildEDW = ISNULL(process_end_datetime,'1987-10-08') FROM ETL.dbo.etl_controller WITH (NOLOCK) WHERE group_name='earnings' AND (is_active=1 OR active='Y') ORDER BY group_sequence_number DESC,process_sequence_number desc

SET @ForceRebuild=	CASE WHEN @LastBuildEDW < @LastBuildIBNR THEN 0 
						 ELSE 1
					END

IF @ForceRebuild=1 
BEGIN
	TRUNCATE TABLE IBNR.WORK.IBNR_Current_WorkTable_Genius_US ;

	INSERT INTO IBNR.WORK.IBNR_Current_WorkTable_Genius_US 
	Select
	@Period as SunPeriod,
	Earn.PolicySource,
	Earn.PolicyNumber,
	Earn.CededPolicyNumber,
	Earn.PolicyYear,
	Earn.ActuarialLOB  as ActuarialLOB,
	COALESCE(PolBranch.INSRD_CD ,Earn.TransactionInsurerCode) AS  TransactionInsurerCode,
	COALESCE(PolBranch.BRANCH_CD ,Earn.TransactionBranchCode) as TransactionBranchCode,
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
	SUM(Earn.EarnCededPremUSD)  as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(ActIBNR.GroupTotal_CededIBNR as FLOAT) as GroupTotal_CededIBNR,	
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as CededIBNR,
	Earn.ParticipantCode,
	Earn.Sol2Key,
	Earn.AssuredCountry,
	Earn.RiskLocationCountry,
	Earn.TransactionLob,	
	PolBranch.OnShoreFlag,
	CAST(null as DECIMAL(5,4)) as AlaePercentage,
	CAST(null as DECIMAL(5,4)) as LossPercentage,
	CAST(null as MONEY) as GrossLossIBNR,
	CAST(null as MONEY) as GrossAlaeIBNR,
	CAST(null as MONEY) as CededLossIBNR,
	CAST(null as MONEY) as CededAlaeIBNR,
	Earn.OrigCurCode,
	SUM(Earn.EarnPremOrigCur) AS EarnPremOrigCur,
	SUM(Earn.EarnCededPremOrigCur) AS EarnCededPremOrigCur,
	COALESCE(PolBranch.MBU,Earn.MBU) AS MBU,
	COALESCE(PolBranch.L01,Earn.L01) AS L01,
	COALESCE(PolBranch.L02,Earn.L02) AS L02,
	L03,
	Earn.AccidentYear AS L04,
	L05,
	COALESCE(PolBranch.L06,Earn.L06) AS L06, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L07,
	L08,
	L09,
	L10,
	GD1,
	CAST(0 as FLOAT) as GrossLossRatio,
	CAST(0 as FLOAT) as GrossIbnrOrigCur ,
	CAST(0 as FLOAT) as CededLossRatio,
	CAST(0 as FLOAT) as CededIbnrOrigCur
--INTO
--	#IBNR_Current_WorkTable_Genius_US  
FROM  
	IBNR.work.EarnedPremiumSummary Earn  (NOLOCK) INNER JOIN
	#ActuarialIBNR ActIBNR  (NOLOCK)
		ON Earn.ActuarialLob=ActIBNR.ActuarialLob
		AND Earn.AccidentYear=ActIBNR.AccidentYear LEFT OUTER JOIN
	#tmpPolicyBranch PolBranch ON Earn.PolicyNumber=PolBranch.PLCY_NBR
GROUP BY
	Earn.PolicySource,
	Earn.PolicyNumber,
	Earn.CededPolicyNumber,
	Earn.PolicyYear,
	Earn.ActuarialLOB,
	COALESCE(PolBranch.INSRD_CD ,Earn.TransactionInsurerCode),
	COALESCE(PolBranch.BRANCH_CD,Earn.TransactionBranchCode ),
	Earn.Sun_T1_Code,
	Earn.Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	Earn.TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag,
	CAST(ActIBNR.GroupTotal_GrossIBNR as FLOAT),
	CAST(ActIBNR.GroupTotal_CededIBNR AS FLOAT),	
	Earn.ParticipantCode,
	Earn.Sol2Key,
	Earn.AssuredCountry,
	Earn.RiskLocationCountry,
	Earn.TransactionLob,	
	PolBranch.OnShoreFlag,
	Earn.OrigCurCode,
	COALESCE(PolBranch.MBU,Earn.MBU),
	COALESCE(PolBranch.L01,Earn.L01),
	COALESCE(PolBranch.L02,Earn.L02),
	L03,
	Earn.AccidentYear,
	L05,
	COALESCE(PolBranch.L06,Earn.L06),
	L07,
	L08,
	L09,
	L10,
	GD1
HAVING
	(SUM(Earn.EarnPremUSD) <>0	OR SUM(Earn.EarnCededPremUSD)<>0)

PRINT 'End Earn:' +  CAST(GETDATE() as VARCHAR(100)) 

--- BEGIN Addition for Bermuda to remove problem policies

-- Exlcude Policies that change companies as this causes
-- issues with the policy level allocation process
-- when calculation quarterly changes due to the transactional nature of the
SELECT
	PolicyNumber,
	TransactionInsurerCode,
	TransactionBranchCode,
	Sun_t2_Code,
	AccidentYear,
	SUM(EarnPremUSD) as EP,
	SUM(EarnCededPremUSD) as CEP
INTO
	#tmpPOL
FROM
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US  (NOLOCK)
WHERE
	TransactionBranchCode IN ('BERMUDA','BDA')
group by
	PolicyNumber,
	TransactionInsurerCode,
	TransactionBranchCode,
	Sun_t2_Code,
	AccidentYear
HAVING
	(SUM(EarnPremUSD) <>0 OR	SUM(EarnCededPremUSD)<>0) 

;WITH CTE_tmpPolicyExclusions AS ( --replaced #tmpPolicyExclusions with CTE (IBNR Refactor)
SELECT
	PolicyNumber,AccidentYear
--INTO
--	#tmpPolicyExclusions
FROM	
	#tmpPOL
GROUP BY
	PolicyNumber,AccidentYear
HAVING
	COUNT(0)>1)
-- END OF Policy Exclusions

--DELETE 	#IBNR_Current_WorkTable_Genius_US WHERE PolicyNumber IN (SELECT PolicyNumber FROM #tmpPolicyExclusions) (IBNR Refactor)
DELETE 	IBNR.WORK.IBNR_Current_WorkTable_Genius_US WHERE PolicyNumber IN (SELECT PolicyNumber FROM CTE_tmpPolicyExclusions)

-- Added at 2015/06 allocation due to weird codings of these policies between earnings and policy table - excluding until they can be sorted out in EDW
DELETE IBNR.WORK.IBNR_Current_WorkTable_Genius_US WHERE PolicyNumber IN ('P001016','P001207','P000277','P001094','P000332','P001154','P000445','P001233','P001270','P001083','P000409',
'P000289','P001011','P001254','P000398','P000075','P000268','P001009','P001687/001','P001686/001','P001819/001','P000190','P000157','P000162','P000184','P000143','P000567','P000151',
'P000732','P000161','P000122','P000217','P000621/002','P005086/002','P007382/001','P000681/008')

--- END Addition for Bermuda to remove problem policies

END

	-- Added logic to check if IBNR_Current_WorkTable_Genius_US contain current quarter data then update the actuarial gross IBNR and ceded IBNR (IBNR Refactor)
ELSE IF @ForceRebuild=0
	BEGIN

		UPDATE WK
		SET WK.GroupTotal_GrossIBNR= ACT.GroupTotal_GrossIBNR, WK.GroupTotal_CededIBNR= ACT.GroupTotal_CededIBNR
		FROM IBNR.WORK.IBNR_Current_WorkTable_Genius_US WK
		INNER JOIN #ActuarialIBNR ACT
		ON WK.ActuarialLOB= ACT.ActuarialLob
		AND WK.AccidentYear= ACT.AccidentYear
		AND WK.GroupTotal_GrossIBNR <> ACT.GroupTotal_GrossIBNR 
		AND WK.GroupTotal_CededIBNR <> ACT.GroupTotal_CededIBNR

	END


--- Ceded allocation exclusions

UPDATE
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US Main   INNER JOIN
	IBNR.admin.CededIbnrAllocationExclusion CedEx  	ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode
WHERE
	CedEx.AllocationSource LIKE '%Genius US%'			

-- Allocation Exclusions
DECLARE @AllocationExclusionSQL NVARCHAR(3000)=''
DECLARE @RowID INT =0
SELECT * INTO #tmpAllocExclusions FROM IBNR.admin.AllocationExclusions_rf  (NOLOCK) WHERE AllocationSource='Genius US'

WHILE EXISTS (SELECT * FROM #tmpAllocExclusions)
	BEGIN
		SELECT TOP 1 @AllocationExclusionSQL=ExclusionClause, @RowID=AllocationExclusionID FROM #tmpAllocExclusions (NOLOCK)
		EXEC sp_executesql @AllocationExclusionSQL
		DELETE #tmpAllocExclusions where AllocationExclusionID=@RowID
	END

-- END Ceded allocation Exclusions

-- FIX L03 codes for Property that had the T2 remapped

UPDATE
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US 
SET	
	L03=L3_Lookup.L3
FROM IBNR.WORK.IBNR_Current_WorkTable_Genius_US Main
OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping ('P1',Main.Sun_T2_Code,Main.TransactionInsurerCode,Main.TransactionBranchCode,Main.Sun_T1_Code)) L3_Lookup
WHERE
	Main.L03<>L3_Lookup.L3 COLLATE database_default
	AND Main.Sun_T2_Code IN ('GEN','ENER','INT','FGP')

SELECT
	ActuarialLob,
	AccidentYear,
	CAST(SUM(EarnPremUSD) as FLOAT) as GroupEarnedPremUSD,
	CAST(SUM(EarnCededPremUSD) as FLOAT) as GroupEarnedCededPremUSD
INTO
	#IBNR_Current_WorkTable_GroupEarnings_Genius_US
FROM
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US Earn   (NOLOCK)
GROUP BY
	ActuarialLob,
	AccidentYear

UPDATE
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US 
SET
	GroupTotal_EarnedPremUSD = GroupEarnedPremUSD,
	GroupTotal_EarnedCededPremUSD = GroupEarnedCededPremUSD ,
	GrossRatio=CASE WHEN GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupEarnedPremUSD as FLOAT) ELSE 0 END,
	GrossIBNR= (CASE WHEN GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupEarnedPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_GrossIBNR as FLOAT),
	CededRatio=CASE WHEN GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupEarnedCededPremUSD as FLOAT) ELSE 0 END,
	CededIBNR= (CASE WHEN GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupEarnedCededPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_CededIBNR as FLOAT)
FROM
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_Genius_US  T2
	ON T1.ActuarialLOB=t2.ActuarialLOB AND t1.AccidentYear=t2.AccidentYear

-- OC Calculation
UPDATE
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US 
SET
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END,
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END

-- ALAE/LOSS UPDATE FOR US Stat Reporting Fields	
-- Loss Picks for Genius US
PRINT 'Start IBNR/Loss/ALAE:' +  CAST(GETDATE() as VARCHAR(100))
/*
UPDATE
	#IBNR_Current_WorkTable_Genius_US
SET
		LossPercentage=Lookup_Alae.LossPercent,
		AlaePercentage=Lookup_Alae.AlaePercent,
		GrossAlaeIBNR=GrossIBNR * Lookup_Alae.AlaePercent,
		GrossLossIBNR=GrossIBNR * Lookup_Alae.LossPercent,
		CededLOSSIBNR=CededIBNR * Lookup_Alae.LossPercent,
		CededALAEIBNR=CededIBNR * Lookup_Alae.AlaePercent
FROM
	#IBNR_Current_WorkTable_Genius_US Main INNER JOIN
	IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode  OUTER APPLY
	(SELECT * FROM IBNR.dbo.GetLossAlaePick('Genius US',@Period ,'GENIUS', NULL, Sun_T1_Code, Sun_T2_Code,ActuarialLob)) Lookup_Alae   
WHERE
	MapIns.USA=1
*/

--DECLARE @Format_Period VARCHAR(10)=SUBSTRING(@Period,1,4) + '/' + SUBSTRING(@Period,6,2)
--Replaced @Format_Period with @Period_ITD which was declared initially in the SP (IBNR Refactor)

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
	IBNR.dbo.LossPick  (NOLOCK)
WHERE
	@Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
	AND LossPickSource='Genius US'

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
	IBNR.dbo.LossPick  (NOLOCK)
WHERE
	@Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
	AND LossPickSource IN ('CANADA','OVERRIDE','POLICY')

-- Genius US related Loss/ALAE Picks

UPDATE
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US 
SET
		LossPercentage=LP.LossSplit,
		AlaePercentage=LP.AlaeSplit,
		GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
		GrossLossIBNR=GrossIBNR * LP.LossSplit,
		CededLOSSIBNR=CededIBNR * LP.LossSplit,
		CededALAEIBNR=CededIBNR * LP.AlaeSplit
FROM
IBNR.WORK.IBNR_Current_WorkTable_Genius_US Main INNER JOIN
	IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode AND MapIns.USA=1 INNER JOIN
	#LossPick_GeniusUS LP ON Main.Sun_T1_Code=LP.SunT1Code AND Main.Sun_T2_Code=LP.SunT2Code
--- Removed the where clause and added with join conditions  (IBNR Refactor)
--WHERE
--	MapIns.USA=1

-- Override actuarial lob loss picks
	UPDATE
		IBNR.WORK.IBNR_Current_WorkTable_Genius_US 
	SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
	FROM
		IBNR.WORK.IBNR_Current_WorkTable_Genius_US Main INNER JOIN
		IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode and MapIns.USA=1 INNER JOIN
		#LossPick_ActLob LP ON Main.ActuarialLob=LP.ActuarialLob
		--Removed Where Clause and included in the join condition (IBNR Refactor)
	--WHERE		
	--MapIns.USA=1

-- Override policy loss picks
UPDATE
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US
SET
		LossPercentage=LP.LossSplit,
		AlaePercentage=LP.AlaeSplit,
		GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
		GrossLossIBNR=GrossIBNR * LP.LossSplit,
		CededLOSSIBNR=CededIBNR * LP.LossSplit,
		CededALAEIBNR=CededIBNR * LP.AlaeSplit
FROM
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US Main INNER JOIN
	IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode and MapIns.USA=1  INNER JOIN
	#LossPick_ActLob LP ON Main.PolicyNumber=LP.PolicyNumber
	--Removed Where Clause and included in the join condition (IBNR Refactor)
--WHERE		
--MapIns.USA=1

/*	UPDATE
		#IBNR_Current_WorkTable_Genius_US
	SET
		LossPercentage=T2.LossPickLossPercent,
		AlaePercentage=T2.LossPickALAEPercent,
		GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
		GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
		CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
		CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
	FROM
		#IBNR_Current_WorkTable_Genius_US T1 INNER JOIN
		IBNR.map.TransactionInsurer MapInsurer
			ON T1.TransactionInsurerCode=MapInsurer.TransactionInsurerCode INNER JOIN
		IBNR.dbo.LossPick T2 ON
			T1.Sun_T1_Code=T2.LossPickT1Code collate database_default AND
			T1.Sun_T2_code=T2.LossPickT2Code collate database_default
	WHERE
		T1.Policysource='GENIUS' AND
		LossPickSource='GENIUS US'
		AND T2.LossPickEndPeriod='9999/12'
		AND MapInsurer.USA=1

-- Override specfic loss picks
UPDATE
	#IBNR_Current_WorkTable_Genius_US
SET
	LossPercentage=T2.LossPickLossPercent,
	AlaePercentage=T2.LossPickALAEPercent,
	GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
	GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
	CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
	CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
FROM
	#IBNR_Current_WorkTable_Genius_US T1 INNER JOIN
	IBNR.dbo.LossPick T2 ON
		T1.ActuarialLOB=T2.ActuarialLOB
WHERE
	LossPickSource in ('OVERRIDE')
	AND T2.LossPickEndPeriod='9999/12'
*/

PRINT 'END IBNR/Loss/ALAE:' +  CAST(GETDATE() as VARCHAR(100)) 

--DECLARE @AllocationSourceID TINYINT
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource   (NOLOCK) WHERE AllocationSource='Genius US'
SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))
SELECT @AllocationSourceID,@AllocationSourceChar

-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
EXEC admin.spCreatPartitionWorkTables 'GeniusUS' -- No spaces allowed, the proc will remove them

-- Swap any existing data from this partition out
DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
DECLARE @create_constraint_sql NVARCHAR(2000)
DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
-- Determine the Partition Key
SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  
	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_GeniusUS_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_GeniusUS_IN
		DROP CONSTRAINT IBNR_History_Swap_GeniusUS_PartitionKey
	END	

SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_GeniusUS_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_GeniusUS_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
EXEC sys.sp_executesql @create_constraint_sql

-- Get the partition number for the current period being processed
SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_GeniusUS_OUT

PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

INSERT INTO
	IBNR.work.IBNR_History_Swap_GeniusUS_IN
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
		LossPercentage,
		AlaePercentage,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededLOSSIBNR,
		CededALAEIBNR,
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
		LossPercentage,
		AlaePercentage,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededLOSSIBNR,
		CededALAEIBNR,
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
		Work.IBNR_Current_WorkTable_Genius_US Main (NOLOCK) LEFT OUTER JOIN
		IBNR.map.CededPolicy MapCedPol (NOLOCK) ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Participant MapPart (NOLOCK) ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry (NOLOCK) ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country RiskCountry (NOLOCK) ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionInsurer Insurer (NOLOCK) ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionBranch Branch (NOLOCK) ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionASLOB ASLOB (NOLOCK) ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionLOB LOB (NOLOCK) ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.ActuarialLob ActLob (NOLOCK) ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.StateCode MapState (NOLOCK) ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.OnShoreFlag MapOnShore (NOLOCK) ON Main.StateCode=MapOnShore.OnShoreFlag  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.PolicySource PS  (NOLOCK) ON Main.PolicySource=PS.PolicySource  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.SunT1Code SunT1 (NOLOCK) ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.SunT2Code SunT2 (NOLOCK) ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default  
	WHERE
		GrossIBNR<>0 or CededIBNR<>0 OR GrossIBNROrigCur<>0 OR CededIBNROrigCur<>0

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
	IBNR.work.IBNR_History_Swap_GeniusUS_IN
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
		LossPercentage,
		AlaePercentage,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededLOSSIBNR,
		CededALAEIBNR,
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
		LossPercentage,
		AlaePercentage,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededLOSSIBNR,
		CededALAEIBNR,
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
		work.IBNR_History_Swap_GeniusUS_OUT (NOLOCK)
	WHERE
		AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion

PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

PRINT 'Start Genius INT Partition Switch IN/OUT:' +  CAST(GETDATE() as VARCHAR(100)) 

ALTER TABLE work.IBNR_History_Swap_GeniusUS_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID
PRINT 'END Genius INT Partition Switch IN/OUT:' +  CAST(GETDATE() as VARCHAR(100)) 

-- Empty the swap table to free up space

--	TRUNCATE TABLE work.IBNR_History_Swap_GeniusUS_OUT

/*

INSERT INTO
	IBNR.dbo.IBNR_History_Direct_Detail_Key
	(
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
		LossPercentage,
		AlaePercentage,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededLOSSIBNR,
		CededALAEIBNR
	)
	SELECT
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
		AccidentQuarter,
		AccidentMonth,
		PolicyQuarter,
		PolicyMonth,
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
		LossPercentage,
		AlaePercentage,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededLOSSIBNR,
		CededALAEIBNR
	FROM
		#IBNR_Current_WorkTable_Genius_US Main LEFT OUTER JOIN
		IBNR.map.CededPolicy MapCedPol ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Participant MapPart ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country RiskCountry ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionInsurer Insurer ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionBranch Branch ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionASLOB ASLOB ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionLOB LOB ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.ActuarialLob ActLob ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.StateCode MapState ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.OnShoreFlag MapOnShore ON Main.StateCode=MapOnShore.OnShoreFlag  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.PolicySource PS ON Main.PolicySource=PS.PolicySource  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.SunT1Code SunT1 ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.SunT2Code SunT2 ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default  
	WHERE
		GrossIBNR<>0 or CededIBNR<>0
*/

PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

-- END GROSS IBNR ALLOCATION
SET NOCOUNT OFF

END

