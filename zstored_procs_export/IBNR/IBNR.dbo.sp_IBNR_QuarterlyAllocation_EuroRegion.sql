-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_EuroRegion


-- sp_IBNR_QuarterlyAllocation_EuroRegion '2018006',0

CREATE PROC [dbo].[sp_IBNR_QuarterlyAllocation_EuroRegion]
	@Period VARCHAR(10), @AdhocAllocationFlag SMALLINT=0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_EuroRegion
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2018-05-01	Gray Eastaugh	Initial verstion
	******************************************************************************/

BEGIN
SET NOCOUNT ON

-- GROSS IBNR PROCESS
DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)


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
	Region='Euro'
	AND Adj_Qtr_Period=@Period_ITD
	AND (Adj_Qtr_Gross_IBNR<>0 OR Adj_Qtr_Ceded_IBNR<>0)
	AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag



	CREATE INDEX idxTempPolBranch ON #ActuarialIBNR (ActuarialLob,AccidentYear)

PRINT 'Start Main Earn:' +  CAST(GETDATE() as VARCHAR(100)) 

-- Create detailed allocation table - based on Policy Source and Allocation Type
SELECT
	@Period as SunPeriod,
	@Period_ITD as Period,	
	Earn.PolicySource,
	[Policy Number] as PolicyNumber,
	Earn.CededPolicyNumber,
	YEAR(EARN.[Inception Date]) as PolicyYear,
	ActIBNR.ActuarialLOB collate database_default   as ActuarialLOB,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	'I'  as Sun_T1_Code,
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
	END	collate database_default Sun_T2_Code,
	YEAR(Earn.[Accounting Period Date]) as AccidentYear,
	Earn.TransactionASLOB,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END as StateCode,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END as TransactionICP,
	LEFT(EARN.transactionICPFlag,1) AS transactionICPFlag,
	CASE 
		WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
		WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
		WHEN Earn.AssumedDirectFlag IS NULL THEN '' 
	ELSE Earn.AssumedDirectFlag 
	END as AssumedDirectFlag,
 	SUM([Earned Premium (USD)]) as EarnPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(ActIBNR.GroupTotal_GrossIBNR as FLOAT) as GroupTotal_GrossIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as GrossIBNR ,
	SUM([Earned Ceded Premium (USD)]) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(ActIBNR.GroupTotal_CededIBNR as FLOAT) as GroupTotal_CededIBNR,	
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as CededIBNR,
	[Participant Code] as ParticipantCode,
	EARN.solvency_II_regulatory_key as Sol2Key,
	ISNULL([Assured Country], '') as AssuredCountry,
	ISNULL(RiskLocationCountry,'') as RiskLocationCountry,
	LOB_CD as TransactionLob,	
	NULLIF(FinProdGroup,'Uncoded') AS FinProdGroup ,
	CAST(null as DECIMAL(5,4)) as AlaePercentage,
	CAST(null as DECIMAL(5,4)) as LossPercentage,
	OriginalCurrencyCode AS OrigCurCode,
	SUM([Earned Premium (Original)]) AS EarnPremOrigCur,
	SUM([Earned Ceded Premium (Original)]) AS EarnCededPremOrigCur,
	MBU,
	L01, 
	L02, 
	L03,
	YEAR(Earn.[Accounting Period Date]) AS L04,
	L05,
	L06, 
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
INTO
	#IBNR_Current_WorkTable_Euro
FROM  
	EARNINGS.dbo.TBL_EP_GP Earn INNER JOIN
	#ActuarialIBNR ActIBNR
		ON Earn.ActuarialLOB=ActIBNR.ActuarialLob collate database_default
		AND YEAR(Earn.[Accounting Period Date])=ActIBNR.AccidentYear 
WHERE 
	Earn.AccountingPeriod <=@Period_ITD
	AND ISNULL(Earn.AwwFlag,'N')='N'
	AND TransactionREVCD='PRM'
GROUP BY
	Earn.PolicySource,
	[Policy Number],
	Earn.CededPolicyNumber,
	YEAR(EARN.[Inception Date]),
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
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
	END,
	ActIBNR.ActuarialLOB  COLLATE DATABASE_DEFAULT,
	YEAR(Earn.[Accounting Period Date]),
	Earn.TransactionASLOB,
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 	WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 	WHEN Earn.AssumedDirectFlag IS NULL THEN '' 	ELSE Earn.AssumedDirectFlag END,
	ISNULL(RiskLocationCountry,''),
	ISNULL([Assured Country], ''),
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY)  ELSE CAST(0 as MONEY) END,
	LEFT(EARN.transactionICPFlag,1),
	LOB_CD,
	NULLIF(FinProdGroup,'Uncoded'),
	EARN.solvency_II_regulatory_key,
	[Participant Code],
	CAST(ActIBNR.GroupTotal_GrossIBNR as FLOAT),
	CAST(ActIBNR.GroupTotal_CededIBNR as FLOAT),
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
HAVING
	(SUM([Earned Premium (USD)]) <>0	OR SUM([Earned Ceded Premium (USD)])<>0)


PRINT 'End Main Earn:' +  CAST(GETDATE() as VARCHAR(100)) 



-- Aviation topside for year with no earnings in EDW
INSERT INTO 
	#IBNR_Current_WorkTable_Euro
SELECT
	@Period  collate database_default as  SunPeriod,
	@Period_ITD  collate database_default as  Period,	
	Earn.PolicySource collate database_default as PolicySource,
	[Policy Number]  collate database_default as  PolicyNumber,
	CededPolicyNumber  collate database_default as CededPolicyNumber,
	YEAR(EARN.[Inception Date]) as PolicyYear,
	Earn.ActuarialLOB collate database_default   as ActuarialLOB,
	Earn.TransactionInsurerCode collate database_default as TransactionInsurerCode,
	Earn.TransactionBranchCode collate database_default as TransactionBranchCode,
	'I'	 as Sun_T1_Code,
	[Product Department Code] 	collate database_default Sun_T2_Code,
	YEAR(Earn.[Accounting Period Date]) as AccidentYear,
	Earn.TransactionASLOB  collate database_default as  TransactionASLOB,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END  collate database_default as  StateCode,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END as TransactionICP,
	LEFT(EARN.transactionICPFlag,1)  collate database_default as TransactionICPFlag,
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
	WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
	WHEN Earn.AssumedDirectFlag IS NULL THEN '' 
	ELSE Earn.AssumedDirectFlag END  collate database_default as AssumedDirectFlag,
 	SUM([Earned Premium (USD)]) as EarnPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(ActIBNR.GroupTotal_GrossIBNR as FLOAT) as GroupTotal_GrossIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as GrossIBNR ,
	SUM([Earned Ceded Premium (USD)]) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(ActIBNR.GroupTotal_CededIBNR as FLOAT) as GroupTotal_CededIBNR,	
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as CededIBNR,
	[Participant Code]  collate database_default as ParticipantCode,
	EARN.solvency_II_regulatory_key as Sol2Key,
	ISNULL([Assured Country], '')  collate database_default as AssuredCountry,
	ISNULL(RiskLocationCountry,'')  collate database_default as RiskLocationCountry,
	LOB_CD  collate database_default as TransactionLob,	
	NULL AS FinProdGroup,
	CAST(null as DECIMAL(5,4)) as AlaePercentage,
	CAST(null as DECIMAL(5,4)) as LossPercentage,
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
	CAST(0 as FLOAT) as GrossLossRatio,
	CAST(0 as FLOAT) as GrossIbnrOrigCur ,
	CAST(0 as FLOAT) as CededLossRatio,
	CAST(0 as FLOAT) as CededIbnrOrigCur,
	CAST(0 as FLOAT) as GrossAlaeIBNR,
	CAST(0 as FLOAT) as GrossLossIBNR,
	CAST(0 as FLOAT) as CededAlaeIBNR,
	CAST(0 as FLOAT) as CededlossIBNR
FROM  
	IBNR.dbo.AviationFix2013 Earn INNER JOIN
	#ActuarialIBNR ActIBNR
		ON Earn.ActuarialLOB=ActIBNR.ActuarialLob collate database_default
		AND YEAR(Earn.[Accounting Period Date])=ActIBNR.AccidentYear
WHERE 
	Earn.AccountingPeriod <= @Period_ITD
GROUP BY
	Earn.PolicySource collate database_default,
	[Policy Number]  collate database_default,
	CededPolicyNumber  collate database_default,
	YEAR(EARN.[Inception Date]),
	DATEPART(q,EARN.[Inception Date]),
	MONTH(EARN.[Inception Date]) ,
	Earn.ActuarialLOB collate database_default  ,
	Earn.TransactionInsurerCode collate database_default,
	Earn.TransactionBranchCode collate database_default,
	[Product Department Code] collate database_default,
	YEAR(Earn.[Accounting Period Date]),
	Earn.TransactionASLOB  collate database_default,
	CASE WHEN RiskLocationStateCode ='Not classified at this level' THEN NULL ELSE RiskLocationStateCode END,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END,
	LEFT(EARN.transactionICPFlag,1)  collate database_default ,
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
	WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
	WHEN Earn.AssumedDirectFlag IS NULL THEN '' 
	ELSE Earn.AssumedDirectFlag END  collate database_default,
	[Participant Code]  collate database_default,
	EARN.solvency_II_regulatory_key,
	ISNULL([Assured Country], '')  collate database_default,
	ISNULL(RiskLocationCountry,'')  collate database_default,
	LOB_CD  collate database_default,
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



PRINT 'Start index:' +  CAST(GETDATE() as VARCHAR(100)) 

CREATE INDEX tmp_ActLob ON #IBNR_Current_WorkTable_Euro (ActuarialLob,AccidentYear)
PRINT 'ENd index:' +  CAST(GETDATE() as VARCHAR(100)) 


-------------------------------------------------------------
--- Ceded allocation exclusions
-------------------------------------------------------------

UPDATE 
	#IBNR_Current_WorkTable_Euro 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	#IBNR_Current_WorkTable_Euro Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode
WHERE
	CedEx.AllocationSource LIKE '%Genius Int%'			

-- END Ceded allocation Exclusions

PRINT 'Start Earn summary:' +  CAST(GETDATE() as VARCHAR(100)) 

SELECT 
	ActuarialLob,
	AccidentYear,
	SUM(EarnPremUSD) as GroupEarnedPremUSD,
	SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD 
INTO
	#IBNR_Current_WorkTable_GroupEarnings_Euro
FROM
	#IBNR_Current_WorkTable_Euro Earn 
GROUP BY
	ActuarialLob,
	AccidentYear
PRINT 'End Earn summary:' +  CAST(GETDATE() as VARCHAR(100)) 


PRINT 'Start IBNR Calc:' +  CAST(GETDATE() as VARCHAR(100)) 
UPDATE 
	#IBNR_Current_WorkTable_Euro
SET
	GroupTotal_EarnedPremUSD = GroupEarnedPremUSD,
	GroupTotal_EarnedCededPremUSD = GroupEarnedCededPremUSD,
	GrossRatio=CASE WHEN GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupEarnedPremUSD as FLOAT) ELSE 0 END,
	GrossIBNR= (CASE WHEN GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupEarnedPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_GrossIBNR as FLOAT),
	CededRatio=CASE WHEN GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupEarnedCededPremUSD as FLOAT) ELSE 0 END,
	CededIBNR= (CASE WHEN GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupEarnedCededPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_CededIBNR as FLOAT)
FROM
	#IBNR_Current_WorkTable_Euro T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_Euro  T2 
	ON T1.ActuarialLOB=t2.ActuarialLOB AND t1.AccidentYear=t2.AccidentYear


-- OC Calculation
UPDATE 
	#IBNR_Current_WorkTable_Euro 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END



PRINT 'End IBNR calc:' +  CAST(GETDATE() as VARCHAR(100)) 




	---------------------------------------------
	--- ALAE/LOSS percentages applied
	---------------------------------------------
	-- Loss Picks for Dragon  
DECLARE @Format_Period VARCHAR(10)=SUBSTRING(@Period,1,4) + '/' + SUBSTRING(@Period,5,2)

	SELECT 
		LossPickFinProdGroup AS FinProdGroup,
		ISNULL(LossPickALAEPercent,0) AS AlaeSplit,
		ISNULL(LossPickLossPercent,0) AS LossSplit
	INTO 
		#LossPick_Dragon
	FROM 
		IBNR.dbo.LossPick 
	WHERE 
		@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		AND LossPickSource='Dragon'

		-- Dragon Related ALAE Picks
	UPDATE 
		#IBNR_Current_WorkTable_Euro 
	SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
	FROM
		#IBNR_Current_WorkTable_Euro Main INNER JOIN
		IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode  INNER JOIN
		#LossPick_Dragon LP ON Main.FinProdGroup=LP.FinProdGroup
	WHERE
		MapIns.USA=1

DECLARE @AllocationSourceID TINYINT
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='EuroRegion'
SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))
SELECT @AllocationSourceID,@AllocationSourceChar

-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
EXEC admin.spCreatPartitionWorkTables 'EuroRegion' -- No spaces allowed, the proc will remove them

-- Swap any existing data from this partition out
DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
DECLARE @create_constraint_sql NVARCHAR(2000) 
DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
-- Determine the Partition Key
SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  
	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_EuroRegion_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_EuroRegion_IN
		DROP CONSTRAINT IBNR_History_Swap_EuroRegion_PartitionKey
	END	


	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_EuroRegion_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_EuroRegion_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

		
	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_EuroRegion_OUT



PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

INSERT INTO
	IBNR.work.IBNR_History_Swap_EuroRegion_IN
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
		#IBNR_Current_WorkTable_Euro Main INNER JOIN
		IBNR.map.TransactionInsurer Insurer ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  INNER JOIN
		IBNR.map.TransactionBranch Branch ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default INNER JOIN
		IBNR.map.ActuarialLob ActLob ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default INNER JOIN
		IBNR.map.PolicySource PS ON Main.PolicySource=PS.PolicySource  COLLATE database_default  INNER JOIN
		IBNR.map.SunT1Code SunT1 ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default  INNER JOIN
		IBNR.map.SunT2Code SunT2 ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.StateCode MapState ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionASLOB ASLOB ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionLOB LOB ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.CededPolicy MapCedPol ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Participant MapPart ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country RiskCountry ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT OUTER JOIN
		IBNR.Map.FinProdGroup MapFinProd ON Main.FinProdGroup=MapFinProd.FinProdGroup COLLATE DATABASE_DEFAULT
	WHERE
		GrossIBNR<>0 or CededIBNR<>0 OR GrossIbnrOrigCur<>0 OR CededIbnrOrigCur <>0



-- Since the entire partition was switched out it may also include adhoc/non-adhoc.  We need to include any adhoc/non-adhoc allocation
-- data in the flip back in.  ie.  if the current allocation proc run is for Adhoc only if we don't include the existing non-adhoc that was in 
-- the history partition table it won't be included in the switch back in of the current IN partition (unless the insert below is processes as well).
 	DECLARE @AdhocAllocationFlag_Inclusion BIT 
	SET @AdhocAllocationFlag_Inclusion=CASE WHEN @AdhocAllocationFlag=1 THEN 0 ELSE 1 END 


	INSERT INTO
		IBNR.work.IBNR_History_Swap_EuroRegion_IN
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
			work.IBNR_History_Swap_EuroRegion_OUT 
		WHERE
			AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion

	PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 
	

	ALTER TABLE work.IBNR_History_Swap_EuroRegion_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 

SET NOCOUNT OFF

END

