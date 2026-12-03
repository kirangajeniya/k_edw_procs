-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_INT_CAT_Key_OC_Refactor


-- sp_IBNR_QuarterlyAllocation_INT_CAT_Key_OC_Refactor '2024006',0
CREATE   PROC [dbo].[sp_IBNR_QuarterlyAllocation_INT_CAT_Key_OC_Refactor]
	@Period VARCHAR(10), 
	@AdhocAllocationFlag BIT =0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_INT_CAT_Key_OC_Refactor
	**		Desc:	Quarterly allocation for INT CAT
	**		Tables:  
				IBNR.dbo.IBNR_Current_WorkTable_INT_CAT
	**			IBNR.dbo.IBNR_Current_WorkTable_GroupEarnings_INT_CAT 
	
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/05/2011	Gray Eastaugh	Initial version
	**
	**		01/13/2013	Gray Eastaugh	Addition of Participant code	
	**		03/11/2013	Gray Eastaugh	Addition of Solvency 2 code
	**		03/26/2013	Gray Eastaugh	Removal of template code due to locking issues
	**		03/26/2013  Gray Eastaugh	Removal of proc template to prevent locking on ETL
	**		06/25/2013  Max Gluzman		Updated for AWW
			12/06/2013	Gray Eastaugh	Addition of CededPolicyNumber
			01/26/2014	Gray Eastaugh	Addition of transaction lob and participant name
			03/14/2014  Gray Eastaugyh	Addition of OnshoreFlag for Asian branches, removal of parameters no longer needed
			07-14-2014	Gray Eastaugh	Change to use new combined History table for Direct
			09/19/2014	Gray Eastaugh	Bermuda retro addition
			12/15/2014	Gray Eastaugh	Bermuda re-org addition for usbusinesstype
			04/23/2015	Gray Eastaugh	Change to use Key table
			06/15/2015	Gray Eastaugh	CHange to use partition switchng
			10/14/2015	Gray Eastaugh	Update to include GL6 fields and Orig Currency
			10/26/2015	Gray Eastaugh	Update to fix L04 for Cat codes
			01/12/2016	Gray Eastaugh	Fix for remapped T2 to fix L03 afterwards
			03/17/2016	Gray Eastaugh	Update to remove ceded allocation exceptions
			10/11/2016	Gray Eastaugh	Update to only include PRM TransactionRevCD from earnings
			11/06/2024  Infosys         Modified SP as part of optimization and Created Permanent table 
	******************************************************************************/

BEGIN

--SET NOCOUNT ON

/*	SELECT DISTINCT 
		PLCY_NBR, BRANCH_CD , INSRD_CD
	INTO 
		#tmpPolicyBranch  
	FROM 
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT 
	WHERE 
		BE_ID NOT LIKE 'D%'
*/

DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)


SELECT 
	Adj_Qtr_Reserve_Group as ActuarialLob,
	Adj_Qtr_Accident_Year as AccidentYear,
	Adj_Qtr_Gross_IBNR as GroupTotal_GrossIBNR,
	Adj_Qtr_Ceded_IBNR as GroupTotal_CededIBNR
INTO 
	#ActuarialIBNR
FROM

	IBNR.dbo.Adjustments_Qtr_INT_CAT 
WHERE
	PolicySource='GENIUS'
	AND Adj_Qtr_Period=@Period_ITD
	AND (Adj_Qtr_Gross_IBNR<>0 OR Adj_Qtr_Ceded_IBNR<>0)
	AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag

		SELECT DISTINCT 
		T1.PLCY_NBR , T1.BRANCH_CD  collate database_default BRANCH_CD, 
		T1.INSRD_CD  collate database_default INSRD_CD,
		ISNULL(T2.SIF_OIF,'') collate database_default as OnShoreFlag,
		D6.L6 AS L06
	INTO 
		#tmpPolicyBranch  
	FROM 
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT T1 INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_EDW T2 
			ON T1.PLCY_NBR=T2.PLCY_NBR INNER JOIN
		#ActuarialIBNR ActIBNR 
			ON T2.ACTUARIAL_LOB=ActIBNR.ActuarialLob collate database_default INNER JOIN
		DM_DataStandard.dbo.DirectL6Mapping D6 ON T1.BRANCH_CD= D6.branchcode COLLATE database_default


	SELECT DISTINCT PLCY_NBR collate database_default as CededPolicyNumber , 1 as BermudaRetroFlag INTO #BermudaRetro FROM EDW_PREPROD.dbo.MAP_POLICY_RI WHERE SpecialProcessingCode is not null


-- INT CAT IBNR PROCESS

--determine if worktable requires reload
DECLARE @AllocationSourceID TINYINT 
DECLARE @LastBuildIBNR SMALLDATETIME
DECLARE @LastBuildEDW SMALLDATETIME	
DECLARE @ForceRebuild SMALLINT

SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='INT CAT'
SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild WHERE AllocationSourceID=@AllocationSourceID and AdhocAllocationFlag = @AdhocAllocationFlag
SELECT TOP 1 @LastBuildEDW = ISNULL(process_end_datetime,'1987-10-08') FROM ETL.dbo.etl_controller WITH (NOLOCK) WHERE group_name='earnings' AND (is_active=1 OR active='Y') ORDER BY group_sequence_number DESC,process_sequence_number desc

SET @ForceRebuild=	CASE WHEN @LastBuildEDW < @LastBuildIBNR THEN 0 
						 ELSE 1
					END

IF @ForceRebuild=1 
BEGIN

		TRUNCATE TABLE IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY;
		
INSERT INTO IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY WITH (TABLOCK)
SELECT
	@Period as [SunPeriod],
	PolicySource,
	[Policy Number] as PolicyNumber,
	YEAR(EARN.[Inception Date]) as PolicyYear,
	Earn.ActuarialLOB as ActuarialLOB,
	CASE WHEN BDARetro.BermudaRetroFlag=1 THEN TransactionInsurerCode collate database_default ELSE  PolBranch.INSRD_CD collate database_default END as TransactionInsurerCode,
	--PolBranch.INSRD_CD collate database_default as TransactionInsurerCode,
	PolBranch.BRANCH_CD collate database_default as TransactionBranchCode,
	CASE 
		WHEN USBusinessType='International' THEN 'I'
		WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
		WHEN USBusinessType='Brokerage' THEN 'B'
		WHEN USBusinessType='Specialty' THEN 'S'
		WHEN USBusinessType='Reinsurance' THEN 'R'
		ELSE 'X' 
	END  as Sun_T1_Code,
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND PolicySource='DRAGON' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	collate database_default Sun_T2_Code,
	YEAR(Earn.[Accounting Period Date]) as AccidentYear,
	Earn.TransactionASLOB,
	RiskLocationStateCode as StateCode,
	CASE WHEN ISNUMERIC(earn.TransactionICP)=1 THEN CAST(earn.TransactionICP as MONEY) ELSE CAST (0 as MONEY) END as TransactionICP,
	LEFT(EARN.transactionICPFlag,1) AS TransactionICPFlag,
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
	WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
	WHEN Earn.AssumedDirectFlag IS NULL THEN '' 
	ELSE Earn.AssumedDirectFlag END as AssumedDirectFlag,
	CAST(CatCode as VARCHAR(20)) as CatCode,
	SUM([Earned Premium (USD)]) as EarnPremUSD,
	SUM([Earned Ceded Premium (USD)]) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_GrossIBNR,
	CAST(0 as FLOAT) as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as GrossIBNR,
	CAST(0 as FLOAT) as CededIBNR,
	[Participant Code] as ParticipantCode,
	solvency_II_regulatory_key as Sol2Key,
	ISNULL([Assured Country], '') AssuredCountry,
	ISNULL(RiskLocationCountry,'') RiskLocationCountry,
	Earn.CededPolicyNumber,
	LOB_CD as TransactionLob,
	[Participant Name] as ParticipantName,
	ISNULL(PolBranch.OnShoreFlag,'') as OnShoreFlag,
	OriginalCurrencyCode AS OrigCurCode,
	SUM([Earned Premium (Original)]) AS EarnPremOrigCur,
	SUM([Earned Ceded Premium (Original)]) AS EarnCededPremOrigCur,
	MBU,
	L01, 
	L02,
	L03,
	CAST(NULL AS VARCHAR(10)) as L04,
	L05,
	PolBranch.L06 AS L06, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L07,
	L08,
	L09,
	L10,
	GD1,
	CAST(0 as FLOAT) as GrossLossRatio,
	CAST(0 as FLOAT) as GrossIbnrOrigCur ,
	CAST(0 as FLOAT) as CededLossRatio,
	CAST(0 as FLOAT) as CededIbnrOrigCur

--Replaced temporary table with Permanent table (IBNR Refactor)
--INTO
--	#IBNR_Current_WorkTable_INT_CAT
FROM
	(
	SELECT T1.*, CatCode FROM 
		 AW_EDW.legacy.genius_earnings T1 INNER JOIN
		(SELECT DISTINCT PolicySource,Adj_Qtr_Reserve_Group, Adj_Qtr_Accident_Year,Insurer, Adj_Qtr_Branch ,CatCode --added column from cross join (IBNR Refactor)
			FROM Adjustments_Qtr_INT_CAT WHERE 
			PolicySource='GENIUS' AND Adj_Qtr_Period=@Period_ITD AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag) ADJ
		ON T1.AccountingPeriod <= @Period_ITD AND  
--Added [Earned Premium (USD)] <> 0 and [Earned Ceded Premium (USD)] <> 0 to restrict the unnecessary records (IBNR Refactor)		
		([Earned Premium (USD)] <> 0 OR [Earned Ceded Premium (USD)] <>0) AND
		T1.TransactionREVCD='PRM' AND ISNULL(AwwFlag,'N')='N' 
		AND T1.PolicySource=ADJ.PolicySource collate database_default AND
		T1.ActuarialLOB=ADJ.Adj_Qtr_Reserve_Group  collate database_default AND
		YEAR(T1.[Accounting Period Date])=ADJ.Adj_Qtr_Accident_Year collate database_default AND
		T1.TransactionInsurerCode=ADJ.Insurer collate database_default AND
		T1.TransactionBranchCode=ADJ.Adj_Qtr_Branch collate database_default
	--Replaced Where clause with join condition (IBNR Refactor)
	--WHERE T1.PolicySource='GENIUS'
	--) Earn CROSS JOIN
	--(SELECT DISTINCT CatCode FROM IBNR.dbo.Adjustments_Qtr_INT_CAT WHERE PolicySource='GENIUS'  AND Adj_Qtr_Period=@Period_ITD AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag ) Cats  
	--Removed Cross Join with Inner join to restrict the records (IBNR Refactor)
	) Earn 
	LEFT OUTER JOIN 
		#tmpPolicyBranch PolBranch ON Earn.[Policy Number]=PolBranch.PLCY_NBR collate database_default
	LEFT OUTER JOIN
		#BermudaRetro BdaRetro ON Earn.CededPolicyNumber=BdaRetro.CededPolicyNumber 
--Replaced Where clause with join condition (IBNR Refactor)
--WHERE 
	--AccountingPeriod <= @Period_ITD	AND 
	--PolicySource='GENIUS'
	--and ISNULL(AwwFlag,'N')='N'
	--AND Earn.TransactionREVCD='PRM'
GROUP BY
	PolicySource,
	[Policy Number],
	YEAR(EARN.[Inception Date]),
	CASE
		WHEN [Policy Number]='P000075' THEN 'GEN'
		WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND PolicySource='DRAGON' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	collate database_default ,
	Earn.ActuarialLOB,
	--PolBranch.INSRD_CD collate database_default,
	CASE WHEN BDARetro.BermudaRetroFlag=1 THEN TransactionInsurerCode collate database_default ELSE  PolBranch.INSRD_CD collate database_default END,
	PolBranch.BRANCH_CD collate database_default,
	CASE 
		WHEN USBusinessType='International' THEN 'I'
		WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
		WHEN USBusinessType='Brokerage' THEN 'B'
		WHEN USBusinessType='Specialty' THEN 'S'
		WHEN USBusinessType='Reinsurance' THEN 'R'
		ELSE 'X' 
	END ,
	YEAR(Earn.[Accounting Period Date]),
	Earn.TransactionASLOB,
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
		WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
		WHEN Earn.AssumedDirectFlag IS NULL THEN '' 
		ELSE Earn.AssumedDirectFlag END,
	RiskLocationStateCode,
	CASE WHEN ISNUMERIC(earn.TransactionICP)=1 THEN CAST(earn.TransactionICP as MONEY) ELSE CAST(0 as MONEY) END,
	LEFT(EARN.transactionICPFlag,1),
	EARN.CatCode,
	[Participant Code],
	solvency_II_regulatory_key,
	ISNULL([Assured Country], ''),
	ISNULL(RiskLocationCountry,''),
	Earn.CededPolicyNumber,
	LOB_CD ,
	[Participant Name],
	ISNULL(PolBranch.OnShoreFlag,''),
	OriginalCurrencyCode,
	MBU,
	L01, 
	L02,
	L03,
	L04,
	L05,
	PolBranch.L06 , -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
	L07,
	L08,
	L09,
	L10,
	GD1
	--Included a HAVING cluse to optimize the sp (IBNR Refactor)
	HAVING (SUM([Earned Premium (USD)]) <> 0 OR  	SUM([Earned Ceded Premium (USD)]) <> 0 )

End

	
DELETE IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY 
FROM
	IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY  T1 LEFT OUTER JOIN
	(SELECT * FROM IBNR.dbo.Adjustments_Qtr_INT_CAT ADJ WHERE Adj_Qtr_Period=@Period_ITD AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag ) ADJ ON 
		T1.PolicySource=ADJ.PolicySource collate database_default And
		T1.ActuarialLOB=ADJ.Adj_Qtr_Reserve_Group  collate database_default AND
		T1.AccidentYear=ADJ.Adj_Qtr_Accident_Year collate database_default AND
		T1.CatCode=ADJ.CatCode collate database_default AND
		T1.TransactionInsurerCode=ADJ.Insurer collate database_default AND
		T1.TransactionBranchCode=ADJ.Adj_Qtr_Branch collate database_default
WHERE
	ADJ.Adj_Qtr_Accident_Year is null OR (EarnPremUSD=0 AND EarnCededPremUSD=0)


-------------------------------------------------------------
--- Ceded allocation exclusions
-------------------------------------------------------------

UPDATE 
	IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY 
SET
	EarnCededPremUSD=0,
	EarnCededPremOrigCur=0
FROM
	IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY Main INNER JOIN 
	IBNR.admin.CededIbnrAllocationExclusion CedEx 
		ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
		AND Main.ParticipantCode=CedEx.ParticipantCode And CedEx.AllocationSource LIKE '%INT CAT%'	
--Replaced Where clause with join condition (IBNR Refactor)
--WHERE
--	CedEx.AllocationSource LIKE '%INT CAT%'			

---- End ceded allocation exclusions
	

SELECT 
	PolicySource,
	ActuarialLOB,
	TransactionInsurerCode,
	TransactionBranchCode,	
	AccidentYear,
	CatCode,
	CAST(0 as FLOAT) as Adj_Qtr_Gross_IBNR,
	CAST(0 as FLOAT) as Adj_Qtr_Ceded_IBNR,
	SUM(EarnPremUSD) as GroupEarnedPremUSD,
	SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD
INTO
	#IBNR_Current_WorkTable_GroupEarnings_INT_CAT 
FROM
	IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY
GROUP BY
	PolicySource,
	ActuarialLOB,
	TransactionInsurerCode,
	TransactionBranchCode,	
	AccidentYear,
	CatCode

	
UPDATE 
	#IBNR_Current_WorkTable_GroupEarnings_INT_CAT
SET
	Adj_Qtr_Gross_IBNR=ADJ.Adj_Qtr_Gross_IBNR,
	Adj_Qtr_Ceded_IBNR=ADJ.Adj_Qtr_Ceded_IBNR,
	CatCode=ADJ.CatCode
FROM
	#IBNR_Current_WorkTable_GroupEarnings_INT_CAT T1 INNER JOIN 
		IBNR.dbo.Adjustments_Qtr_INT_CAT ADJ ON ADJ.Adj_Qtr_Period=@Period_ITD AND  
		ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag AND
		T1.PolicySource=ADJ.PolicySource collate database_default AND
		T1.ActuarialLOB=ADJ.Adj_Qtr_Reserve_Group  collate database_default AND
		T1.AccidentYear=ADJ.Adj_Qtr_Accident_Year collate database_default AND
		T1.TransactionInsurerCode=ADJ.Insurer collate database_default AND
		T1.TransactionBranchCode=ADJ.Adj_Qtr_Branch collate database_default AND
		T1.CatCode=ADJ.CATCODE collate database_default 

--Replaced Where clause with join condition (IBNR Refactor)
--WHERE
--	ADJ.Adj_Qtr_Period=@Period_ITD
--	AND ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag


UPDATE 
	IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY
SET
	GroupTotal_GrossIBNR=T2.Adj_Qtr_Gross_IBNR,
	GroupTotal_CededIBNR=Adj_Qtr_Ceded_IBNR,
	GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
	GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
FROM
	IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_INT_CAT T2 ON
		T1.PolicySource=T2.PolicySource AND
		T1.ActuarialLOB=T2.ActuarialLOB AND
		T1.AccidentYear=T2.AccidentYear AND
		T1.TransactionInsurerCode=T2.TransactionInsurerCode AND
		T1.TransactionBranchCode=T2.TransactionBranchCode AND
		T1.CatCode=T2.CatCode


-- Remove any records from the table that are not part of the INT CAT allocation
DELETE IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY WHERE CatCode IS NULL


-- Update the L04 to match the Cat Code
UPDATE 
	IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY
SET 
	L04=L4
FROM
	IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default



--------------------------------------------------------------
-- FIX L03 codes for Property that had the T2 remapped
--------------------------------------------------------------

UPDATE
	IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY
SET	
	L03=L3_Lookup.L3
FROM IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY Main
OUTER APPLY
		(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping ('P1',Main.Sun_T2_Code,Main.TransactionInsurerCode,Main.TransactionBranchCode,Main.Sun_T1_Code)) L3_Lookup
WHERE 
	Main.L03<>L3_Lookup.L3 COLLATE database_default
	AND Main.Sun_T2_Code IN ('GEN','ENER','INT','FGP')


UPDATE 
	IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 
	
	

-- OC Calculation
UPDATE 
	IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END



	--DECLARE @AllocationSourceID TINYINT
	DECLARE @AllocationSourceChar VARCHAR(3)
	SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='INT CAT'
	SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))

	-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
	EXEC admin.spCreatPartitionWorkTables 'IntCat' -- No spaces allowed, the proc will remove them

	-- Swap any existing data from this partition out
	DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
	DECLARE @create_constraint_sql NVARCHAR(2000) 
	DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
	-- Determine the Partition Key
	SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  

	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_IntCat_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_IntCat_IN
		DROP CONSTRAINT IBNR_History_Swap_IntCat_PartitionKey
	END	

	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_IntCat_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_IntCat_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_IntCat_OUT

	PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

	INSERT INTO
		IBNR.work.IBNR_History_Swap_IntCat_IN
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
			1 AS CatAllocation, 
			CatCode,
			EarnPremUSD, 
			EarnCededPremUSD, 
			GrossIBNR, 
			CededIBNR, 
			@AdhocAllocationFlag,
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
			IBNR.work.IBNR_Current_WorkTable_INT_CAT_KEY Main INNER JOIN
			IBNR.map.TransactionInsurer Insurer ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  INNER JOIN
			IBNR.map.TransactionBranch Branch ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  INNER JOIN
			IBNR.map.PolicySource PS ON Main.PolicySource=PS.PolicySource  COLLATE database_default  INNER JOIN
			IBNR.map.SunT1Code SunT1 ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default INNER JOIN
			IBNR.map.SunT2Code SunT2 ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default INNER JOIN
			IBNR.map.ActuarialLob ActLob ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default LEFT OUTER JOIN
			IBNR.map.CededPolicy MapCedPol ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT OUTER JOIN
			IBNR.map.Participant MapPart ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
			IBNR.map.Country AsrdCountry ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
			IBNR.map.Country RiskCountry ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT OUTER JOIN
			IBNR.map.TransactionASLOB ASLOB ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
			IBNR.map.TransactionLOB LOB ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
			IBNR.map.StateCode MapState ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
			IBNR.map.OnShoreFlag MapOnShore ON Main.OnShoreFlag=MapOnShore.OnShoreFlag  COLLATE database_default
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


	INSERT INTO
		IBNR.work.IBNR_History_Swap_IntCat_IN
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
			work.IBNR_History_Swap_IntCat_OUT 
		WHERE
			AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion

	PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 
	

	ALTER TABLE work.IBNR_History_Swap_IntCat_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 




SET NOCOUNT OFF
END