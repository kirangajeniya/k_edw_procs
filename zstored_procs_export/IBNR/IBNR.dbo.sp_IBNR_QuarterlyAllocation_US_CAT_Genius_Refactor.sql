-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_US_CAT_Genius_Refactor




CREATE PROCEDURE [dbo].[sp_IBNR_QuarterlyAllocation_US_CAT_Genius_Refactor]
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT =0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_US_CAT_Genius_Refactor
	**		Desc:	Allocation process for US CAT 
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2018-03-09	Gray Eastaugh	Initial verstion
			2018-12-11	Gray Eastaugh	Update to allow targetted ceded policy allocation
			2024-10-23	Infosys			Modified Sp to optimize the execution time and created permanent tables
	******************************************************************************/

BEGIN

---Refreshing the views (IBNR Refactor)
---Added the views to avoid fetching data at run time  (IBNR Refactor)
EXEC sys.sp_refreshview 'dbo.VW_IBNR_ADJCededpolicy_US_CAT'; 
EXEC SYS.sp_refreshview 'dbo.VW_IBNR_ADJ_BDA_US_CAT';
-- US CAT IBNR PROCESS

DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)


-- Create temp list of ADJ table
	SELECT DISTINCT 		Adj_Qtr_Accident_Year,
		StateCode, 
		ASLOB, 
		Adj_Qtr_Reserve_Group,
		CATCODE,
		Adj_Qtr_Gross_IBNR,
		Adj_Qtr_Ceded_IBNR
	INTO 
		#tmpADJ
	FROM 
	--Added the view to fetch the data (IBNR Refactor)
		VW_IBNR_ADJCededpolicy_US_CAT(NOLOCK) --View(IBNR Refactor)   
	WHERE      
		Adj_Qtr_Period=@Period_ITD 
		AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		AND ISNULL(CededPolicyNumber,'Uncoded')='Uncoded'

-- Target allocation to specific ceded policy numbers
	SELECT DISTINCT 
		Adj_Qtr_Accident_Year,
		StateCode, 
		ASLOB, 
		Adj_Qtr_Reserve_Group,
		CATCODE,
		CededPolicyNumber,
		Adj_Qtr_Gross_IBNR,
		Adj_Qtr_Ceded_IBNR
	INTO	
		#tmpADJCededPolicy
	FROM 
		--Added the view to fetch the data (IBNR Refactor)
	 VW_IBNR_ADJCededpolicy_US_CAT(NOLOCK)   -- 1st View utilization (IBNR Refactor)      
	WHERE      
		  Adj_Qtr_Period=@Period_ITD 
		AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		AND ISNULL(CededPolicyNumber,'Uncoded')<>'Uncoded'

-- Check to see if the work.EarnedPremiumSummary needs to be rebuilt
	DECLARE @PeriodInt INT = CAST(@Period AS INT)
	EXEC IBNR.admin.spBuildEarnedSummary @PeriodINT



PRINT 'Start EP:' +  CAST(GETDATE() as VARCHAR(100)) 


--determine if worktable requires reload
DECLARE @AllocationSourceID TINYINT 
DECLARE @LastBuildIBNR SMALLDATETIME
DECLARE @LastBuildEDW SMALLDATETIME	
DECLARE @ForceRebuild SMALLINT

SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='US Cat'
SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild WHERE AllocationSourceID=@AllocationSourceID and AdhocAllocationFlag = @AdhocAllocationFlag
SELECT TOP 1 @LastBuildEDW = ISNULL(process_end_datetime,'1987-10-08') FROM ETL.dbo.etl_controller WITH (NOLOCK) WHERE group_name='earnings' AND (is_active=1 OR active='Y') ORDER BY group_sequence_number DESC,process_sequence_number desc

--Added this step since genius US CAT & Dragon US CAT use same allocation source ID
DECLARE @WorktablePopulatedFlag INT
IF EXISTS(SELECT 1 FROM IBNR.work.IBNR_Current_WorkTable_Genius_US_CAT)
BEGIN SET @WorktablePopulatedFlag = 1
END
ELSE IF NOT EXISTS(SELECT 1 FROM IBNR.work.IBNR_Current_WorkTable_Genius_US_CAT)
BEGIN SET @WorktablePopulatedFlag = 0
END

SET @ForceRebuild=	CASE WHEN @WorktablePopulatedFlag = 0 THEN 1 
						 WHEN @LastBuildEDW < @LastBuildIBNR THEN 0
						 ELSE 1
					END

IF @ForceRebuild=1 
BEGIN

TRUNCATE TABLE IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT;

INSERT INTO IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT
SELECT
	@Period as WorkPeriod,
	SunPeriod,
	Earn.PolicySource,
	PolicyNumber,
	PolicyYear,
	Earn.ActuarialLOB,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	Sun_T1_Code,
	Sun_T2_Code,
	AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	FinProdGroup,
	TransactionICP,
	TransactionICPFlag,
	Earn.AssumedDirectFlag,
	CatCode,
	ParticipantCode,
	CededPolicyNumber,
	SUM(EarnPremUSD) as EarnPremUSD,
	SUM(EarnCededPremUSD) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(Adj_Qtr_Gross_IBNR as FLOAT) as GroupTotal_GrossIBNR,
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT) as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as GrossIBNR,
	CAST(0 as FLOAT) as CededIBNR,
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	TransactionLob,
	CAST(0 as  decimal(4,3)) as AlaePercentage,
	CAST(0 as  decimal(4,3)) as LossPercentage,
	CAST(0 as MONEY) GrossAlaeIBNR,
	CAST(0 as MONEY) CededAlaeIBNR,
	CAST(0 as MONEY) GrossLossIBNR,
	CAST(0 as MONEY) CededLossIBNR,
	OrigCurCode,
	SUM(EarnPremOrigCur) AS EarnPremOrigCur,
	SUM(EarnCededPremOrigCur) AS EarnCededPremOrigCur,
	MBU,
	L01, 
	L02,
	L03,
	CAST(NULL AS VARCHAR(10)) as L04,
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
	CAST(0 as FLOAT) as CededIbnrOrigCur
--INTO
--	#IBNR_Current_WorkTable_US_CAT
FROM
	#tmpADJ ADJ(NOLOCK) INNER JOIN
	IBNR.work.EarnedPremiumSummary Earn(NOLOCK)
		ON 
		Earn.ActuarialLob=ADJ.Adj_Qtr_Reserve_Group COLLATE database_default AND
		Earn.AccidentYear=ADJ.Adj_Qtr_Accident_Year 
		AND ADJ.ASLOB=Earn.TransactionASLOB  COLLATE database_default
		AND ADJ.StateCode=Earn.StateCode  COLLATE DATABASE_DEFAULT
		AND EARN.PolicySource='GENIUS'
-- Removing the where clause and moved with join conditions (IBNR Refactor)
--WHERE 
	--PolicySource='GENIUS'
GROUP BY
	SunPeriod,
	Earn.PolicySource,
	PolicyNumber,
	PolicyYear,
	Earn.ActuarialLOB,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	Sun_T1_Code,
	Sun_T2_Code,
	AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	FinProdGroup,
	TransactionICP,
	TransactionICPFlag,
	Earn.AssumedDirectFlag,
	CatCode,
	ParticipantCode,
	CededPolicyNumber,
	CAST(Adj_Qtr_Gross_IBNR as FLOAT),
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT),
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	TransactionLob,
	OrigCurCode,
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
	GD1

END
ELSE IF @ForceRebuild=0
--Added the logic to check the quarter data present in permanent work Table, If true then proceed with update only (IBNR Refactor)
BEGIN

UPDATE WK
SET WK.GroupTotal_GrossIBNR = CAST(ADJ.Adj_Qtr_Gross_IBNR AS FLOAT) , WK.GroupTotal_CededIBNR = CAST(ADJ.Adj_Qtr_Ceded_IBNR as FLOAT)
FROM IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT WK 
	INNER JOIN #tmpADJ ADJ  
			ON WK.ActuarialLob=ADJ.Adj_Qtr_Reserve_Group COLLATE database_default AND
				WK.AccidentYear=ADJ.Adj_Qtr_Accident_Year 
				AND ADJ.ASLOB=WK.TransactionASLOB  COLLATE database_default
				AND ADJ.StateCode=WK.StateCode  COLLATE DATABASE_DEFAULT
				AND WK.PolicySource='GENIUS' 
				AND WK.GroupTotal_GrossIBNR <> CAST(ADJ.Adj_Qtr_Gross_IBNR AS FLOAT) 
				AND WK.GroupTotal_CededIBNR <> CAST(ADJ.Adj_Qtr_Ceded_IBNR as FLOAT)
END

	DELETE IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT WHERE EarnPremUSD=0 AND EarnCededPremUSD=0


-- Targetted Ceded Policy 


IF @ForceRebuild=1 
BEGIN
TRUNCATE  TABLE IBNR.WORK.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber;

INSERT INTO IBNR.WORK.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
SELECT
	@Period as WorkPeriod,
	SunPeriod,
	Earn.PolicySource,
	PolicyNumber,
	PolicyYear,
	Earn.ActuarialLOB,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	Sun_T1_Code,
	Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	FinProdGroup,
	TransactionICP,
	TransactionICPFlag,
	AssumedDirectFlag,
	CAST(CatCode as VARCHAR(20)) as CatCode,
	ParticipantCode,
	Earn.CededPolicyNumber,
	0 as EarnPremUSD,
	SUM(EarnCededPremUSD) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_GrossIBNR,
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT) as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as GrossIBNR,
	CAST(0 as FLOAT) as CededIBNR,
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	TransactionLob,
	CAST(0 as  decimal(4,3)) as AlaePercentage,
	CAST(0 as  decimal(4,3)) as LossPercentage,
	CAST(0 as MONEY) GrossAlaeIBNR,
	CAST(0 as MONEY) CededAlaeIBNR,
	CAST(0 as MONEY) GrossLossIBNR,
	CAST(0 as MONEY) CededLossIBNR,
	OrigCurCode,
	0 AS EarnPremOrigCur,
	SUM(EarnCededPremOrigCur) AS EarnCededPremOrigCur,
	MBU,
	L01, 
	L02,
	L03,
	CAST(NULL AS VARCHAR(10)) as L04,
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
	CAST(0 as FLOAT) as CededIbnrOrigCur
--INTO
--	#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
FROM
	#tmpADJCededPolicy ADJ(NOLOCK) INNER JOIN 
	IBNR.work.EarnedPremiumSummary Earn(NOLOCK)
		ON 
		Earn.ActuarialLob=ADJ.Adj_Qtr_Reserve_Group COLLATE database_default AND
		Earn.AccidentYear=ADJ.Adj_Qtr_Accident_Year 
		AND ADJ.ASLOB=Earn.TransactionASLOB  COLLATE database_default
		AND ADJ.StateCode=Earn.StateCode  COLLATE DATABASE_DEFAULT
		AND ADJ.CededPolicyNumber = Earn.CededPolicyNumber
		AND EARN.PolicySource='GENIUS'
-- Removing the where clause and moved with join conditions (IBNR Refactor)
--WHERE 
	--PolicySource='GENIUS'
GROUP BY
	SunPeriod,
	Earn.PolicySource,
	PolicyNumber,
	PolicyYear,
	Earn.ActuarialLOB,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	Sun_T1_Code,
	Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	FinProdGroup,
	TransactionICP,
	TransactionICPFlag,
	AssumedDirectFlag,
	CAST(CatCode as VARCHAR(20)),
	ParticipantCode,
	Earn.CededPolicyNumber,
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT),
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	TransactionLob,
	OrigCurCode,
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
	GD1

	DELETE IBNR.WORK.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber WHERE EarnCededPremUSD=0



PRINT 'End EP:' +  CAST(GETDATE() as VARCHAR(100)) 


-- Remove extra rows from the cross join that aren't valid (different AY/Cat Code combo)
	DELETE IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT FROM
		IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT T1 LEFT OUTER JOIN
		#tmpADJ ADJ ON 
			T1.ActuarialLOB=ADJ.Adj_Qtr_Reserve_Group  collate database_default AND
			T1.AccidentYear=ADJ.Adj_Qtr_Accident_Year collate database_default AND
			T1.CatCode=ADJ.CatCode collate database_default AND
			T1.StateCode=ADJ.StateCode collate database_default AND
			T1.TransactionASLOB=ADJ.ASLOB collate database_default
	WHERE
		ADJ.Adj_Qtr_Accident_Year is null


-------------------------------------------------------------
--- Ceded allocation exclusions
-------------------------------------------------------------


UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode 
		AND CedEx.AllocationSource LIKE '%US CAT%'
-- Removing the where clause and moved with join conditions (IBNR Refactor)
--WHERE
	--CedEx.AllocationSource LIKE '%US CAT%'			

-- Specific ceded policy  

UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND CedEx.AllocationSource LIKE '%US CAT%'			
		AND CedEx.TransactionInsurerCode='All'
		AND CedEx.ParticipantCode = 'All'
-- Removing the where clause and moved with join conditions (IBNR Refactor)
--WHERE
	--CedEx.AllocationSource LIKE '%US CAT%'			
	--AND CedEx.TransactionInsurerCode='All'
	--AND CedEx.ParticipantCode = 'All'

---- End ceded allocation exclusions

END
ELSE IF @ForceRebuild=0

--Added the logic to check the quarter data present in permanent work Table, If true then proceed with update only (IBNR Refactor)
BEGIN
UPDATE WK
SET WK.GroupTotal_GrossIBNR = CAST(ADJ.Adj_Qtr_Gross_IBNR AS FLOAT) , WK.GroupTotal_CededIBNR = CAST(ADJ.Adj_Qtr_Ceded_IBNR as FLOAT)
FROM IBNR.WORK.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber WK 
	INNER JOIN #tmpADJCededPolicy ADJ  
			ON WK.ActuarialLob=ADJ.Adj_Qtr_Reserve_Group COLLATE database_default AND
				WK.AccidentYear=ADJ.Adj_Qtr_Accident_Year 
		AND ADJ.ASLOB=WK.TransactionASLOB  COLLATE database_default
		AND ADJ.StateCode=WK.StateCode  COLLATE DATABASE_DEFAULT
		AND ADJ.CededPolicyNumber = WK.CededPolicyNumber
		AND WK.PolicySource='GENIUS'
		AND WK.Catcode = ADJ.CATCODE
		AND WK.GroupTotal_GrossIBNR <> CAST(ADJ.Adj_Qtr_Gross_IBNR AS FLOAT) 
		AND WK.GroupTotal_CededIBNR <> CAST(ADJ.Adj_Qtr_Ceded_IBNR as FLOAT)
END



		
-- Regular Allocation excluding the special targetted ceded policies	
	SELECT 
		PolicySource,
		ActuarialLob,
		TransactionASLOB,
		StateCode,
		AccidentYear,
		CatCode,
		SUM(EarnPremUSD) as GroupEarnedPremUSD,
		SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD
	INTO
		#IBNR_Current_WorkTable_GroupEarnings_US_CAT
	FROM
		IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT(NOLOCK)
	GROUP BY
		PolicySource,
		ActuarialLOB,	
		TransactionASLOB,
		StateCode,
		AccidentYear,
		CatCode

	UPDATE 
		IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT
	SET
		GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
		GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
	FROM
		IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT T1 INNER JOIN
		#IBNR_Current_WorkTable_GroupEarnings_US_CAT T2 ON
			T1.PolicySource=T2.PolicySource AND
			T1.ActuarialLOB=T2.ActuarialLOB AND
			T1.AccidentYear=T2.AccidentYear AND
			T1.CatCode=T2.CatCode AND
			T1.StateCode=t2.StateCode AND
			T1.TransactionASLOB=T2.TransactionASLOB


-- Target allocation specific to the ceded policies we want


	SELECT 
		PolicySource,
		ActuarialLob,
		TransactionASLOB,
		StateCode,
		AccidentYear,
		CatCode,
		CededPolicyNumber,
		0 as GroupEarnedPremUSD,
		SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD
	INTO  
		#IBNR_Current_WorkTable_GroupEarnings_US_CAT_CededPolicyNumber
	FROM
		IBNR.work.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber (NOLOCK)
	GROUP BY
		PolicySource,
		ActuarialLOB,	
		TransactionASLOB,
		StateCode,
		AccidentYear,
		CatCode,
		CededPolicyNumber

	UPDATE 
		IBNR.work.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
	SET
		GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
		GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
	FROM
		IBNR.work.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber T1 INNER JOIN
		#IBNR_Current_WorkTable_GroupEarnings_US_CAT_CededPolicyNumber T2 ON
			T1.PolicySource=T2.PolicySource AND
			T1.ActuarialLOB=T2.ActuarialLOB AND
			T1.AccidentYear=T2.AccidentYear AND
			T1.CatCode=T2.CatCode AND
			T1.StateCode=t2.StateCode AND
			T1.TransactionASLOB=T2.TransactionASLOB AND
			ISNULL(T1.CededPolicyNumber,'Uncoded')=T2.CededPolicyNumber


-- Remove any records from the table that are not part of the CAT allocation
DELETE IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT WHERE CatCode IS NULL


---------------------------------------------------------
-- Bermuda specific
---------------------------------------------------------
	SELECT DISTINCT 
		PolicySource,
		Adj_Qtr_Accident_Year,
		InsurerCode, 
		BranchCode, 
		Adj_Qtr_Reserve_Group,
		CatCode,
		Adj_Qtr_Gross_IBNR,
		Adj_Qtr_Ceded_IBNR
	INTO 
		#tmpADJBDA
	FROM 
	-- Added the view to fetch the data (IBNR Refactor)
		[VW_IBNR_ADJ_BDA_US_CAT] (NOLOCK)  --- Second View  (IBNR Refactor)  
	WHERE      
			 Adj_Qtr_Period=@Period_ITD 
		AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		AND ISNULL(CededPolicyNumber,'Uncoded')='Uncoded'

	SELECT DISTINCT
		CatCode
	INTO 
		#CatBDA
	FROM 
		IBNR.dbo.Adjustments_Qtr_US_CAT(NOLOCK) 
	WHERE
		PolicySource='GENIUS'
		AND adj_qtr_Period=@Period_ITD
		AND ISNULL(Insurer,'-9999')  IN ('AWAC','AWSW','AWAL')
		AND ISNULL(Adj_Qtr_Branch,'-9999')  IN ('BDA','BERMUDA','LLYBDA')



PRINT 'Start BDA EP:' +  CAST(GETDATE() as VARCHAR(100)) 
-- Regular non targetted

IF @ForceRebuild=1 
BEGIN
TRUNCATE  TABLE IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA;

INSERT INTO IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA
SELECT
	@period as WorkPeriod,
	SunPeriod,
	Earn.PolicySource,
	PolicyNumber,
	PolicyYear,
	Earn.ActuarialLob,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	Sun_T1_Code,
	Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	FinProdGroup,
	Earn.TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag,
	CAST(ADJ.CatCode as VARCHAR(20)) as CatCode,
	Earn.ParticipantCode,
	CededPolicyNumber,
	SUM(EarnPremUSD) as EarnPremUSD,
	SUM(EarnCededPremUSD) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(Adj_Qtr_Gross_IBNR as FLOAT) as GroupTotal_GrossIBNR,
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT) as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as GrossIBNR,
	CAST(0 as FLOAT) as CededIBNR,
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	TransactionLob,
	CAST(0 as  decimal(4,3)) as AlaePercentage,
	CAST(0 as  decimal(4,3)) as LossPercentage,
	CAST(0 as MONEY) GrossAlaeIBNR,
	CAST(0 as MONEY) CededAlaeIBNR,
	CAST(0 as MONEY) GrossLossIBNR,
	CAST(0 as MONEY) CededLossIBNR,
	OrigCurCode,
	SUM(EarnPremOrigCur) AS EarnPremOrigCur,
	SUM(EarnCededPremOrigCur) AS EarnCededPremOrigCur,
	MBU,
	L01, 
	L02,
	L03,
	CAST(NULL AS VARCHAR(10)) as L04,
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
	CAST(0 as FLOAT) as CededIbnrOrigCur
--INTO
--	#IBNR_Current_WorkTable_US_CAT_BDA
FROM
	#tmpADJBDA ADJ(NOLOCK) INNER JOIN
	IBNR.work.EarnedPremiumSummary Earn(NOLOCK)
		ON 
		ADJ.Adj_Qtr_Reserve_Group=Earn.ActuarialLob COLLATE database_default
		AND ADJ.Adj_Qtr_Accident_Year=Earn.AccidentYear
		AND ADJ.InsurerCode=Earn.TransactionInsurerCode COLLATE database_default
		AND ADJ.BranchCode=Earn.TransactionBranchCode COLLATE database_default
		AND ADJ.PolicySource=Earn.PolicySource  COLLATE database_default
		AND Earn.PolicySource='GENIUS'
-- Removing the where clause and moved with join conditions (IBNR Refactor)
--WHERE 
	--Earn.PolicySource='GENIUS'
GROUP BY
	SunPeriod,
	Earn.PolicySource,
	PolicyNumber,
	PolicyYear,
	Earn.ActuarialLob,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	Sun_T1_Code,
	Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	FinProdGroup,
	TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag,
	CAST(ADJ.CatCode as VARCHAR(20)),
	Earn.ParticipantCode,
	CededPolicyNumber,
	CAST(Adj_Qtr_Gross_IBNR as FLOAT),
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT),
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	TransactionLob,
	OrigCurCode,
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
	GD1
END
ELSE IF @ForceRebuild=0
--Added the logic to check the quarter data present in permanent work Table, If true then proceed with update only (IBNR Refactor)
BEGIN

UPDATE WK
SET WK.GroupTotal_GrossIBNR =  CAST(Adj_Qtr_Gross_IBNR as FLOAT),
	WK.GroupTotal_CededIBNR =  CAST(Adj_Qtr_Ceded_IBNR as FLOAT)
FROM IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA WK INNER JOIN
#tmpADJBDA ADJ ON ADJ.Adj_Qtr_Reserve_Group=WK.ActuarialLob COLLATE database_default
		AND ADJ.Adj_Qtr_Accident_Year=WK.AccidentYear
		AND ADJ.InsurerCode=WK.TransactionInsurerCode COLLATE database_default
		AND ADJ.BranchCode=WK.TransactionBranchCode COLLATE database_default
		AND ADJ.PolicySource=WK.PolicySource  COLLATE database_default
		AND WK.PolicySource='GENIUS'
		AND WK.GroupTotal_GrossIBNR <>  CAST(Adj_Qtr_Gross_IBNR as FLOAT)
		AND  WK.GroupTotal_CededIBNR <>  CAST(Adj_Qtr_Ceded_IBNR as FLOAT)


END

PRINT 'End BDA EP:' +  CAST(GETDATE() as VARCHAR(100)) 

DELETE IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA WHERE EarnPremUSD=0 AND EarnCededPremUSD=0


-- Remove extra rows from the cross join that aren't valid (different AY/Cat Code combo)
DELETE IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA FROM
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA T1 LEFT OUTER JOIN
	(SELECT * FROM IBNR.dbo.Adjustments_Qtr_US_CAT ADJ 
		WHERE 
			Adj_Qtr_Period=@Period_ITD 
			AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
			AND ISNULL(Insurer,'-9999')  IN ('AWAC','AWSW','AWAL')
			AND ISNULL(Adj_Qtr_Branch,'-9999')  IN ('BDA','BERMUDA','LLYBDA')
	) ADJ ON 
		T1.PolicySource=ADJ.PolicySource collate database_default AND
		T1.ActuarialLOB=ADJ.Adj_Qtr_Reserve_Group  collate database_default AND
		T1.AccidentYear=ADJ.Adj_Qtr_Accident_Year collate database_default AND
		T1.CatCode=ADJ.CatCode collate database_default AND
		T1.TransactionInsurerCode=ADJ.Insurer collate database_default AND
		T1.TransactionBranchCode=ADJ.Adj_Qtr_Branch collate database_default
WHERE
	ADJ.Adj_Qtr_Accident_Year is null
		



-- Added at 2015/06 allocation due to weird codings of these policies between earnings and policy table - excluding until they can be sorted out in EDW
DELETE IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA WHERE PolicyNumber IN ('P001016','P001207','P000277','P001094','P000332','P001154','P000445','P001233','P001270','P001083','P000409',
'P000289','P001011','P001254','P000398','P000075','P000268','P001009','P001687/001','P001686/001','P001819/001','P000190','P000157','P000162','P000184','P000143','P000567','P000151',
'P000732','P000161','P000122','P000217','P000621/002','P005086/002','P007382/001','P000681/008')
-------------------------------------------------------------
--- END Addition for Bermuda to remove problem policies
-------------------------------------------------------------


-------------------------------------------------------------
--- Ceded allocation exclusions
-------------------------------------------------------------
UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode
		AND CedEx.AllocationSource LIKE '%US CAT%'
-- Removing the where clause and moved with join conditions (IBNR Refactor)
--WHERE
	--CedEx.AllocationSource LIKE '%US CAT%'			

-- END Ceded allocation Exclusions


	
SELECT 
	PolicySource,
	ActuarialLob,
	TransactionInsurerCode,
	TransactionBranchCode,
	AccidentYear,
	CatCode,
	SUM(EarnPremUSD) as GroupEarnedPremUSD,
	SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD
INTO
	#IBNR_Current_WorkTable_GroupEarnings_US_CAT_BDA
FROM
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA(NOLOCK)
GROUP BY
	PolicySource,
	ActuarialLOB,	
	TransactionInsurerCode,
	TransactionBranchCode,
	AccidentYear,
	CatCode

UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA
SET
	GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
	GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
FROM
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_US_CAT_BDA T2 ON
		T1.PolicySource=T2.PolicySource AND
		T1.ActuarialLOB=T2.ActuarialLOB AND
		T1.AccidentYear=T2.AccidentYear AND
		T1.CatCode=T2.CatCode AND
		T1.TransactionInsurerCode=t2.TransactionInsurerCode AND
		T1.TransactionBranchCode=t2.TransactionBranchCode 


-- Remove any records from the table that are not part of the CAT allocation
DELETE IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA WHERE CatCode IS NULL




-- Genius Bermuda Ceded Policy targetted
	SELECT DISTINCT 
		PolicySource,
		Adj_Qtr_Accident_Year,
		InsurerCode, 
		BranchCode, 
		Adj_Qtr_Reserve_Group,
		CatCode,
		CededPolicyNumber,
		Adj_Qtr_Gross_IBNR,
		Adj_Qtr_Ceded_IBNR
	INTO 
		#tmpADJBDACededPolicy
	FROM 
	--Added the view to fetch the data (IBNR Refactor)
		VW_IBNR_ADJ_BDA_US_CAT(NOLOCK)  --- Same second View utilization (IBNR Refactor)     
	WHERE      
		Adj_Qtr_Period=@Period_ITD 
		AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		AND ISNULL(CededPolicyNumber,'Uncoded')<>'Uncoded'

-- Genius Bermuda Ceded Policy targetted
IF @ForceRebuild=1 
BEGIN
TRUNCATE TABLE IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy;

INSERT INTO IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy
SELECT
	@period as [WorkPeriod],
	SunPeriod,
	Earn.PolicySource,
	PolicyNumber,
	PolicyYear,
	Earn.ActuarialLob,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	Sun_T1_Code,
	Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	FinProdGroup,
	Earn.TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag,
	CAST(ADJ.CatCode as VARCHAR(20)) as CatCode,
	Earn.ParticipantCode,
	ADJ.CededPolicyNumber,
	SUM(EarnPremUSD) as EarnPremUSD,
	SUM(EarnCededPremUSD) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(Adj_Qtr_Gross_IBNR as FLOAT) as GroupTotal_GrossIBNR,
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT) as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as GrossIBNR,
	CAST(0 as FLOAT) as CededIBNR,
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	TransactionLob,
	CAST(0 as  decimal(4,3)) as AlaePercentage,
	CAST(0 as  decimal(4,3)) as LossPercentage,
	CAST(0 as MONEY) GrossAlaeIBNR,
	CAST(0 as MONEY) CededAlaeIBNR,
	CAST(0 as MONEY) GrossLossIBNR,
	CAST(0 as MONEY) CededLossIBNR,
	OrigCurCode,
	SUM(EarnPremOrigCur) AS EarnPremOrigCur,
	SUM(EarnCededPremOrigCur) AS EarnCededPremOrigCur,
	MBU,
	L01, 
	L02,
	L03,
	CAST(NULL AS VARCHAR(10)) as L04,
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
	CAST(0 as FLOAT) as CededIbnrOrigCur
--INTO
--	#IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy
FROM
	#tmpADJBDACededPolicy ADJ(NOLOCK) INNER JOIN
	IBNR.work.EarnedPremiumSummary Earn(NOLOCK)
		ON 
		ADJ.Adj_Qtr_Reserve_Group=Earn.ActuarialLob COLLATE database_default
		AND ADJ.Adj_Qtr_Accident_Year=Earn.AccidentYear
		AND ADJ.InsurerCode=Earn.TransactionInsurerCode COLLATE database_default
		AND ADJ.BranchCode=Earn.TransactionBranchCode COLLATE database_default
		AND ADJ.PolicySource=Earn.PolicySource  COLLATE DATABASE_DEFAULT
		AND ADJ.CededPolicyNumber = Earn.CededPolicyNumber
		AND Earn.PolicySource='GENIUS'
-- Removing the where clause and moved with join conditions (IBNR Refactor)
--WHERE 
	--Earn.PolicySource='GENIUS'
GROUP BY
	SunPeriod,
	Earn.PolicySource,
	PolicyNumber,
	PolicyYear,
	Earn.ActuarialLob,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	Sun_T1_Code,
	Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	FinProdGroup,
	Earn.TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag,
	CAST(ADJ.CatCode as VARCHAR(20)),
	Earn.ParticipantCode,
	ADJ.CededPolicyNumber,
	CAST(Adj_Qtr_Gross_IBNR as FLOAT),
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT),
	Sol2Key,
	AssuredCountry,
	RiskLocationCountry,
	TransactionLob,
	OrigCurCode,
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
	GD1
END
ELSE IF @ForceRebuild=0
----Added the logic to check the quarter data present in permanent work Table, If true then proceed with update only (IBNR Refactor)
BEGIN

UPDATE WK
SET
	WK.GroupTotal_GrossIBNR = CAST(ADJ.Adj_Qtr_Gross_IBNR as FLOAT),
	WK.GroupTotal_CededIBNR = CAST(ADJ.Adj_Qtr_Ceded_IBNR as FLOAT)  
FROM IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy WK  INNER JOIN 
#tmpADJBDACededPolicy ADJ ON 
		ADJ.Adj_Qtr_Reserve_Group=WK.ActuarialLob COLLATE database_default
		AND ADJ.Adj_Qtr_Accident_Year=WK.AccidentYear
		AND ADJ.InsurerCode=WK.TransactionInsurerCode COLLATE database_default
		AND ADJ.BranchCode=WK.TransactionBranchCode COLLATE database_default
		AND ADJ.PolicySource=WK.PolicySource  COLLATE DATABASE_DEFAULT
		AND ADJ.CededPolicyNumber = WK.CededPolicyNumber
		AND WK.PolicySource='GENIUS'
		AND WK.GroupTotal_GrossIBNR <> CAST(ADJ.Adj_Qtr_Gross_IBNR as FLOAT)
		AND WK.GroupTotal_CededIBNR <> CAST(ADJ.Adj_Qtr_Ceded_IBNR as FLOAT)  

END

-- Remove extra rows from the cross join that aren't valid (different AY/Cat Code combo)
DELETE IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy FROM
	IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy T1 LEFT OUTER JOIN
	(SELECT * FROM IBNR.dbo.Adjustments_Qtr_US_CAT ADJ(NOLOCK) 
		WHERE 
			Adj_Qtr_Period=@Period_ITD 
			AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
			AND ISNULL(Insurer,'-9999')  IN ('AWAC','AWSW','AWAL')
			AND ISNULL(Adj_Qtr_Branch,'-9999')  IN ('BDA','BERMUDA','LLYBDA')
	) ADJ ON 
		T1.PolicySource=ADJ.PolicySource collate database_default AND
		T1.ActuarialLOB=ADJ.Adj_Qtr_Reserve_Group  collate database_default AND
		T1.AccidentYear=ADJ.Adj_Qtr_Accident_Year collate database_default AND
		T1.CatCode=ADJ.CatCode collate database_default AND
		T1.TransactionInsurerCode=ADJ.Insurer collate database_default AND
		T1.TransactionBranchCode=ADJ.Adj_Qtr_Branch collate DATABASE_DEFAULT AND
		T1.CededPolicyNumber=ADJ.CededPolicyNumber collate DATABASE_DEFAULT
WHERE
	ADJ.Adj_Qtr_Accident_Year is null
		

	
SELECT 
	PolicySource,
	ActuarialLob,
	TransactionInsurerCode,
	TransactionBranchCode,
	AccidentYear,
	CatCode,
	CededPolicyNumber,
	SUM(EarnPremUSD) as GroupEarnedPremUSD,
	SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD
INTO
	#IBNR_Current_WorkTable_GroupEarnings_US_CAT_BDA_CededPolicy
FROM
	IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy(NOLOCK)
GROUP BY
	PolicySource,
	ActuarialLOB,	
	TransactionInsurerCode,
	TransactionBranchCode,
	AccidentYear,
	CatCode,
	CededPolicyNumber

UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy
SET
	GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
	GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
FROM
	IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_US_CAT_BDA_CededPolicy T2 ON
		T1.PolicySource=T2.PolicySource AND
		T1.ActuarialLOB=T2.ActuarialLOB AND
		T1.AccidentYear=T2.AccidentYear AND
		T1.CatCode=T2.CatCode AND
		T1.TransactionInsurerCode=t2.TransactionInsurerCode AND
		T1.TransactionBranchCode=t2.TransactionBranchCode AND
		T1.CededPolicyNumber=t2.CededPolicyNumber


-- Remove any records from the table that are not part of the CAT allocation
DELETE IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy WHERE CatCode IS NULL






-- Update the L04 to match the Cat Code
UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA
SET 
	L04=L4
FROM
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default

UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy
SET 
	L04=L4
FROM
	IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default


UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT
SET 
	L04=L4
FROM
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default

UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
SET 
	L04=L4
FROM
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default



UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 


UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 



UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 


UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 


-- OC Calculation
UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END

UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END

UPDATE 
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END

UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END



--------------------------------------------------------------
-- FIX L03 codes for Property that had the T2 remapped
--------------------------------------------------------------

UPDATE
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA
SET	
	L03=L3_Lookup.L3
FROM IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA Main
OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping ('P1',Main.Sun_T2_Code,Main.TransactionInsurerCode,Main.TransactionBranchCode,Main.Sun_T1_Code)) L3_Lookup
WHERE 
	Main.L03<>L3_Lookup.L3 COLLATE database_default
	AND Main.Sun_T2_Code IN ('GEN','ENER','INT','FGP')


UPDATE
	IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT
SET	
	L03=L3_Lookup.L3
FROM IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT Main
OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping ('P1',Main.Sun_T2_Code,Main.TransactionInsurerCode,Main.TransactionBranchCode,Main.Sun_T1_Code)) L3_Lookup
WHERE 
	Main.L03<>L3_Lookup.L3 COLLATE database_default
	AND Main.Sun_T2_Code IN ('GEN','ENER','INT','FGP')


UPDATE
	IBNR.WORK.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
SET	
	L03=L3_Lookup.L3
FROM IBNR.WORK.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber Main
OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping ('P1',Main.Sun_T2_Code,Main.TransactionInsurerCode,Main.TransactionBranchCode,Main.Sun_T1_Code)) L3_Lookup
WHERE 
	Main.L03<>L3_Lookup.L3 COLLATE database_default
	AND Main.Sun_T2_Code IN ('GEN','ENER','INT','FGP')

UPDATE
	IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy
SET	
	L03=L3_Lookup.L3
FROM IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy Main
OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping ('P1',Main.Sun_T2_Code,Main.TransactionInsurerCode,Main.TransactionBranchCode,Main.Sun_T1_Code)) L3_Lookup
WHERE 
	Main.L03<>L3_Lookup.L3 COLLATE database_default
	AND Main.Sun_T2_Code IN ('GEN','ENER','INT','FGP')


	
SELECT * INTO #IBNR_Current_WorkTable_US_CAT_Combined FROM IBNR.WORK.IBNR_Current_WorkTable_Genius_US_CAT (NOLOCK)  
UNION ALL 
SELECT * FROM IBNR.WORK.IBNR_Current_WorkTable_US_CAT_BDA(NOLOCK)
UNION ALL 
SELECT * FROM IBNR.WORK.IBNR_Current_WorkTable_US_CAT_CededPolicyNumber(NOLOCK)
UNION ALL 
SELECT * FROM IBNR.work.IBNR_Current_WorkTable_US_CAT_BDA_CededPolicy(NOLOCK)


--DECLARE @Format_Period VARCHAR(10)=SUBSTRING(@Period,1,4) + '/' + SUBSTRING(@Period,6,2)


-- ALAE/LOSS UPDATE FOR US Stat Reporting Fields	
-- Loss Picks for Genius US
	UPDATE 
		#IBNR_Current_WorkTable_US_CAT_Combined
	SET
		LossPercentage=T2.LossPickLossPercent,
		AlaePercentage=T2.LossPickALAEPercent,
		GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
		GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
		CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
		CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
	FROM
		#IBNR_Current_WorkTable_US_CAT_Combined T1 INNER JOIN
		IBNR.dbo.LossPick T2 ON
			T1.Sun_T1_Code=T2.LossPickT1Code collate database_default AND
			T1.Sun_T2_code=T2.LossPickT2Code collate database_default AND
			LossPickSource='GENIUS US' AND 
			@Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod 
	--removed the where clause and added to join condition (IBNR Refactor)
	--WHERE
	--	LossPickSource='GENIUS US' 
	--	and @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  

-- Canada specfic loss picks
UPDATE 
	#IBNR_Current_WorkTable_US_CAT_Combined
SET
	LossPercentage=T2.LossPickLossPercent,
	AlaePercentage=T2.LossPickALAEPercent,
	GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
	GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
	CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
	CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
FROM
	#IBNR_Current_WorkTable_US_CAT_Combined T1 INNER JOIN
	IBNR.dbo.LossPick T2 ON
		T1.ActuarialLOB=T2.ActuarialLOB 
		AND LossPickSource='CANADA' AND T1.RiskLocationCountry='Canada' and T1.TransactionInsurerCode='DNA'
		AND @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
--removed the where clause and added to join condition (IBNR Refactor)
--WHERE
--	LossPickSource='CANADA' AND T1.RiskLocationCountry='Canada' and T1.TransactionInsurerCode='DNA'
--	AND @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  


-- Override specfic loss picks 
UPDATE 
	#IBNR_Current_WorkTable_US_CAT_Combined
SET
	LossPercentage=T2.LossPickLossPercent,
	AlaePercentage=T2.LossPickALAEPercent,
	GrossAlaeIBNR=GrossIBNR * T2.LossPickALAEPercent,
	GrossLossIBNR=GrossIBNR * T2.LossPickLossPercent,
	CededLOSSIBNR=CededIBNR * T2.LossPickLossPercent,
	CededALAEIBNR=CededIBNR * T2.LossPickALAEPercent
FROM
	#IBNR_Current_WorkTable_US_CAT_Combined T1 INNER JOIN
	IBNR.dbo.LossPick T2 ON
		T1.ActuarialLOB=T2.ActuarialLOB 
		AND LossPickSource='OVERRIDE' 
		AND @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod 
--removed the where clause and added to join condition (IBNR Refactor)
--WHERE
--	LossPickSource='OVERRIDE' 
--	AND @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  




--DECLARE @AllocationSourceID TINYINT
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource(NOLOCK) WHERE AllocationSource='US Cat'
SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))
SELECT @AllocationSourceID,@AllocationSourceChar

-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
EXEC admin.spCreatPartitionWorkTables 'USCAT' -- No spaces allowed, the proc will remove them

-- Swap any existing data from this partition out
DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
DECLARE @create_constraint_sql NVARCHAR(2000) 
DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
-- Determine the Partition Key
SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  

	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_USCAT_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_USCAT_IN
		DROP CONSTRAINT IBNR_History_Swap_USCAT_PartitionKey
	END	


	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_USCAT_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_USCAT_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

		
	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_USCAT_OUT



PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

INSERT INTO
	IBNR.work.IBNR_History_Swap_USCAT_IN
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
		FinProdGroupID,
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
		MapFinProd.FinProdGroupID,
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
		1 AS CatAllocation, 
		CatCode,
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
		#IBNR_Current_WorkTable_US_CAT_Combined Main(NOLOCK) INNER JOIN
		IBNR.map.TransactionInsurer Insurer(NOLOCK) ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  INNER JOIN
		IBNR.map.TransactionBranch Branch(NOLOCK) ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  INNER JOIN
		IBNR.map.PolicySource PS (NOLOCK)ON Main.PolicySource=PS.PolicySource  COLLATE database_default  INNER JOIN
		IBNR.map.SunT1Code SunT1(NOLOCK) ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default  INNER JOIN
		IBNR.map.SunT2Code SunT2(NOLOCK) ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default  INNER JOIN
		IBNR.map.ActuarialLob ActLob(NOLOCK) ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionASLOB ASLOB(NOLOCK) ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionLOB LOB(NOLOCK) ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.StateCode MapState(NOLOCK) ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.OnShoreFlag MapOnShore(NOLOCK) ON Main.StateCode=MapOnShore.OnShoreFlag  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.CededPolicy MapCedPol(NOLOCK) ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Participant MapPart(NOLOCK) ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry(NOLOCK) ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country RiskCountry(NOLOCK) ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.FinProdGroup MapFinProd(NOLOCK) ON Main.FinProdGroup=MapFinProd.FinProdGroup  COLLATE database_default  
	WHERE
		GrossIBNR<>0 or CededIBNR<>0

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

-- The partition for US cat isn't specfic to a policy source so both Dragon and Genius exist on the same partition
-- we need to ensure any existing US CAT allocations on the OUT partition as included in the swap IN table as well	
	DECLARE @PolicySource_Inclusion TINYINT
	SELECT @PolicySource_Inclusion=PolicySourceID FROM IBNR.map.PolicySource WHERE PolicySource='DRAGON'

	INSERT INTO
		IBNR.work.IBNR_History_Swap_USCAT_IN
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
			FinProdGroupID,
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
			FinProdGroupID,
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
			work.IBNR_History_Swap_USCAT_OUT (NOLOCK)
		WHERE
			AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion
			OR 
			PolicySourceID=@PolicySource_Inclusion
	PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 
	



	ALTER TABLE work.IBNR_History_Swap_USCAT_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 
	PRINT 'END US CAT Partition Switch:' +  CAST(GETDATE() as VARCHAR(100)) 


PRINT 'End Insert:' +  CAST(GETDATE() as VARCHAR(100)) 


END	
						
