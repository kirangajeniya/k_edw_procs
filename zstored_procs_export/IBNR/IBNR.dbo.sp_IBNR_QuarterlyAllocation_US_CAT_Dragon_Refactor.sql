-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_US_CAT_Dragon_Refactor




CREATE PROCEDURE [dbo].[sp_IBNR_QuarterlyAllocation_US_CAT_Dragon_Refactor]
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT =0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_US_CAT_Dragon_Refactor	**		Desc:	Allocation process for US CAT 
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2018-03-09	Gray Eastaugh	Initial version
			2019-0313	Gray Eastaugh	Update to include AWW into US Dragon Cat
			2019-80-30	Gray Eastaugh	Update to reesolve earned ceded prem orig currency summing
			2024-10-21	Infosys			Modified the SP to optimize the execution time
	******************************************************************************/

BEGIN
---Refreshing the views (IBNR Refactor)
---Added the views to avoid fetching data at run time  (IBNR Refactor)

EXEC sys.sp_refreshview 'dbo.VW_IBNR_ADJCededpolicy_US_CAT_DRAGON'; 
-- US CAT IBNR PROCESS

DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)


-- Create temp list of ADJ table
	SELECT DISTINCT 
		Adj_Qtr_Accident_Year,
		StateCode, 
		ASLOB, 
		Adj_Qtr_Reserve_Group,
		CATCODE,
		Adj_Qtr_Gross_IBNR,
		Adj_Qtr_Ceded_IBNR
	INTO 
		#tmpADJ
	FROM 
		VW_IBNR_ADJCededpolicy_US_CAT_DRAGON --View(IBNR Refactor)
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
	INTO	-- select * from
		#tmpADJCededPolicy
	FROM 
		 VW_IBNR_ADJCededpolicy_US_CAT_DRAGON--Same View utilization (IBNR Refactor)  
			 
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
IF EXISTS(SELECT 1 FROM IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon)
BEGIN SET @WorktablePopulatedFlag = 1
END
ELSE IF NOT EXISTS(SELECT 1 FROM IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon)
BEGIN SET @WorktablePopulatedFlag = 0
END

SET @ForceRebuild=	CASE WHEN @WorktablePopulatedFlag = 0 THEN 1 
						 WHEN @LastBuildEDW < @LastBuildIBNR THEN 0
						 ELSE 1
					END

IF @ForceRebuild=1 
BEGIN

IF EXISTS( SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_Wk_US_CAT_Dragon')
DROP INDEX IDX_Wk_US_CAT_Dragon ON IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon;

TRUNCATE TABLE IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon ;

INSERT INTO IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon 
SELECT
	@Period AS WorkPeriod,
	SunPeriod,
	PolicySource,
	PolicyNumber,
	PolicyYear,
	ActuarialLOB,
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
	AssumedDirectFlag,
	CAST(CatCode as VARCHAR(20)) as CatCode,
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
	AwwFlag,
	MasterAffiliateFlag,
	AFFILIATE_BRANCH_CD,
	AFFILIATE_DEPT_CD,
	AFFILIATE_GL_T1CODE,
	CAST(0 as FLOAT) as GrossLossRatio,
	CAST(0 as FLOAT) as GrossIbnrOrigCur ,
	CAST(0 as FLOAT) as CededLossRatio,
	CAST(0 as FLOAT) as CededIbnrOrigCur
--INTO
--	#IBNR_Current_WorkTable_US_CAT
FROM
	 IBNR.work.EarnedPremiumSummary Earn(NOLOCK) INNER JOIN
	#tmpADJ ADJ 
		ON 
		Earn.ActuarialLob=ADJ.Adj_Qtr_Reserve_Group COLLATE database_default AND
		Earn.AccidentYear=ADJ.Adj_Qtr_Accident_Year 
		AND ADJ.ASLOB=Earn.TransactionASLOB  COLLATE database_default
		AND ADJ.StateCode=Earn.StateCode  COLLATE DATABASE_DEFAULT
		AND PolicySource='DRAGON'
-- Removing the where clause and moved with join conditions (IBNR Refactor)
--WHERE 
--  PolicySource='DRAGON'
GROUP BY
	SunPeriod,
	PolicySource,
	PolicyNumber,
	PolicyYear,
	ActuarialLOB,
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
	AssumedDirectFlag,
	CAST(CatCode as VARCHAR(20)),
	ParticipantCode,
	CededPolicyNumber,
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
	GD1,
	AwwFlag,
	MasterAffiliateFlag,
	AFFILIATE_BRANCH_CD,
	AFFILIATE_DEPT_CD,
	AFFILIATE_GL_T1CODE,
	CAST(Adj_Qtr_Gross_IBNR as FLOAT),
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT);

	DELETE IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon WHERE EarnPremUSD=0 AND EarnCededPremUSD=0 

	IF NOT EXISTS( SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_Wk_US_CAT_Dragon')
	CREATE NONCLUSTERED  COLUMNSTORE INDEX IDX_Wk_US_CAT_Dragon ON IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon (ActuarialLob,AccidentYear) 

-- Targetted Ceded Policy 

IF  EXISTS( SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_Wk_US_CAT_Dragon_CededPolicyNumber')
DROP INDEX 	IDX_Wk_US_CAT_Dragon_CededPolicyNumber ON IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber ;

TRUNCATE TABLE IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber ;

INSERT INTO IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber 
SELECT
	@Period AS WorkPeriod,
	SunPeriod,
	PolicySource,
	PolicyNumber,
	PolicyYear,
	Earn.ActuarialLOB,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	Earn.Sun_T1_Code,
	Earn.Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	FinProdGroup,
	Earn.TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag,
	CAST(CatCode as VARCHAR(20)) as CatCode,
	Earn.ParticipantCode,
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
	Earn.Sol2Key,
	Earn.AssuredCountry,
	Earn.RiskLocationCountry,
	Earn.TransactionLob,
	CAST(0 as  decimal(4,3)) as AlaePercentage,
	CAST(0 as  decimal(4,3)) as LossPercentage,
	CAST(0 as MONEY) GrossAlaeIBNR,
	CAST(0 as MONEY) CededAlaeIBNR,
	CAST(0 as MONEY) GrossLossIBNR,
	CAST(0 as MONEY) CededLossIBNR,
	Earn.OrigCurCode,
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
	AwwFlag,
	MasterAffiliateFlag,
	AFFILIATE_BRANCH_CD,
	AFFILIATE_DEPT_CD,
	AFFILIATE_GL_T1CODE,
	CAST(0 as FLOAT) as GrossLossRatio,
	CAST(0 as FLOAT) as GrossIbnrOrigCur ,
	CAST(0 as FLOAT) as CededLossRatio,
	CAST(0 as FLOAT) as CededIbnrOrigCur
--INTO
--	#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
FROM
	
	#tmpADJCededPolicy ADJ(NOLOCK)   INNER JOIN
	IBNR.work.EarnedPremiumSummary Earn(NOLOCK)
		ON 
		Earn.ActuarialLob=ADJ.Adj_Qtr_Reserve_Group COLLATE database_default AND
		Earn.AccidentYear=ADJ.Adj_Qtr_Accident_Year 
		AND ADJ.ASLOB=Earn.TransactionASLOB  COLLATE database_default
		AND ADJ.StateCode=Earn.StateCode  COLLATE DATABASE_DEFAULT
		AND ADJ.CededPolicyNumber = Earn.CededPolicyNumber
		AND Earn.PolicySource='DRAGON'
-- Removing the where clause and moved with join conditions (IBNR Refactor)
--WHERE 
	 --Earn.PolicySource='DRAGON'	
GROUP BY
	SunPeriod,
	PolicySource,
	PolicyNumber,
	PolicyYear,
	Earn.ActuarialLOB,
	Earn.TransactionInsurerCode,
	Earn.TransactionBranchCode,
	Earn.Sun_T1_Code,
	Earn.Sun_T2_Code,
	Earn.AccidentYear,
	Earn.TransactionASLOB,
	Earn.StateCode,
	FinProdGroup,
	Earn.TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag,
	CAST(CatCode as VARCHAR(20)),
	Earn.ParticipantCode,
	Earn.CededPolicyNumber,
	CAST(Adj_Qtr_Ceded_IBNR as FLOAT),
	Earn.Sol2Key,
	Earn.AssuredCountry,
	Earn.RiskLocationCountry,
	Earn.TransactionLob,
	Earn.OrigCurCode,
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
	GD1,
	AwwFlag,
	MasterAffiliateFlag,
	AFFILIATE_BRANCH_CD,
	AFFILIATE_DEPT_CD,
	AFFILIATE_GL_T1CODE

	DELETE IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber WHERE EarnCededPremUSD=0

IF NOT EXISTS( SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_Wk_US_CAT_Dragon_CededPolicyNumber')
CREATE NONCLUSTERED COLUMNSTORE INDEX 	IDX_Wk_US_CAT_Dragon_CededPolicyNumber ON IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber(ActuarialLob,AccidentYear ) ;

PRINT 'End EP:' +  CAST(GETDATE() as VARCHAR(100)) 


-- Remove extra rows from the cross join that aren't valid (different AY/Cat Code combo)
	DELETE IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon FROM
		IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon T1 LEFT OUTER JOIN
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
	IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode
		AND CedEx.AllocationSource LIKE '%US CAT%'
-- Removing the where clause and moved with join conditions (IBNR Refactor)
--WHERE
	--CedEx.AllocationSource LIKE '%US CAT%'			

-- Specific ceded policy  

UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
	AND CedEx.AllocationSource LIKE '%US CAT%'			
	AND CedEx.TransactionInsurerCode='All'
	AND CedEx.ParticipantCode = 'All'
--Removing the where clause and moved with join conditions (IBNR Refactor)
--WHERE
	--CedEx.AllocationSource LIKE '%US CAT%'			
	--AND CedEx.TransactionInsurerCode='All'
	--AND CedEx.ParticipantCode = 'All'

---- End ceded allocation exclusions


	-- Allocation Exclusions 
	DECLARE @AllocationExclusionSQL NVARCHAR(3000)=''
	DECLARE @RowID INT =0
	SELECT * INTO #tmpAllocExclusions	FROM IBNR.admin.AllocationExclusions_rf WHERE AllocationSource='US CAT Dragon'

	WHILE EXISTS (SELECT * FROM #tmpAllocExclusions)
		BEGIN
			SELECT TOP 1 @AllocationExclusionSQL=ExclusionClause, @RowID=AllocationExclusionID FROM #tmpAllocExclusions
			EXEC sp_executesql @AllocationExclusionSQL
			DELETE #tmpAllocExclusions where AllocationExclusionID=@RowID
		END

END
ELSE IF @ForceRebuild=0
-- Added logic to update the existing data if it holds the current quarter data (IBNR Refactor)
BEGIN

	UPDATE WK
	SET WK.GroupTotal_GrossIBNR = CAST(ADJ.Adj_Qtr_Gross_IBNR as FLOAT) ,
		WK.GroupTotal_CededIBNR = CAST(ADJ.Adj_Qtr_Ceded_IBNR as FLOAT) 
	FROM IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon WK INNER JOIN 
	#tmpADJ ADJ 
		ON 
		WK.ActuarialLob=ADJ.Adj_Qtr_Reserve_Group COLLATE database_default AND
		WK.AccidentYear=ADJ.Adj_Qtr_Accident_Year 
		AND ADJ.ASLOB=WK.TransactionASLOB  COLLATE database_default
		AND ADJ.StateCode=WK.StateCode  COLLATE DATABASE_DEFAULT
		AND PolicySource='DRAGON'
		AND WK.catcode = ADJ.CATCODE
		AND WK.GroupTotal_GrossIBNR <> CAST(ADJ.Adj_Qtr_Gross_IBNR as FLOAT) 
		AND WK.GroupTotal_CededIBNR <> CAST(ADJ.Adj_Qtr_Ceded_IBNR as FLOAT)

	UPDATE WK
	SET WK.GroupTotal_CededIBNR = CAST(ADJ.Adj_Qtr_Ceded_IBNR as FLOAT)  
	FROM IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber WK INNER JOIN
	#tmpADJCededPolicy ADJ(NOLOCK) 
		ON 
		WK.ActuarialLob=ADJ.Adj_Qtr_Reserve_Group COLLATE database_default AND
		WK.AccidentYear=ADJ.Adj_Qtr_Accident_Year 
		AND ADJ.ASLOB=WK.TransactionASLOB  COLLATE database_default
		AND ADJ.StateCode=WK.StateCode  COLLATE DATABASE_DEFAULT
		AND ADJ.CededPolicyNumber = WK.CededPolicyNumber
		AND WK.PolicySource='DRAGON'
		AND WK.catcode = ADJ.CATCODE
		AND WK.GroupTotal_GrossIBNR <> CAST(ADJ.Adj_Qtr_Gross_IBNR as FLOAT) 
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
		IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon(NOLOCK)
	GROUP BY
		PolicySource,
		ActuarialLOB,	
		TransactionASLOB,
		StateCode,
		AccidentYear,
		CatCode

	UPDATE 
		IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon
	SET
		GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
		GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
	FROM
		IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon T1 INNER JOIN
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
	INTO  -- select * from #IBNR_Current_WorkTable_GroupEarnings_US_CAT_CededPolicyNumber order by 1,2,3,4,5,6 
		#IBNR_Current_WorkTable_GroupEarnings_US_CAT_CededPolicyNumber
	FROM
		IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber(NOLOCK)
	GROUP BY
		PolicySource,
		ActuarialLOB,	
		TransactionASLOB,
		StateCode,
		AccidentYear,
		CatCode,
		CededPolicyNumber

	UPDATE 
		IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber
	SET
		GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
		GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
	FROM
		IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber T1 INNER JOIN
		#IBNR_Current_WorkTable_GroupEarnings_US_CAT_CededPolicyNumber T2 ON
			T1.PolicySource=T2.PolicySource AND
			T1.ActuarialLOB=T2.ActuarialLOB AND
			T1.AccidentYear=T2.AccidentYear AND
			T1.CatCode=T2.CatCode AND
			T1.StateCode=t2.StateCode AND
			T1.TransactionASLOB=T2.TransactionASLOB AND
			ISNULL(T1.CededPolicyNumber,'Uncoded')=T2.CededPolicyNumber


-- Remove any records from the table that are not part of the CAT allocation
DELETE IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon WHERE CatCode IS NULL



UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon
SET 
	L04=L4
FROM
	IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default

UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber
SET 
	L04=L4
FROM
	IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default



UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 


UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 




-- OC Calculation
UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END

UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END


--------------------------------------------------------------
-- FIX L03 codes for Property that had the T2 remapped
--------------------------------------------------------------

UPDATE
	IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon
SET	
	L03=L3_Lookup.L3
FROM IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon Main
OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping ('P1',Main.Sun_T2_Code,Main.TransactionInsurerCode,Main.TransactionBranchCode,Main.Sun_T1_Code)) L3_Lookup
WHERE 
	Main.L03<>L3_Lookup.L3 COLLATE database_default
	AND Main.Sun_T2_Code IN ('GEN','ENER','INT','FGP')



	SELECT * INTO #IBNR_Current_WorkTable_US_CAT_Combined FROM 
	IBNR.work.IBNR_Current_WorkTable_US_CAT_Dragon  UNION ALL 
	SELECT * FROM IBNR.work.IBNR_Current_WorkTable_US_CAT_DRAGON_CededPolicyNumber


-- Loss Picks for Dragon  
DECLARE @Format_Period VARCHAR(10)=SUBSTRING(@Period,1,4) + '/' + SUBSTRING(@Period,6,2)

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
			T1.FinProdGroup=T2.LossPickFinProdGroup collate database_default
		  AND LossPickSource='DRAGON'
		  AND @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod 

 -- Removed the where clause and added with join conditions above (IBNR Refactor)
	--WHERE
		--LossPickSource='DRAGON'
		--and @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  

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
		and LossPickSource='CANADA' AND T1.RiskLocationCountry='Canada' and T1.TransactionInsurerCode='DNA'
		and @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod 

	-- Removed the where clause and added with join conditions above (IBNR Refactor)
	--WHERE
		--LossPickSource='CANADA' AND T1.RiskLocationCountry='Canada' and T1.TransactionInsurerCode='DNA'
		--and @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  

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
		and LossPickSource='OVERRIDE' 
		and @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod 

	-- Removed the where clause and added with join conditions above (IBNR Refactor)
	--WHERE
		--LossPickSource='OVERRIDE' 
		--and @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  



--DECLARE @AllocationSourceID TINYINT
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='US Cat'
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
		CededIbnrOrigCur,
		AwwFlag,
		MasterAffiliateFlag,
		AFFILIATE_BRANCH_CD,
		AFFILIATE_DEPT_CD,
		AFFILIATE_GL_T1CODE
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
		CededIbnrOrigCur,
		AwwFlag,
		MasterAffiliateFlag,
		AFFILIATE_BRANCH_CD,
		AFFILIATE_DEPT_CD,
		AFFILIATE_GL_T1CODE
	FROM
		#IBNR_Current_WorkTable_US_CAT_Combined Main(NOLOCK) INNER JOIN
		IBNR.map.TransactionInsurer Insurer(NOLOCK) ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  INNER JOIN
		IBNR.map.TransactionBranch Branch (NOLOCK)ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  INNER JOIN
		IBNR.map.PolicySource PS(NOLOCK) ON Main.PolicySource=PS.PolicySource  COLLATE database_default  INNER JOIN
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
	SELECT @PolicySource_Inclusion=PolicySourceID FROM IBNR.map.PolicySource WHERE PolicySource='GENIUS'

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
			CededIbnrOrigCur,
			AwwFlag,
			MasterAffiliateFlag,
			AFFILIATE_BRANCH_CD,
			AFFILIATE_DEPT_CD,
			AFFILIATE_GL_T1CODE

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
			CededIbnrOrigCur,
			AwwFlag,
			MasterAffiliateFlag,
			AFFILIATE_BRANCH_CD,
			AFFILIATE_DEPT_CD,
			AFFILIATE_GL_T1CODE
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
						
