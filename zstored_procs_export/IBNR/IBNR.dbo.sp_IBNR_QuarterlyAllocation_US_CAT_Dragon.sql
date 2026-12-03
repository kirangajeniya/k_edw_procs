-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_US_CAT_Dragon



-- sp_IBNR_QuarterlyAllocation_US_CAT_Dragon '2019006',0  -- 1730
CREATE PROCEDURE dbo.sp_IBNR_QuarterlyAllocation_US_CAT_Dragon
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT =0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_US_CAT_Dragon
	**		Desc:	Allocation process for US CAT 
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2018-03-09	Gray Eastaugh	Initial verstion
			2019-0313	Gray Eastaugh	Update to include AWW into US Dragon Cat
			2019-80-30	Gray Eastaugh	Update to reesolve earned ceded prem orig currency summing
	******************************************************************************/

BEGIN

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
		IBNR.dbo.Adjustments_Qtr_US_CAT T5 LEFT OUTER JOIN 
		SRC_DRW_DB.dbo.DW_ALLOC_MAPPING_TABLE T4 
			ON T5.Adj_Qtr_Reserve_Group=T4.RESERVEGROUP     
	WHERE      
		T5.PolicySource='DRAGON' 
		AND T5.Adj_Qtr_Period=@Period_ITD 
		AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		AND (adj_qtr_gross_IBNR<>0 or adj_Qtr_ceded_IBNR <>0)
		AND ISNULL(T5.Insurer,'-9999') NOT IN ('AWAC','AWSW','AWAL')
		AND ISNULL(T5.Adj_Qtr_Branch,'-9999') NOT IN ('BDA','BERMUDA','LLYBDA')
		AND ISNULL(T5.CededPolicyNumber,'Uncoded')='Uncoded'

-- Target allocation to specific ceded policy numbers
	SELECT DISTINCT 
		Adj_Qtr_Accident_Year,
		StateCode, 
		ASLOB, 
		Adj_Qtr_Reserve_Group,
		CATCODE,
		T5.CededPolicyNumber,
		Adj_Qtr_Gross_IBNR,
		Adj_Qtr_Ceded_IBNR
	INTO	-- select * from
		#tmpADJCededPolicy
	FROM 
		IBNR.dbo.Adjustments_Qtr_US_CAT T5 LEFT OUTER JOIN 
		SRC_DRW_DB.dbo.DW_ALLOC_MAPPING_TABLE T4 
			ON T5.Adj_Qtr_Reserve_Group=T4.RESERVEGROUP     
	WHERE      
		T5.PolicySource='DRAGON' 
		AND T5.Adj_Qtr_Period=@Period_ITD 
		AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		AND (adj_qtr_gross_IBNR<>0 or adj_Qtr_ceded_IBNR <>0)
		AND ISNULL(T5.Insurer,'-9999') NOT IN ('AWAC','AWSW','AWAL')
		AND ISNULL(T5.Adj_Qtr_Branch,'-9999') NOT IN ('BDA','BERMUDA','LLYBDA')
		AND ISNULL(T5.CededPolicyNumber,'Uncoded')<>'Uncoded'



-- Check to see if the work.EarnedPremiumSummary needs to be rebuilt
	DECLARE @PeriodInt INT = CAST(@Period AS INT)
	EXEC IBNR.admin.spBuildEarnedSummary @PeriodINT


PRINT 'Start EP:' +  CAST(GETDATE() as VARCHAR(100)) 

SELECT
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
INTO
	#IBNR_Current_WorkTable_US_CAT
FROM
	 IBNR.work.EarnedPremiumSummary Earn INNER JOIN
	#tmpADJ ADJ 
		ON 
		Earn.ActuarialLob=ADJ.Adj_Qtr_Reserve_Group COLLATE database_default AND
		Earn.AccidentYear=ADJ.Adj_Qtr_Accident_Year 
		AND ADJ.ASLOB=Earn.TransactionASLOB  COLLATE database_default
		AND ADJ.StateCode=Earn.StateCode  COLLATE DATABASE_DEFAULT
WHERE 
	PolicySource='DRAGON'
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


	DELETE #IBNR_Current_WorkTable_US_CAT WHERE EarnPremUSD=0 AND EarnCededPremUSD=0 


-- Targetted Ceded Policy 

SELECT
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
INTO
	#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
FROM
	IBNR.work.EarnedPremiumSummary Earn INNER JOIN
	#tmpADJCededPolicy ADJ 
		ON 
		Earn.ActuarialLob=ADJ.Adj_Qtr_Reserve_Group COLLATE database_default AND
		Earn.AccidentYear=ADJ.Adj_Qtr_Accident_Year 
		AND ADJ.ASLOB=Earn.TransactionASLOB  COLLATE database_default
		AND ADJ.StateCode=Earn.StateCode  COLLATE DATABASE_DEFAULT
		AND ADJ.CededPolicyNumber = Earn.CededPolicyNumber
WHERE
	Earn.PolicySource='DRAGON'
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


	DELETE #IBNR_Current_WorkTable_US_CAT_CededPolicyNumber WHERE EarnCededPremUSD=0



PRINT 'End EP:' +  CAST(GETDATE() as VARCHAR(100)) 


-- Remove extra rows from the cross join that aren't valid (different AY/Cat Code combo)
	DELETE #IBNR_Current_WorkTable_US_CAT FROM
		#IBNR_Current_WorkTable_US_CAT T1 LEFT OUTER JOIN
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
	#IBNR_Current_WorkTable_US_CAT 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	#IBNR_Current_WorkTable_US_CAT Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode 
WHERE
	CedEx.AllocationSource LIKE '%US CAT%'			

-- Specific ceded policy  

UPDATE 
	#IBNR_Current_WorkTable_US_CAT 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	#IBNR_Current_WorkTable_US_CAT Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
WHERE
	CedEx.AllocationSource LIKE '%US CAT%'			
	AND CedEx.TransactionInsurerCode='All'
	AND CedEx.ParticipantCode = 'All'

---- End ceded allocation exclusions


	-- Allocation Exclusions 
	DECLARE @AllocationExclusionSQL NVARCHAR(3000)=''
	DECLARE @RowID INT =0
	SELECT * INTO #tmpAllocExclusions FROM IBNR.admin.AllocationExclusions WHERE AllocationSource='US CAT Dragon'

	WHILE EXISTS (SELECT * FROM #tmpAllocExclusions)
		BEGIN
			SELECT TOP 1 @AllocationExclusionSQL=ExclusionClause, @RowID=AllocationExclusionID FROM #tmpAllocExclusions
			EXEC sp_executesql @AllocationExclusionSQL
			DELETE #tmpAllocExclusions where AllocationExclusionID=@RowID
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
		#IBNR_Current_WorkTable_US_CAT
	GROUP BY
		PolicySource,
		ActuarialLOB,	
		TransactionASLOB,
		StateCode,
		AccidentYear,
		CatCode

	UPDATE 
		#IBNR_Current_WorkTable_US_CAT
	SET
		GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
		GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
	FROM
		#IBNR_Current_WorkTable_US_CAT T1 INNER JOIN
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
		#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
	GROUP BY
		PolicySource,
		ActuarialLOB,	
		TransactionASLOB,
		StateCode,
		AccidentYear,
		CatCode,
		CededPolicyNumber

	UPDATE 
		#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
	SET
		GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
		GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
	FROM
		#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber T1 INNER JOIN
		#IBNR_Current_WorkTable_GroupEarnings_US_CAT_CededPolicyNumber T2 ON
			T1.PolicySource=T2.PolicySource AND
			T1.ActuarialLOB=T2.ActuarialLOB AND
			T1.AccidentYear=T2.AccidentYear AND
			T1.CatCode=T2.CatCode AND
			T1.StateCode=t2.StateCode AND
			T1.TransactionASLOB=T2.TransactionASLOB AND
			ISNULL(T1.CededPolicyNumber,'Uncoded')=T2.CededPolicyNumber


-- Remove any records from the table that are not part of the CAT allocation
DELETE #IBNR_Current_WorkTable_US_CAT WHERE CatCode IS NULL



UPDATE 
	#IBNR_Current_WorkTable_US_CAT
SET 
	L04=L4
FROM
	#IBNR_Current_WorkTable_US_CAT MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default

UPDATE 
	#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
SET 
	L04=L4
FROM
	#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default



UPDATE 
	#IBNR_Current_WorkTable_US_CAT
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 


UPDATE 
	#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 




-- OC Calculation
UPDATE 
	#IBNR_Current_WorkTable_US_CAT 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END

UPDATE 
	#IBNR_Current_WorkTable_US_CAT_CededPolicyNumber 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END


--------------------------------------------------------------
-- FIX L03 codes for Property that had the T2 remapped
--------------------------------------------------------------

UPDATE
	#IBNR_Current_WorkTable_US_CAT
SET	
	L03=L3_Lookup.L3
FROM #IBNR_Current_WorkTable_US_CAT Main
OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping ('P1',Main.Sun_T2_Code,Main.TransactionInsurerCode,Main.TransactionBranchCode,Main.Sun_T1_Code)) L3_Lookup
WHERE 
	Main.L03<>L3_Lookup.L3 COLLATE database_default
	AND Main.Sun_T2_Code IN ('GEN','ENER','INT','FGP')



	SELECT * INTO #IBNR_Current_WorkTable_US_CAT_Combined FROM 
	#IBNR_Current_WorkTable_US_CAT  UNION ALL 
	SELECT * FROM #IBNR_Current_WorkTable_US_CAT_CededPolicyNumber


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
	WHERE
		LossPickSource='DRAGON'
		and @Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  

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
	WHERE
		LossPickSource='CANADA' AND T1.RiskLocationCountry='Canada' and T1.TransactionInsurerCode='DNA'
		and @Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  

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
	WHERE
		LossPickSource='OVERRIDE' 
		and @Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  



DECLARE @AllocationSourceID TINYINT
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
		#IBNR_Current_WorkTable_US_CAT_Combined Main INNER JOIN
		IBNR.map.TransactionInsurer Insurer ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  INNER JOIN
		IBNR.map.TransactionBranch Branch ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  INNER JOIN
		IBNR.map.PolicySource PS ON Main.PolicySource=PS.PolicySource  COLLATE database_default  INNER JOIN
		IBNR.map.SunT1Code SunT1 ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default  INNER JOIN
		IBNR.map.SunT2Code SunT2 ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default  INNER JOIN
		IBNR.map.ActuarialLob ActLob ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionASLOB ASLOB ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionLOB LOB ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.StateCode MapState ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.OnShoreFlag MapOnShore ON Main.StateCode=MapOnShore.OnShoreFlag  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.CededPolicy MapCedPol ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Participant MapPart ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country RiskCountry ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.FinProdGroup MapFinProd ON Main.FinProdGroup=MapFinProd.FinProdGroup  COLLATE database_default  
	WHERE
		GrossIBNR<>0 or CededIBNR<>0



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
			work.IBNR_History_Swap_USCAT_OUT 
		WHERE
			AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion
			OR 
			PolicySourceID=@PolicySource_Inclusion
	PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 
	



	ALTER TABLE work.IBNR_History_Swap_USCAT_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 
	PRINT 'END US CAT Partition Switch:' +  CAST(GETDATE() as VARCHAR(100)) 


PRINT 'End Insert:' +  CAST(GETDATE() as VARCHAR(100)) 


END	
						


