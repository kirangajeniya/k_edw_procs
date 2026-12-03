-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_CAT_LloydsDirect_Key_OC_Refactor


-- sp_IBNR_QuarterlyAllocation_CAT_LloydsDirect_Key_OC_Refactor '2024006',0
CREATE   PROC [dbo].[sp_IBNR_QuarterlyAllocation_CAT_LloydsDirect_Key_OC_Refactor]
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT=0 
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_CAT_LloydsDirect_Key_OC_Refactor
	**		Desc:	Quarterly allocation for CAT Lloyds Direct business
	
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		01/21/2014	Gray Eastaugh	Initial version
			03/12/2014	Gray Eastaugh	Addition of OnShoreFlag and PropCasFlag
	**		12/18/2014	Gray Eastaugh	Adhoc allocation flag update	
			04/25/2015	Gray Eastaugh	Changed to use new key history table	
			06/15/2015	Gray Eastaugh	Update to use partition switching
			10/22/2015	Gray Eastaugh	Update to include Gl6 and original currency fields
			10/26/2015	Gray Eastaugh	Update to fix L04 for Cat codes
			10/11/2016	Gray Eastaugh	Update to only include PRM TransactionRevCD from earnings
			04/11/2024	Infosys			Modified the Sp to optimize the execution time and added permanent work table 
	******************************************************************************/

BEGIN

-- Lloyds CAT IBNR PROCESS
DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)


--determine if worktable requires reload
DECLARE @AllocationSourceID TINYINT 
DECLARE @LastBuildIBNR SMALLDATETIME
DECLARE @LastBuildEDW SMALLDATETIME	
DECLARE @ForceRebuild SMALLINT

SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Lloyds CAT'
SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild WHERE AllocationSourceID=@AllocationSourceID and AdhocAllocationFlag = @AdhocAllocationFlag
SELECT TOP 1 @LastBuildEDW = ISNULL(process_end_datetime,'1987-10-08') FROM ETL.dbo.etl_controller WITH (NOLOCK) WHERE group_name='earnings' AND (is_active=1 OR active='Y') ORDER BY group_sequence_number DESC,process_sequence_number desc

SET @ForceRebuild=	CASE WHEN @LastBuildEDW < @LastBuildIBNR THEN 0 
						 ELSE 1
					END

IF @ForceRebuild=1 
BEGIN

IF EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_Cat_LloydsDirect')
DROP INDEX IDX_Cat_LloydsDirect ON IBNR.work.IBNR_Current_WorkTable_CAT_LloydsDirect;

TRUNCATE TABLE work.IBNR_Current_WorkTable_CAT_LloydsDirect;

INSERT INTO work.IBNR_Current_WorkTable_CAT_LloydsDirect WITH (TABLOCK)
SELECT
	@Period as SunPeriod,
	PolicySource,
	[Policy Number] as PolicyNumber,
	COALESCE(Earn.YOA,YEAR(EARN.[Inception Date])) as PolicyYear,
	EARN.ActuarialLOB as ActuarialLOB,
	TransactionInsurerCode ,
	TransactionBranchCode,
	CASE WHEN Earn.USBusinessType='Brokerage' THEN 'B'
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
		WHEN [Product Department Code]= 'P1' AND EARN.ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND EARN.ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND EARN.ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	collate database_default Sun_T2_Code,
	YEAR(Earn.[Accounting Period Date]) as AccidentYear,
	Earn.TransactionASLOB,
	RiskLocationStateCode as StateCode,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END  as TransactionICP,
	LEFT(EARN.transactionICPFlag,1) AS TransactionICPFlag,
	CASE 
		WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
		WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
		WHEN Earn.AssumedDirectFlag IS NULL THEN '-9999' 
		ELSE Earn.AssumedDirectFlag 
	END as AssumedDirectFlag,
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
	isnull(AwwFlag,'N') as AwwFlag, 
	ISNULL([Assured Country], 'Uncoded') as AssuredCountry,
	ISNULL(RiskLocationCountry,'Uncoded') as RiskLocationCountry,
	CededPolicyNumber,
	LOB_CD as TransactionLob,
	ISNULL(SIF_OIF,'Uncoded') as OnShoreFlag,
	CASE WHEN [Product Group Name]='Property' THEN 'P' ELSE 'C' END as PropCasFlag,
	OriginalCurrencyCode AS OrigCurCode,
	SUM([Earned Premium (Original)]) AS EarnPremOrigCur,
	SUM([Earned Ceded Premium (Original)]) AS EarnCededPremOrigCur,
	MBU,
	L01, 
	L02,
	L03,
	CAST(NULL AS VARCHAR(10)) AS L04,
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
--	#IBNR_Current_WorkTable_CAT_LloydsDirect
FROM
	(
	SELECT T1.*, SIF_OIF,ADJ.CATCODE FROM 
		AW_EDW.legacy.genius_earnings T1 (NOLOCK) INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL  (NOLOCK)
		ON T1.[Policy Number]=ATT_POL.PLCY_NBR COLLATE database_default	AND AccountingPeriod <= @Period_ITD 
		AND T1.TransactionInsurerCode in ('AWAL','AWLL') 
		--Added [Earned Premium (USD)] <> 0 and [Earned Ceded Premium (USD)] <> 0 to restrict the unnecessary records (IBNR Refactor)
		AND ([Earned Premium (USD)] <> 0 OR [Earned Ceded Premium (USD)] <> 0 )
		AND TransactionREVCD='PRM'  AND ISNULL(T1.AwwFlag,'N')='N' INNER JOIN
		(SELECT DISTINCT ActuarialLob,AccidentYear,InsurerCode, BranchCode ,YearOfAccount,catcode -- Added columns from cross join (IBNR Refactor)
			FROM IBNR.dbo.Adjustments_Qtr_CAT_LloydsDirect (NOLOCK) WHERE 
			SunPeriod=@Period AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		) ADJ
		ON
		T1.ActuarialLOB=ADJ.ActuarialLob  collate database_default AND
		YEAR(T1.[Accounting Period Date])=ADJ.AccidentYear AND
		T1.TransactionInsurerCode=ADJ.InsurerCode collate database_default AND
		T1.TransactionBranchCode=ADJ.BranchCode collate database_default AND
		COALESCE(T1.YOA,YEAR(T1.[Inception Date])) = ADJ.YearOfAccount	
-- Remove the where clause and addded to join conditions (IBNR Refactor)
--	WHERE T1.TransactionInsurerCode in ('AWAL','AWLL')
--Remove the cross join with Inner join  to restrict the records (IBNR Refactor)
	--) Earn CROSS JOIN
	--(SELECT DISTINCT  CatCode FROM IBNR.dbo.Adjustments_Qtr_CAT_LloydsDirect (NOLOCK)  WHERE SunPeriod=@Period AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
	--) Cats   
	) Earn 
-- Remove the where clause and addded to join conditions (IBNR Refactor)
--WHERE 
	--AccountingPeriod <= @Period_ITD
	--AND ISNULL(AwwFlag,'N')='N'
	--AND Earn.TransactionREVCD='PRM'
GROUP BY
	PolicySource,
	[Policy Number],
	COALESCE(Earn.YOA,YEAR(EARN.[Inception Date])),
	CASE
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
		WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
		WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
		WHEN [Product Department Code]= 'P1' AND EARN.ActuarialLOB LIKE '%Property%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND EARN.ActuarialLOB LIKE '% GP%' THEN 'GEN'
		WHEN [Product Department Code]= 'P1' AND EARN.ActuarialLOB LIKE '%Energy%' THEN 'ENER'
		ELSE [Product Department Code] 
	END	collate database_default ,
	Earn.ActuarialLOB,
	TransactionInsurerCode,
	TransactionBranchCode,
	CASE WHEN Earn.USBusinessType='Brokerage' THEN 'B'
		WHEN Earn.USBusinessType='Specialty' THEN 'S'
		WHEN Earn.USBusinessType='Runoff' THEN 'X'
		WHEN Earn.USBusinessType='Reinsurance' THEN 'R'
		ELSE 'I' END,
	YEAR(Earn.[Accounting Period Date]),
	Earn.TransactionASLOB,
	CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
		WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
		WHEN Earn.AssumedDirectFlag IS NULL THEN '-9999' 
		ELSE Earn.AssumedDirectFlag END,
	RiskLocationStateCode,
	CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END ,
	LEFT(EARN.transactionICPFlag,1),
	EARN.CatCode,
	[Participant Code],
	solvency_II_regulatory_key,
	isnull(AwwFlag,'N'), 
	ISNULL([Assured Country], 'Uncoded'),
	ISNULL(RiskLocationCountry,'Uncoded'),
	CededPolicyNumber,
	LOB_CD,
	ISNULL(SIF_OIF,'Uncoded'),
	CASE WHEN [Product Group Name]='Property' THEN 'P' ELSE 'C' END,
	OriginalCurrencyCode,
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
	--Added having cluase to remove the records where  SUM([Earned Premium (USD)]) and SUM([Earned Ceded Premium (USD)]) is zero (IBNR Refactor)
	HAVING (SUM([Earned Premium (USD)]) <> 0 OR 	SUM([Earned Ceded Premium (USD)])<> 0) 
END


DELETE ibnr.work.IBNR_Current_WorkTable_CAT_LloydsDirect
FROM
	ibnr.work.IBNR_Current_WorkTable_CAT_LloydsDirect T1 LEFT OUTER JOIN
	(SELECT *  FROM IBNR.dbo.Adjustments_Qtr_CAT_LloydsDirect ADJ 
							WHERE SunPeriod=@Period AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
							) ADJ ON 
		T1.ActuarialLOB=ADJ.ActuarialLob  collate database_default AND
		T1.AccidentYear=ADJ.AccidentYear  AND
		T1.PolicyYear=ADJ.YearOfAccount  AND
		T1.CatCode=ADJ.CatCode collate database_default AND
		T1.TransactionInsurerCode=ADJ.InsurerCode collate database_default AND
		T1.TransactionBranchCode=ADJ.BranchCode collate database_default
WHERE
	ADJ.AccidentYear is null OR (EarnPremUSD=0 AND EarnCededPremUSD=0)
	
IF NOT EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_Cat_LloydsDirect')
CREATE NONCLUSTERED COLUMNSTORE  INDEX IDX_Cat_LloydsDirect ON IBNR.work.IBNR_Current_WorkTable_CAT_LloydsDirect (ActuarialLOB,AccidentYear,PolicyYear,CatCode,TransactionInsurerCode, TransactionBranchCode) ;
	


SELECT 
	ActuarialLOB,
	TransactionInsurerCode,
	TransactionBranchCode,	
	PolicyYear,
	AccidentYear,
	CatCode,
	CAST(0 as FLOAT) as ADJGrossIBNR,
	CAST(0 as FLOAT) as ADJCededIBNR,
	SUM(EarnPremUSD) as GroupEarnedPremUSD,
	SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD
INTO
	#IBNR_Current_WorkTable_GroupEarnings_CAT_LloydsDirect
FROM
	ibnr.work.IBNR_Current_WorkTable_CAT_LloydsDirect
GROUP BY
	ActuarialLOB,
	TransactionInsurerCode,
	TransactionBranchCode,	
	AccidentYear,
	PolicyYear,
	CatCode
	
UPDATE 
	#IBNR_Current_WorkTable_GroupEarnings_CAT_LloydsDirect
SET
	ADJGrossIBNR=ADJ.ADJGrossIBNR,
	ADJCededIBNR=ADJ.ADJCededIBNR,
	CatCode=ADJ.CatCode
FROM
	#IBNR_Current_WorkTable_GroupEarnings_CAT_LloydsDirect T1 INNER JOIN 
	IBNR.dbo.Adjustments_Qtr_CAT_LloydsDirect ADJ ON 
		T1.ActuarialLOB=ADJ.ActuarialLob  collate database_default AND
		T1.PolicyYear=ADJ.YearOfAccount AND
		T1.AccidentYear=ADJ.AccidentYear  AND
		T1.TransactionInsurerCode=ADJ.InsurerCode collate database_default AND
		T1.TransactionBranchCode=ADJ.BranchCode collate database_default AND
		T1.CatCode=ADJ.CatCode collate database_default AND
		ADJ.SunPeriod=@Period AND ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag
--Remove the where clause and added to join conditions (IBNR Refactor)
--WHERE
--	ADJ.SunPeriod=@Period
--	AND ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag

UPDATE 
	ibnr.work.IBNR_Current_WorkTable_CAT_LloydsDirect
SET
	GroupTotal_GrossIBNR=T2.ADJGrossIBNR,
	GroupTotal_CededIBNR=T2.ADJCededIBNR,
	GroupTotal_EarnedPremUSD=GroupEarnedPremUSD,
	GroupTotal_EarnedCededPremUSD=GroupEarnedCededPremUSD
FROM
	ibnr.work.IBNR_Current_WorkTable_CAT_LloydsDirect T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_CAT_LloydsDirect T2 ON
		T1.ActuarialLOB=T2.ActuarialLOB AND
		T1.PolicyYear=T2.PolicyYear AND
		T1.AccidentYear=T2.AccidentYear AND
		T1.TransactionInsurerCode=T2.TransactionInsurerCode AND
		T1.TransactionBranchCode=T2.TransactionBranchCode AND
		T1.CatCode=T2.CatCode


-- Remove any records from the table that are not part of the INT CAT allocation
DELETE ibnr.work.IBNR_Current_WorkTable_CAT_LloydsDirect WHERE CatCode IS NULL

-- Update the L04 to match the Cat Code
UPDATE 
	ibnr.work.IBNR_Current_WorkTable_CAT_LloydsDirect
SET 
	L04=L4
FROM
	ibnr.work.IBNR_Current_WorkTable_CAT_LloydsDirect MainIBNR INNER JOIN
	IBNR.dbo.CatCode_Mapping CatMap ON MainIBNR.CatCode=CatMap.SunCatCode AND MainIBNR.PolicySource=CatMap.PolicySource INNER JOIN
	DM_DataStandard.dbo.L4Mapping DL4M ON CatMap.EDWCatCode=DL4M.CAT_KEY COLLATE database_default AND CatMap.PolicySource=DL4M.Source_System COLLATE database_default


UPDATE 
	ibnr.work.IBNR_Current_WorkTable_CAT_LloydsDirect
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END, 
	GrossIBNR =CASE WHEN GroupTotal_EarnedPremUSD <>0 THEN CAST(EarnPremUSD as FLOAT) / CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_GrossIBNR,0) ,
	CededIBNR =CASE WHEN GroupTotal_EarnedCededPremUSD <>0 THEN CAST(EarnCededPremUSD as FLOAT) / CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END * ISNULL(GroupTotal_CededIBNR,0) 

-- OC Calculation
UPDATE 
	ibnr.work.IBNR_Current_WorkTable_CAT_LloydsDirect 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,
	GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur ELSE 0 END



	--DECLARE @AllocationSourceID TINYINT
	DECLARE @AllocationSourceChar VARCHAR(3)
	SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Lloyds CAT'
	SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))

	-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
	EXEC admin.spCreatPartitionWorkTables 'LloydsCat' -- No spaces allowed, the proc will remove them

	-- Swap any existing data from this partition out
	DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
	DECLARE @create_constraint_sql NVARCHAR(2000) 
	DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
	-- Determine the Partition Key
	SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  

	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_LloydsCat_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_LloydsCat_IN
		DROP CONSTRAINT IBNR_History_Swap_LloydsCat_PartitionKey
	END	

	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_LloydsCat_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_LloydsCat_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_LloydsCat_OUT

	PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

	INSERT INTO
		IBNR.work.IBNR_History_Swap_LloydsCat_IN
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
			1 AS CatAllocation, 
			CatCode,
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
			ibnr.work.IBNR_Current_WorkTable_CAT_LloydsDirect Main INNER JOIN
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
			IBNR.map.OnShoreFlag MapOnShore ON Main.StateCode=MapOnShore.OnShoreFlag  COLLATE database_default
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
		IBNR.work.IBNR_History_Swap_LloydsCat_IN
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
			work.IBNR_History_Swap_LloydsCat_OUT 
		WHERE
			AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion

	

	ALTER TABLE work.IBNR_History_Swap_LloydsCat_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 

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
		PropCasFlag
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
		PropCasFlag
	FROM
		#IBNR_Current_WorkTable_CAT_LloydsDirect Main LEFT OUTER JOIN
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


END