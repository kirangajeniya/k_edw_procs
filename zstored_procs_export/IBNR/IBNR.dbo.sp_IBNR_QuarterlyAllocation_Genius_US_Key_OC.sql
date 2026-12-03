-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_Genius_US_Key_OC


--sp_IBNR_QuarterlyAllocation_Genius_US_Key_OC '2019003',0

CREATE PROC [dbo].[sp_IBNR_QuarterlyAllocation_Genius_US_Key_OC]
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT=0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_Genius_US_Key_OC
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		07/22/2014	Gray Eastaugh	Initial verstion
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
	******************************************************************************/

BEGIN

SET NOCOUNT ON
-- GROSS IBNR PROCESS
DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)

DECLARE @LastDayPeriod DATETIME		-- THe last day of the YTD period
SET @LastDayPeriod=DATEADD(m,1,CAST((RIGHT(@Period,2) + '/01/' + LEFT(@Period,4)) as DATETIME))-1


-- Determine the Act Lobs that are relevant for this allocation
SELECT 
	Adj_Qtr_Reserve_Group as ActuarialLob,
	Adj_Qtr_Accident_Year as AccidentYear,
	Adj_Qtr_Gross_IBNR as GroupTotal_GrossIBNR,
	Adj_Qtr_Ceded_IBNR as GroupTotal_CededIBNR
INTO 
	#ActuarialIBNR
FROM
	IBNR.dbo.Adjustments_Qtr 
WHERE
	PolicySource='GENIUS' and Region='USA'
	AND Adj_Qtr_Period=@Period_ITD
	AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag



-------------------------------------------------------------
--- BEGIN Addition for Bermuda to remove problem policies
-------------------------------------------------------------
	SELECT DISTINCT 
		T1.PLCY_NBR collate DATABASE_DEFAULT AS PLCY_NBR, 
		T1.BRANCH_CD  collate database_default BRANCH_CD, 
		T1.INSRD_CD  collate database_default INSRD_CD,
		ISNULL(T2.SIF_OIF,'') collate database_default as OnShoreFlag,
		D6.L6 collate DATABASE_DEFAULT  AS L06,
		L1_Lookup.L1 collate DATABASE_DEFAULT AS L01,
		L1_Lookup.MBU collate DATABASE_DEFAULT AS MBU,
		L2_Lookup.L2 collate DATABASE_DEFAULT AS L02
	INTO 
		#tmpPolicyBranch  
	FROM 
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT T1 INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_EDW T2 
			ON T1.PLCY_NBR=T2.PLCY_NBR INNER JOIN
		#ActuarialIBNR ActIBNR 
			ON T2.ACTUARIAL_LOB=ActIBNR.ActuarialLob collate database_default  INNER JOIN
		DM_DataStandard.dbo.DirectL6Mapping D6 ON T1.BRANCH_CD= D6.branchcode COLLATE database_default  OUTER APPLY
		(SELECT L1,MBU FROM EDW_PREPROD.dbo.GET_DirectL1Mapping (T1.INSRD_CD,T1.BRANCH_CD ,T1.RISK_LOC_CTRY_CD)) L1_Lookup   OUTER APPLY
		(SELECT L2 FROM EDW_PREPROD.dbo.GET_DirectL2Mapping (BRANCH_CD,T2.AwwFlag,ASSMD_DIRECT_CD,T1.PLCY_PROD_DEPT_CD)) L2_Lookup
	WHERE 
		T1.BRCH_GRP_NAME='Bermuda'

-------------------------------------------------------------
--- END Addition for Bermuda to remove problem policies
-------------------------------------------------------------

-- Check to see if the work.EarnedPremiumSummary needs to be rebuilt
	DECLARE @PeriodInt INT = CAST(@Period AS INT)
	EXEC IBNR.admin.spBuildEarnedSummary @PeriodINT


PRINT 'Start Earn:' +  CAST(GETDATE() as VARCHAR(100)) 

-- Create detailed allocation table - based on Policy Source and Allocation Type
SELECT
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
INTO
	#IBNR_Current_WorkTable_Genius_US
FROM  
	IBNR.work.EarnedPremiumSummary Earn INNER JOIN
	#ActuarialIBNR ActIBNR 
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



-------------------------------------------------------------
--- BEGIN Addition for Bermuda to remove problem policies
-------------------------------------------------------------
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
	#IBNR_Current_WorkTable_Genius_US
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
	
SELECT
	PolicyNumber,AccidentYear
INTO
	#tmpPolicyExclusions
FROM	
	#tmpPOL 
GROUP BY
	PolicyNumber,AccidentYear
HAVING
	COUNT(0)>1
-- END OF Policy Exclusions

DELETE 	#IBNR_Current_WorkTable_Genius_US WHERE PolicyNumber IN (SELECT PolicyNumber FROM #tmpPolicyExclusions)

-- Added at 2015/06 allocation due to weird codings of these policies between earnings and policy table - excluding until they can be sorted out in EDW
DELETE #IBNR_Current_WorkTable_Genius_US WHERE PolicyNumber IN ('P001016','P001207','P000277','P001094','P000332','P001154','P000445','P001233','P001270','P001083','P000409',
'P000289','P001011','P001254','P000398','P000075','P000268','P001009','P001687/001','P001686/001','P001819/001','P000190','P000157','P000162','P000184','P000143','P000567','P000151',
'P000732','P000161','P000122','P000217','P000621/002','P005086/002','P007382/001','P000681/008')

-------------------------------------------------------------
--- END Addition for Bermuda to remove problem policies
-------------------------------------------------------------

-------------------------------------------------------------
--- Ceded allocation exclusions
-------------------------------------------------------------

UPDATE 
	#IBNR_Current_WorkTable_Genius_US 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	#IBNR_Current_WorkTable_Genius_US Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode
WHERE
	CedEx.AllocationSource LIKE '%Genius US%'			



	-- Allocation Exclusions 
	DECLARE @AllocationExclusionSQL NVARCHAR(3000)=''
	DECLARE @RowID INT =0
	SELECT * INTO #tmpAllocExclusions FROM IBNR.admin.AllocationExclusions WHERE AllocationSource='Genius US'

	WHILE EXISTS (SELECT * FROM #tmpAllocExclusions)
		BEGIN
			SELECT TOP 1 @AllocationExclusionSQL=ExclusionClause, @RowID=AllocationExclusionID FROM #tmpAllocExclusions
			EXEC sp_executesql @AllocationExclusionSQL
			DELETE #tmpAllocExclusions where AllocationExclusionID=@RowID
		END


-- END Ceded allocation Exclusions


--------------------------------------------------------------
-- FIX L03 codes for Property that had the T2 remapped
--------------------------------------------------------------

UPDATE
	#IBNR_Current_WorkTable_Genius_US
SET	
	L03=L3_Lookup.L3
FROM #IBNR_Current_WorkTable_Genius_US Main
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
	#IBNR_Current_WorkTable_Genius_US Earn 
GROUP BY
	ActuarialLob,
	AccidentYear

UPDATE 
	#IBNR_Current_WorkTable_Genius_US
SET
	GroupTotal_EarnedPremUSD = GroupEarnedPremUSD,
	GroupTotal_EarnedCededPremUSD = GroupEarnedCededPremUSD ,
	GrossRatio=CASE WHEN GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupEarnedPremUSD as FLOAT) ELSE 0 END,
	GrossIBNR= (CASE WHEN GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupEarnedPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_GrossIBNR as FLOAT),
	CededRatio=CASE WHEN GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupEarnedCededPremUSD as FLOAT) ELSE 0 END,
	CededIBNR= (CASE WHEN GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupEarnedCededPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_CededIBNR as FLOAT)
FROM
	#IBNR_Current_WorkTable_Genius_US T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_Genius_US  T2 
	ON T1.ActuarialLOB=t2.ActuarialLOB AND t1.AccidentYear=t2.AccidentYear

-- OC Calculation
UPDATE 
	#IBNR_Current_WorkTable_Genius_US 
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

DECLARE @Format_Period VARCHAR(10)=SUBSTRING(@Period,1,4) + '/' + SUBSTRING(@Period,6,2)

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
		@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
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
		IBNR.dbo.LossPick 
	WHERE 
		@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource IN ('CANADA','OVERRIDE','POLICY')


		-- Genius US related Loss/ALAE Picks
	UPDATE 
		#IBNR_Current_WorkTable_Genius_US 
	SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
	FROM
		#IBNR_Current_WorkTable_Genius_US Main INNER JOIN
		IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode  INNER JOIN
		#LossPick_GeniusUS LP ON Main.Sun_T1_Code=LP.SunT1Code AND Main.Sun_T2_Code=LP.SunT2Code
	WHERE
		MapIns.USA=1

-- Override actuarial lob loss picks
	UPDATE 
		#IBNR_Current_WorkTable_Genius_US 
	SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
	FROM
		#IBNR_Current_WorkTable_Genius_US Main INNER JOIN
		IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode  INNER JOIN
		#LossPick_ActLob LP ON Main.ActuarialLob=LP.ActuarialLob
	WHERE
		MapIns.USA=1

	-- Override policy loss picks
	UPDATE 
		#IBNR_Current_WorkTable_Genius_US 
	SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
	FROM
		#IBNR_Current_WorkTable_Genius_US Main INNER JOIN
		IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode  INNER JOIN
		#LossPick_ActLob LP ON Main.PolicyNumber=LP.PolicyNumber
	WHERE
		MapIns.USA=1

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

DECLARE @AllocationSourceID TINYINT
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Genius US'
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
		GrossIBNR<>0 or CededIBNR<>0 OR GrossIBNROrigCur<>0 OR CededIBNROrigCur<>0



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
			work.IBNR_History_Swap_GeniusUS_OUT 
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

