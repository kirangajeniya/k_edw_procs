-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_US_AWW_Key_OC_Refactor

 
-- sp_IBNR_QuarterlyAllocation_US_AWW_Key_OC_Refactor '2024006'
 CREATE   PROC [dbo].[sp_IBNR_QuarterlyAllocation_US_AWW_Key_OC_Refactor]
	@Period VARCHAR(10), @AdhocAllocationFlag SMALLINT=0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_US_AWW_Key_OC
	**		Desc:	add description here
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		07/11/2013	Gray Eastaugh	Initial version
			08/01/2013	Gray Eastaugh	Addition of assured country and risk location country
			03/13/2014	Gray Eastaugh	Addition of OnShoreFlag and TEMP tables, added insert to History table
			09/22/2014	Gray Eastaugh	Change to use new combined history table
			11/14/2014	Gray Eastaugh	Change to include ALAE/LOSS fields for report writers and AdhocAllocationFlag
			12/15/2014	Gray Eastaugh	Bermuda re-rog addition for usbusinesstype
			03/25/2014  Gray Eastaugh	Addition of new Dragon energy lob codes
			04/27/2015  Gray Eastaugh	Changes to use Key detail table for performance improvement
			06/03/2015	Gray Eastaugh	Update to include Bermuda as AWW Usa
			06/16/2015	Gray Eastaugh	Update to use partition switching 
			09/14/2015	Gray Eastaugh	Update to include Lloyds policy in AWW USA process (Lloyds specific fields populated)
			10/20/2015	Gray Eastaugh	Update to include GL6 and original currency fields
			10/11/2016	Gray Eastaugh	Update to only include PRM TransactionRevCD from earnings
			2019-02-27	Gray Eastaugh	Policy exclusions
			2019-3-18	Gray Eastaugh	Update to use central earnings table
			2024-11-07  Infosys         Modified SP as part of optimization and Created Permanent table
	******************************************************************************/

		
BEGIN

DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)


-- Create temp list of ADJ table
	SELECT DISTINCT 
		Adj_Qtr_Reserve_Group,
		Adj_Qtr_Accident_Year,
		Adj_Qtr_Gross_IBNR,
		Adj_Qtr_Ceded_IBNR
	INTO 
		#tmpADJ	
	FROM 
		IBNR.dbo.Adjustments_Qtr_AWW Main (NOLOCK)
	WHERE      
		Main.MasterRegion='USA'
		AND Main.Adj_Qtr_Period=@Period_ITD 
		AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag
		AND (adj_qtr_gross_IBNR<>0 or adj_Qtr_ceded_IBNR <>0)

CREATE NONCLUSTERED COLUMNSTORE INDEX IDX_TMP_ADJ ON #tmpADJ (Adj_Qtr_Reserve_Group,Adj_Qtr_Accident_Year);

-- Check to see if the work.EarnedPremiumSummary needs to be rebuilt
	DECLARE @PeriodInt INT = CAST(@Period AS INT)
	EXEC IBNR.admin.spBuildEarnedSummary @PeriodINT




-- Create detailed allocation table - based on Policy Source and Allocation Type
--determine if worktable requires reload
DECLARE @AllocationSourceID TINYINT 
DECLARE @LastBuildIBNR SMALLDATETIME
DECLARE @LastBuildEDW SMALLDATETIME	
DECLARE @ForceRebuild SMALLINT

SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Aww USA'
SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild WHERE AllocationSourceID=@AllocationSourceID and AdhocAllocationFlag = @AdhocAllocationFlag
SELECT TOP 1 @LastBuildEDW = ISNULL(process_end_datetime,'1987-10-08') FROM ETL.dbo.etl_controller WITH (NOLOCK) WHERE group_name='earnings' AND (is_active=1 OR active='Y') ORDER BY group_sequence_number DESC,process_sequence_number desc

SET @ForceRebuild=	CASE WHEN @LastBuildEDW < @LastBuildIBNR THEN 0 
						 ELSE 1
					END

IF @ForceRebuild=1 
BEGIN

TRUNCATE TABLE  [work].[IBNR_Current_WorkTable_US_AWW];

INSERT INTO [work].[IBNR_Current_WorkTable_US_AWW]
SELECT
	@Period as WorkPeriod,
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
	Earn.FinProdGroup,
	Earn.TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag,
	SUM(EarnPremUSD) as EarnPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
	CAST(0 as FLOAT) as GroupTotal_GrossIBNR,
	CAST(0 as FLOAT) as GrossRatio,
	CAST(0 as FLOAT) as GrossIBNR ,
	SUM(EarnCededPremUSD) as EarnCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
	CAST(0 as FLOAT) as GroupTotal_CededIBNR,
	CAST(0 as FLOAT) as CededRatio,
	CAST(0 as FLOAT) as CededIBNR ,
	Earn.ParticipantCode,
	Earn.Sol2Key,
	Earn.AwwFlag,
	Earn.MasterAffiliateFlag,
	Earn.AFFILIATE_BRANCH_CD,
	Earn.AFFILIATE_DEPT_CD,
	Earn.AFFILIATE_GL_T1CODE,
	Earn.AssuredCountry,
	Earn.RiskLocationCountry	,
	Earn.TransactionLob,
--	Earn.OnShoreFlag,
	Earn.CededPolicyNumber,
	CAST(null as DECIMAL(5,4)) as AlaePercentage,
	CAST(null as DECIMAL(5,4)) as LossPercentage,
	CAST(null as MONEY) as GrossLossIBNR,
	CAST(null as MONEY) as GrossAlaeIBNR,
	CAST(null as MONEY) as CededLossIBNR,
	CAST(null as MONEY) as CededAlaeIBNR,
	Earn.OrigCurCode,
	SUM(EarnPremOrigCur) AS EarnPremOrigCur,
	SUM(EarnCededPremOrigCur) AS EarnCededPremOrigCur,
	MBU,
	L01, 
	L02,
	L03,
	Earn.AccidentYear AS L04,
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
		--Added by Robert Chamberlain
	CAST(COALESCE(Rpt1CurCode, CASE WHEN MBU = 'AHC' THEN 'HKD'
									WHEN MBU = 'ASC' THEN 'SGD'
									WHEN MBU = 'AUC' THEN 'AUD'
									ELSE Rpt1CurCode END) AS VARCHAR(5)) AS Rpt1CurCode
	,CAST(0 as FLOAT) as GrossIbnrRpt1Cur 
	,CAST(0 as FLOAT) as CededIbnrRpt1Cur 
--Remove the temp table and create permanent table (IBNR Refactor)
--INTO
--	#IBNR_Current_WorkTable_US_AWW
FROM  
	IBNR.work.EarnedPremiumSummary Earn (NOLOCK) JOIN
	#tmpADJ ADJ (NOLOCK)
		ON 	Earn.ActuarialLOB=ADJ.Adj_Qtr_Reserve_Group
		AND Earn.AccidentYear=adj.Adj_Qtr_Accident_Year
WHERE 
	ISNULL(Earn.AwwFlag,'N') ='Y' AND
	(BranchGroup='USA' OR (Earn.BranchGroup='Bermuda' AND Earn.Sun_T2_Code<>'C9'))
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
	Earn.FinProdGroup,
	Earn.TransactionICP,
	Earn.TransactionICPFlag,
	Earn.AssumedDirectFlag,
	Earn.ParticipantCode,
	Earn.Sol2Key,
	Earn.AwwFlag,
	Earn.MasterAffiliateFlag,
	Earn.AFFILIATE_BRANCH_CD,
	Earn.AFFILIATE_DEPT_CD,
	Earn.AFFILIATE_GL_T1CODE,
	Earn.AssuredCountry,
	Earn.RiskLocationCountry	,
	Earn.TransactionLob,
	Earn.CededPolicyNumber,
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
	Rpt1CurCode
END


SELECT 
	ActuarialLob,
	AccidentYear,
	CAST(0 as FLOAT) as Adj_Qtr_Gross_IBNR,
	CAST(0 as FLOAT) as Adj_Qtr_Ceded_IBNR,
	SUM(EarnPremUSD) as GroupEarnedPremUSD, 
	SUM(EarnCededPremUSD) as GroupEarnedCededPremUSD 
INTO
	#IBNR_Current_WorkTable_GroupEarnings_US_AWW
FROM
	IBNR.work.IBNR_Current_WorkTable_US_AWW Earn (NOLOCK)
GROUP BY
	ActuarialLob,
	AccidentYear

UPDATE 
	#IBNR_Current_WorkTable_GroupEarnings_US_AWW
SET
	Adj_Qtr_Gross_IBNR=ADJ.Adj_Qtr_Gross_IBNR,
	Adj_Qtr_Ceded_IBNR=ADJ.Adj_Qtr_Ceded_IBNR
FROM
	#IBNR_Current_WorkTable_GroupEarnings_US_AWW T1 INNER JOIN
	#tmpADJ ADJ ON T1.AccidentYear=ADJ.Adj_Qtr_Accident_Year collate database_default AND
	--IBNR.dbo.Adjustments_Qtr_AWW ADJ ON T1.AccidentYear=ADJ.Adj_Qtr_Accident_Year collate database_default AND
		T1.ActuarialLOB=ADJ.Adj_Qtr_Reserve_Group  collate database_default
--Remove the where clause and replace IBNR.dbo.Adjustments_Qtr_AWW with #tmpADJ (IBNR Refactor)
--WHERE
--	ADJ.Adj_Qtr_Period=@Period_ITD
--	AND ADJ.MasterRegion='USA'
--	AND ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag
	

UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_AWW
SET
	GroupTotal_EarnedPremUSD = GroupEarnedPremUSD,
	GroupTotal_GrossIBNR=Adj_Qtr_Gross_IBNR,
	GroupTotal_EarnedCededPremUSD = GroupEarnedCededPremUSD,
	GroupTotal_CededIBNR=Adj_Qtr_Ceded_IBNR
FROM
	IBNR.work.IBNR_Current_WorkTable_US_AWW T1 INNER JOIN
	#IBNR_Current_WorkTable_GroupEarnings_US_AWW  T2 
	ON T1.ActuarialLOB=t2.ActuarialLOB AND t1.AccidentYear=t2.AccidentYear


UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_AWW
SET
	GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END,
	GrossIBNR= (CASE WHEN GroupTotal_EarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupTotal_EarnedPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_GrossIBNR as FLOAT),
	CededRatio=CASE WHEN GroupTotal_EarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END,
	CededIBNR= (CASE WHEN GroupTotal_EarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupTotal_EarnedCededPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_CededIBNR as FLOAT)
FROM 
	IBNR.work.IBNR_Current_WorkTable_US_AWW

--added by robert Chamberlain
 -- RPT Curr Calculation
 UPDATE Main
SET 
	 GrossIbnrRpt1Cur = GrossIBNR / ExchangeRate
	,CededIbnrRpt1Cur = CededIBNR / ExchangeRate
	
FROM IBNR.work.IBNR_Current_WorkTable_US_AWW Main
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FXRpt 
--ON LEFT(@Period,4) + '/' + RIGHT(@Period,2)  = FXRpt.JoinMonth COLLATE SQL_Latin1_General_CP1_CI_AS--may need to use exchangeratedate instead
--Replace LEFT(@Period,4) + '/' + RIGHT(@Period,2) with predefined variable @Period_ITD (IBNR Refactor)
ON @Period_ITD  = FXRpt.JoinMonth COLLATE SQL_Latin1_General_CP1_CI_AS--may need to use exchangeratedate instead
AND Main.Rpt1CurCode=FXRpt.ISOCode COLLATE DATABASE_DEFAULT

-- OC Calculation
UPDATE 
	IBNR.work.IBNR_Current_WorkTable_US_AWW 
SET 
	GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
	CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ,

	GrossIbnrOrigCur=CASE WHEN (MBU = 'AHC' AND OrigCurCode = 'HKD') OR (MBU = 'ASC' AND OrigCurCode = 'SGD') OR (MBU = 'AUC' AND OrigCurCode = 'AUD') THEN GrossIbnrRpt1Cur
						  WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur 
						  ELSE 0 END, 
	CededIbnrOrigCur=CASE WHEN (MBU = 'AHC' AND OrigCurCode = 'HKD') OR (MBU = 'ASC' AND OrigCurCode = 'SGD') OR (MBU = 'AUC' AND OrigCurCode = 'AUD') THEN CededIbnrRpt1Cur
						  WHEN EarnCededPremUSD<>0 THEN (CededIBNR/EarnCededPremUSD) * EarnCededPremOrigCur 
						  ELSE 0 END




-- ALAE/LOSS UPDATE FOR US Stat Reporting Fields
--Replacing the variable @Format_Period to @Period_ITD which is declared initially (IBNR Refactor)
--DECLARE @Format_Period VARCHAR(10)=SUBSTRING(@Period,1,4) + '/' + SUBSTRING(@Period,6,2)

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
		IBNR.dbo.LossPick (NOLOCK)
	WHERE 
		--@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
		--Replacing the variable @Format_Period to @Period_ITD which is declared initially (IBNR Refactor)
		@Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod 
		AND LossPickSource IN ('AWW','CANADA','OVERRIDE','POLICY')

		-- Canada specific Loss Picks
		UPDATE 
			IBNR.work.IBNR_Current_WorkTable_US_AWW
		SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
		FROM
			IBNR.work.IBNR_Current_WorkTable_US_AWW Main INNER JOIN 
			IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode AND USA=1 INNER JOIN
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob 
				AND LP.LossPickSource='AWW'
				
		--Replace Where claus with join condition (IBNR Refactor)
		--WHERE
		--	LP.LossPickSource='AWW'
		--	AND USA=1

		-- Canada specific Loss Picks
		UPDATE 
			IBNR.work.IBNR_Current_WorkTable_US_AWW
		SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
		FROM
			IBNR.work.IBNR_Current_WorkTable_US_AWW Main INNER JOIN 
			IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode AND USA=1 INNER JOIN
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
				AND LP.LossPickSource='CANADA'
				
		--Replace Where claus with join condition (IBNR Refactor)
		--WHERE
		--	LP.LossPickSource='CANADA'
		--	AND USA=1

		-- Override actuarial lob loss picks
		UPDATE 
			IBNR.work.IBNR_Current_WorkTable_US_AWW
		SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
		FROM
			IBNR.work.IBNR_Current_WorkTable_US_AWW Main INNER JOIN 
			IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode AND USA =1 INNER JOIN
			#LossPick_ActLob LP 
				ON Main.ActuarialLob=LP.ActuarialLob
				AND LP.LossPickSource='OVERRIDE'
				
		--Replace Where claus with join condition (IBNR Refactor)
		--WHERE
		--	LP.LossPickSource='OVERRIDE'
		--	AND USA =1

		-- Override policy loss picks
		UPDATE 
			IBNR.work.IBNR_Current_WorkTable_US_AWW
		SET
			LossPercentage=LP.LossSplit,
			AlaePercentage=LP.AlaeSplit,
			GrossAlaeIBNR=GrossIBNR * LP.AlaeSplit,
			GrossLossIBNR=GrossIBNR * LP.LossSplit,
			CededLOSSIBNR=CededIBNR * LP.LossSplit,
			CededALAEIBNR=CededIBNR * LP.AlaeSplit
		FROM
			IBNR.work.IBNR_Current_WorkTable_US_AWW Main INNER JOIN 
			IBNR.map.TransactionInsurer MapIns ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode AND USA=1 INNER JOIN
			#LossPick_ActLob LP 
				ON Main.PolicyNumber=LP.PolicyNumber
				AND LP.LossPickSource='POLICY'
			
		--Replace Where claus with join condition (IBNR Refactor)
		--WHERE
		--	LP.LossPickSource='POLICY'
		--	AND USA=1

DECLARE @MasterRegionID TINYINT
SELECT @MasterRegionID=RegionID FROM IBNR.map.Region WHERE Region='USA'

--DECLARE @AllocationSourceID TINYINT
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Aww USA'
SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))
SELECT @AllocationSourceID,@AllocationSourceChar

-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
EXEC admin.spCreatPartitionWorkTables 'AwwUSA' -- No spaces allowed, the proc will remove them

-- Swap any existing data from this partition out
DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table
DECLARE @create_constraint_sql NVARCHAR(2000) 
DECLARE @CurrentPartitionID INT				-- The partition that will be swapped OUT/IN
-- Determine the Partition Key
SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  
	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_AwwUSA_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_AwwUSA_IN
		DROP CONSTRAINT IBNR_History_Swap_AwwUSA_PartitionKey
	END	


	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_AwwUSA_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_AwwUSA_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

		
	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_AwwUSA_OUT



PRINT 'Start Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 

INSERT INTO
	IBNR.work.IBNR_History_Swap_AwwUSA_IN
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
		MasterAffiliateFlag ,
		AFFILIATE_BRANCH_CD,
		AFFILIATE_DEPT_CD,
		AFFILIATE_GL_T1CODE,
		MasterRegionID,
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
		Rpt1CurCode,
		GrossIbnrRpt1Cur, 
		CededIbnrRpt1Cur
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
		'Y' AS AwwFlag, 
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
		LossPercentage,
		AlaePercentage,
		GrossAlaeIBNR,
		GrossLossIBNR,
		CededLOSSIBNR,
		CededALAEIBNR,
		MasterAffiliateFlag ,
		AFFILIATE_BRANCH_CD,
		AFFILIATE_DEPT_CD,
		AFFILIATE_GL_T1CODE,
		@MasterRegionID AS MasterRegion ,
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
		Rpt1CurCode,
		GrossIbnrRpt1Cur, 
		CededIbnrRpt1Cur
	FROM
		IBNR.work.IBNR_Current_WorkTable_US_AWW Main  (NOLOCK) INNER JOIN
		IBNR.map.TransactionInsurer Insurer  (NOLOCK) ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  INNER JOIN
		IBNR.map.TransactionBranch Branch  (NOLOCK) ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  INNER JOIN
		IBNR.map.PolicySource PS (NOLOCK) ON Main.PolicySource=PS.PolicySource  COLLATE database_default  INNER JOIN
		IBNR.map.SunT1Code SunT1 (NOLOCK) ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default  INNER JOIN
		IBNR.map.SunT2Code SunT2 (NOLOCK) ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default  INNER JOIN
		IBNR.map.ActuarialLob ActLob (NOLOCK) ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry (NOLOCK) ON Main.AssuredCountry=AsrdCountry.Country COLLATE database_default LEFT OUTER JOIN
		IBNR.map.Country RiskCountry (NOLOCK) ON Main.RiskLocationCountry=RiskCountry.Country COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.TransactionASLOB ASLOB (NOLOCK) ON Main.TransactionASLOB=ASLOB.TransactionASLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.TransactionLOB LOB (NOLOCK) ON Main.TransactionLob=LOB.TransactionLOB  COLLATE database_default LEFT OUTER JOIN
		IBNR.map.StateCode MapState (NOLOCK) ON Main.StateCode=MapState.StateCode  COLLATE database_default  LEFT OUTER JOIN
		IBNR.map.Participant MapPart (NOLOCK) ON Main.ParticipantCode=MapPart.ParticipantCode COLLATE database_default LEFT OUTER JOIN
		IBNR.map.CededPolicy MapCedPol (NOLOCK) ON Main.CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default LEFT OUTER JOIN
		IBNR.map.FinProdGroup MapFinProd (NOLOCK) ON Main.FinProdGroup=MapFinProd.FinProdGroup COLLATE database_default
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
		IBNR.work.IBNR_History_Swap_AwwUSA_IN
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
			MasterAffiliateFlag ,
			AFFILIATE_BRANCH_CD,
			AFFILIATE_DEPT_CD,
			AFFILIATE_GL_T1CODE,
			MasterRegionID ,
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
			Rpt1CurCode,
			GrossIbnrRpt1Cur, 
			CededIbnrRpt1Cur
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
			LossPercentage,
			AlaePercentage,
			GrossAlaeIBNR,
			GrossLossIBNR,
			CededLOSSIBNR,
			CededALAEIBNR,
			MasterAffiliateFlag ,
			AFFILIATE_BRANCH_CD,
			AFFILIATE_DEPT_CD,
			AFFILIATE_GL_T1CODE,
			MasterRegionID ,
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
			Rpt1CurCode,
			GrossIbnrRpt1Cur, 
			CededIbnrRpt1Cur
		FROM
			work.IBNR_History_Swap_AwwUSA_OUT  (NOLOCK)
		WHERE
			AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion

	PRINT 'End Detail Insert:' +  CAST(GETDATE() as VARCHAR(100)) 
	



	ALTER TABLE work.IBNR_History_Swap_AwwUSA_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 

	-- Empty the swap table to free up space
--	TRUNCATE TABLE work.IBNR_History_Swap_AwwUSA_OUT





END
