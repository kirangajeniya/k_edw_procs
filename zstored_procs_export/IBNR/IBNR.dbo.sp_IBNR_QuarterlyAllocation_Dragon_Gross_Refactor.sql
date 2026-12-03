-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_Dragon_Gross_Refactor




CREATE PROCEDURE  [dbo].[sp_IBNR_QuarterlyAllocation_Dragon_Gross_Refactor]
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT=0,
	@ForceRebuild SMALLINT =0
AS 

	/*****************************************************************************
	**		Name:	dbo.usp_IBNR_QuarterlyAllocation_Dragon_Gross
	**		Desc:	add description here
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/05/2011	Gray Eastaugh	Initial version
	**		03/20/2013  Gray Eastaugh	Sol2Key
	**		03/26/2013  Gray Eastaugh	Removal of proc template to prevent locking on ETL
	**		06/19/2013  Max Gluzman		Updated for AWW
	**		06/28/2013	Gray Eastaugh	Addition of missing participant code field (SVN to accurev dropped an update somehow)
	**		01/09/2014	Gray Eastaugh	Risk Country and Assured Country added to Summary table
			03/18/2014	Gray Eastaugh	Update for -CAN actuarial lob mapping
			03/26/2014  Gray Eastaugh	Addition of transaction lob 
			09/17/2014	Gray Eastaugh	Bermuda retro and history save to new table
			9/30/2014	Gray Eastaugh	Addition of adhoc allocation flag
			11/14/2014	Gray Eastaugh	Addition of Loss/ALAE for reporting needs
			03/20/2015	Gray Eastaugh	Addition of new Dragon energy lob codes for ENER mapping
			06/11/2015	Gray Eastaugh	Change to use partition key table for speed improvement, addition of conditional earnings build
			10/15/2015	Gray Eastaugh	Change to include GL6 fileds and original currency
			10/11/2016	Gray Eastaugh	Update to only include PRM TransactionRevCD from earnings
			2018-12-1	Gray Eastaugh	Rewrite to optimize and include new logic to exclude aslob/actuarial lob combination
			2019-01-18	Gray Eastaugh	Update to use branch group to exclude Euro branches in US allocation (ie Dragon M&A)
			2024-10-16  Infosys         Modified SP as part of optimization
	******************************************************************************/
		
BEGIN

-- GROSS IBNR PROCESS
---Refreshing the views (IBNR Refactor)
---Added the views to avoid fetching data at run time  (IBNR Refactor)
EXEC sys.sp_refreshview 'dbo.VW_EarnedPremiumSummary_DragonGross'; 

DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
SET @Period_ITD=LEFT(@Period,4) + '/' + RIGHT(@Period,2)


-- Create temp list of ADJ table
	SELECT DISTINCT 
		Adj_Qtr_Accident_Year,
		Adj_Qtr_Reserve_Group,
		Adj_Qtr_Gross_IBNR
	INTO 
		#tmpADJ
	FROM 
		IBNR.dbo.Adjustments_Qtr Adj
	WHERE      
		PolicySource='DRAGON' 
		AND Adj_Qtr_Period=@Period_ITD
		AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag



-- Check to see if the work.EarnedPremiumSummary needs to be rebuilt
	DECLARE @PeriodInt INT = CAST(@Period AS INT)
	EXEC IBNR.admin.spBuildEarnedSummary @PeriodINT

	DECLARE @AllocationSourceID TINYINT 
	DECLARE @AllocationSourceChar VARCHAR(3)	-- USED to get the correct Partition Key as the partition key is a combined key of Sunperiod and allocation source id formatted to pad zero

	SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Dragon Grs'
	SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(AllocationSourceID AS VARCHAR(2)) ))+ CAST(AllocationSourceID	AS VARCHAR(2)) FROM IBNR.map.AllocationSource WHERE AllocationSource='Dragon Grs'


DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table

DECLARE @SunPeriod INT = CAST(@Period AS INT)	
DECLARE @create_constraint_sql NVARCHAR(2000) 
DECLARE @CurrentPartitionID INT			-- The partition that will be swapped OUT/IN
-- Determine the Partition Key
SET @PartitionKey = CAST(CAST(LEFT(@SunPeriod,4) AS VARCHAR(4)) + CAST(RIGHT(@SunPeriod,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  

DECLARE @LastBuildIBNR SMALLDATETIME	-- Store the latest IBNR Dragon ceded allocation build date. 
DECLARE @LastBuildEDW SMALLDATETIME		-- Store the latest EDW build date.  If this hasn't changed don't rebuild the static portions of IBNR

-- Get last build date of Dragon Ceded Allocation Process
	SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild WHERE AllocationSourceID=@AllocationSourceID AND AdhocAllocationFlag=@AdhocAllocationFlag

-- Get Last build date of EDW  (Needs to change to TP controlled field asap)
	SELECT @LastBuildEDW=process_end_datetime  FROM [ETL].[dbo].[etl_controller]  where process_name = 'legacy.usp_load_earnings_darwin'



SET @ForceRebuild=	CASE
						 WHEN @ForceRebuild=1 THEN 1 -- User has forced a rebuild
						 WHEN @LastBuildEDW<@LastBuildIBNR THEN 0 
						 ELSE 1
					END




IF @ForceRebuild =1		-- We need to rerun the earnings aggregation as the last IBNR run pre-dates the latest earnings refresh



BEGIN
		
		TRUNCATE TABLE [IBNR].[work].[IBNR_Current_WorkTable_Gross_Dragon_US];
		
		INSERT INTO [IBNR].[work].[IBNR_Current_WorkTable_Gross_Dragon_US] WITH (TABLOCK)
				SELECT
		  @Period  AS [SunPeriod],
			Earn.PolicySourceID,
			Earn.PolicyNumber,
			Earn.PolicyYear,
			Earn.PolicyQuarter,
			Earn.PolicyMonth,
			Earn.ActuarialLOB,
			Earn.TransactionInsurerID,
			Earn.TransactionBranchID,
			Earn.Sun_T1_Code,
			Earn.Sun_T2_Code,
			Earn.AccidentYear,
			Earn.TransactionASLOBID,
			Earn.StateCodeID,
			Earn.FinProdGroupID,
			Earn.TransactionICP,
			Earn.TransactionICPFlag,
			Earn.AssumedDirectFlag,
			Earn.EarnPremUSD,
			Earn.GroupTotal_EarnedPremUSD,
			ADJ.Adj_Qtr_Gross_IBNR as GroupTotal_GrossIBNR,
			Earn.Sol2Key,
			Earn.AssuredCountryID,
			Earn.RiskLocationCountryID,
			Earn.TransactionLobID,
			Earn.AlaePercentage,
			Earn.LossPercentage,
			Earn.OrigCurCode,
			Earn.EarnPremOrigCur,
			Earn.MBU,
			Earn.L01, 
			Earn.L02,
			Earn.L03,
			Earn.L04,
			Earn.L05,
			Earn.L06, 
			Earn.L07,
			Earn.L08,
			Earn.L09,
			Earn.L10,
			Earn.GD1,
			Earn.GrossLossRatio,
			Earn.GrossIbnrOrigCur 
		FROM  
		--created and used VW_EarnedPremiumSummary instead of work.EarnedPremiumSummary (IBNR Refactor)
			 VW_EarnedPremiumSummary_DragonGross  Earn (NOLOCK) INNER JOIN  
			#tmpADJ  ADJ ON Earn.ActuarialLOB =ADJ.Adj_Qtr_Reserve_Group AND Earn.AccidentYear=ADJ.Adj_Qtr_Accident_Year 


		-- Added logic to check if IBNR_Current_WorkTable_Gross_Dragon_US contain current quarter data then update the actuarial gross IBNR and ceded IBNR (IBNR Refactor)

		PRINT 'End Earnings Load: ' + CAST(GETDATE() AS VARCHAR(100))


		-- Allocation Exclusions drop table #tmpAllocExclusions
		DECLARE @AllocationExclusionSQL NVARCHAR(3000)=''
		DECLARE @RowID INT =0
		SELECT * INTO #tmpAllocExclusions FROM IBNR.admin.AllocationExclusions_rf (NOLOCK) WHERE AllocationSource='Dragon Grs'

		WHILE EXISTS (SELECT * FROM #tmpAllocExclusions)
			BEGIN
				SELECT TOP 1 @AllocationExclusionSQL=ExclusionClause, @RowID=AllocationExclusionID FROM #tmpAllocExclusions
				EXEC sp_executesql @AllocationExclusionSQL
				DELETE #tmpAllocExclusions where AllocationExclusionID=@RowID
			END


		PRINT 'Start Group Totals Updates: ' + CAST(GETDATE() AS VARCHAR(100))


		SELECT 
			ActuarialLob,
			AccidentYear,
			SUM(EarnPremUSD) as GroupEarnedPremUSD 
		INTO
			#IBNR_Current_WorkTable_GroupEarnings_Gross_Dragon_US
		FROM
			work.IBNR_Current_WorkTable_Gross_Dragon_US 
		GROUP BY
			ActuarialLob,
			AccidentYear

		UPDATE 
			work.IBNR_Current_WorkTable_Gross_Dragon_US
		SET
			GroupTotal_EarnedPremUSD = GroupEarnedPremUSD
		FROM
			work.IBNR_Current_WorkTable_Gross_Dragon_US T1 INNER JOIN
			#IBNR_Current_WorkTable_GroupEarnings_Gross_Dragon_US  T2 
			ON T1.ActuarialLOB=t2.ActuarialLOB AND t1.AccidentYear=t2.AccidentYear

		PRINT 'End Group Totals Updates: ' + CAST(GETDATE() AS VARCHAR(100))


	---------------------------------------------
	--- ALAE/LOSS percentages applied
	---------------------------------------------
	-- Loss Picks for Dragon  
	--Replaced @Format_Period with @Period_ITD which was declared initially in the SP (IBNR Refactor)
	--DECLARE @Format_Period VARCHAR(10)=SUBSTRING(@Period,1,4) + '/' + SUBSTRING(@Period,6,2)

		UPDATE 
			work.IBNR_Current_WorkTable_Gross_Dragon_US
		SET
			LossPercentage=T2.LossPickLossPercent,
			AlaePercentage=T2.LossPickALAEPercent
		FROM
			work.IBNR_Current_WorkTable_Gross_Dragon_US T1 INNER JOIN
			IBNR.map.FinProdGroup Fin ON
				T1.FinProdGroupID=Fin.FinProdGroupID INNER JOIN
			IBNR.dbo.LossPick T2 ON
				Fin.FinProdGroup=T2.LossPickFinProdGroup collate database_default and (@Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod ) and LossPickSource='DRAGON'

		--replaced where clauses to join Condition (IBNR Refactor)
		--WHERE
			--LossPickSource='DRAGON'
			--@Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  


		-- Canada specfic loss picks
		UPDATE 
			work.IBNR_Current_WorkTable_Gross_Dragon_US
		SET
			LossPercentage=T2.LossPickLossPercent,
			AlaePercentage=T2.LossPickALAEPercent
		FROM
			work.IBNR_Current_WorkTable_Gross_Dragon_US T1 INNER JOIN
			IBNR.map.TransactionInsurer Ins ON
				T1.TransactionInsurerID=Ins.TransactionInsurerID and  Ins.TransactionInsurerCode='DNA' 
					INNER JOIN
			IBNR.map.Country Country  ON	
				T1.RiskLocationCountryID=Country.CountryID and Country.Country='Canada' INNER JOIN
			IBNR.dbo.LossPick T2  ON
				T1.ActuarialLOB=T2.ActuarialLOB and LossPickSource='CANADA' AND @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod

		--replaced where clauses to join Conditions (IBNR Refactor)
		--WHERE
			 --LossPickSource='CANADA' AND Country.Country='Canada' and Ins.TransactionInsurerCode='DNA'
			 --AND @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  

		-- Override specfic loss picks 
		UPDATE 
			work.IBNR_Current_WorkTable_Gross_Dragon_US
		SET
			LossPercentage=T2.LossPickLossPercent,
			AlaePercentage=T2.LossPickALAEPercent
		FROM
			work.IBNR_Current_WorkTable_Gross_Dragon_US T1 INNER JOIN
			IBNR.dbo.LossPick T2  ON
				T1.ActuarialLOB=T2.ActuarialLOB and LossPickSource in ('OVERRIDE')
			AND @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod 
		
		--replaced where clauses to join Condition (IBNR Refactor)
		--WHERE
		--	LossPickSource in ('OVERRIDE')
		--	AND @Period_ITD BETWEEN LossPickStartPeriod AND LossPickEndPeriod  

	TRUNCATE TABLE IBNR.work.StageDragonGrs

	INSERT INTO 
		IBNR.work.StageDragonGrs
		(
			PartitionKey,
			SunPeriod, 
			AllocationSourceID, 
			PolicySourceID,
			PolicyNumber, 
			ActuarialLOBID, 
			ActuarialLob,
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
			PolicyQuarter, 
			PolicyMonth, 
			Sol2Key, 
			AssuredCountryID, 
			RiskLocationCountryID, 
			FinProdGroupID, 
			TransactionLobID, 
			EarnPremUSD, 
			GroupTotal_EarnedPremUSD,
			GrossIBNR,
			GroupTotal_GrossIBNR,
			GrossRatio,
			AlaePercentage,
			LossPercentage,
			GrossAlaeIBNR,
			GrossLossIBNR,
			AdhocAllocationFlag,
			OrigCurCode,
			EarnPremOrigCur,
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
			GrossIBNROrigCur
		)
	SELECT 
		@PartitionKey AS PartitionKey,
		@SunPeriod AS SunPeriod,
		@AllocationSourceID, 
		PolicySourceID,
		PolicyNumber, 
		ActuarialLOBID, 
		Main.ActuarialLOB,
		TransactionInsurerID, 
		TransactionBranchID, 
		T1.SunT1CodeID, 
		T2.SunT2CodeID, 
		AssumedDirectFlag, 
		PolicyYear, 
		TransactionASLOBID, 
		StateCodeID, 
		TransactionICP, 
		TransactionICPFlag,
		AccidentYear, 
		PolicyQuarter, 
		PolicyMonth, 
		Sol2Key, 
		AssuredCountryID, 
		RiskLocationCountryID, 
		FinProdGroupID, 
		TransactionLobID, 
		EarnPremUSD, 
		GroupTotal_EarnedPremUSD,
		0 AS GrossIBNR,
		0 AS GroupTotal_GrossIBNR,
		0 AS GrossRatio,
		AlaePercentage AS AlaePercentage,
		LossPercentage AS LossPercentage,
		0 AS GrossAlaeIBNR,
		0 AS GrossLossIBNR,
		@AdhocAllocationFlag,
		OrigCurCode,
		EarnPremOrigCur,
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
		0 AS GrossIBNROrigCur
	FROM
		work.IBNR_Current_WorkTable_Gross_Dragon_US Main INNER JOIN
		IBNR.map.ActuarialLob ActLob (NOLOCK) ON Main.ActuarialLob=ActLob.ActuarialLob INNER JOIN
		IBNR.map.SunT1Code T1 (NOLOCK) ON Main.Sun_T1_Code=T1.Sun_T1_Code INNER JOIN
		IBNR.map.SunT2Code T2 (NOLOCK) ON Main.Sun_T2_Code=T2.Sun_T2_Code 


	PRINT 'End Insert: ' + CAST(GETDATE() AS VARCHAR(100))

	IF EXISTS (SELECT * FROM sys.indexes WHERE name='idxDragonGrossWork' AND object_id=OBJECT_ID('work.StageDragonGrs'))
	BEGIN
		DROP INDEX idxDragonGrossWork ON IBNR.work.StageDragonGrs
	END

	CREATE INDEX idxDragonGrossWork ON IBNR.work.StageDragonGrs (ActuarialLob, AccidentYear) INCLUDE (EarnPremUSD,GroupTotal_EarnedPremUSD,AlaePercentage,LossPercentage)


END		-- END Check for ForceBuild



			-- Reset values in case this is a rerun of Adhoc/Regular to clear out the prior values
				UPDATE 
					IBNR.work.StageDragonGrs 
				SET 
					GroupTotal_GrossIBNR=0,
					GrossIBNR=0,
					GrossRatio=0,
					GrossAlaeIBNR=0,
					GrossLossIBNR=0,
					GrossIBNROrigCur=0

				UPDATE 
					IBNR.work.StageDragonGrs
				SET
					GroupTotal_GrossIBNR=ADJ.Adj_Qtr_Gross_IBNR,
					GrossRatio=CASE WHEN GroupTotal_EarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/GroupTotal_EarnedPremUSD  ELSE 0 END,
					GrossIBNR= (CASE WHEN GroupTotal_EarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/GroupTotal_EarnedPremUSD  ELSE 0 END) * CAST(ADJ.Adj_Qtr_Gross_IBNR as FLOAT),
					GrossAlaeIBNR=(CASE WHEN GroupTotal_EarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/GroupTotal_EarnedPremUSD ELSE 0 END) * CAST(ADJ.Adj_Qtr_Gross_IBNR as FLOAT) * AlaePercentage,
					GrossLossIBNR=(CASE WHEN GroupTotal_EarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/GroupTotal_EarnedPremUSD ELSE 0 END) * CAST(ADJ.Adj_Qtr_Gross_IBNR as FLOAT) * LossPercentage
				FROM
					IBNR.work.StageDragonGrs T1 INNER JOIN
					IBNR.dbo.Adjustments_Qtr ADJ ON T1.AccidentYear=ADJ.Adj_Qtr_Accident_Year collate database_default and ADJ.Adj_Qtr_Period=@Period_ITD AND
						T1.ActuarialLOB=ADJ.Adj_Qtr_Reserve_Group  collate database_default AND ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag
						AND ADJ.PolicySource='DRAGON'
				
				--replaced where clauses to join Condition (IBNR Refactor)
				--WHERE
				--	ADJ.Adj_Qtr_Period=@Period_ITD
				--	AND ISNULL(ADJ.AdhocAllocationFlag,0)=@AdhocAllocationFlag

				-- OC Calculation
				UPDATE 
					IBNR.work.StageDragonGrs 
				SET 
					GrossIbnrOrigCur=CASE WHEN EarnPremUSD <>0 THEN (GrossIBNR/EarnPremUSD) * EarnPremOrigCur ELSE 0 END

	


-- Partition switch out of old data if it exists in IBNR_History_Direct_Detail_Key for this partitionkey (formatted combination of sunperiod and allocationsourceid)
--	TRUNCATE TABLE work.IBNR_Current_WorkTable_Gross_Dragon_US_OUT

	PRINT 'Start Insert to IN table:' + CAST(GETDATE() AS VARCHAR(100))
	
	EXEC admin.spCreatPartitionWorkTables 'DragonGrs' -- No spaces allowed, the proc will remove them

	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_DragonGrs_PartitionKey' )
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_DragonGrs_IN
		DROP CONSTRAINT IBNR_History_Swap_DragonGrs_PartitionKey
	END	


	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_DragonGrs_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_DragonGrs_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql


		
	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	-- Switch out existing partition
	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_DragonGrs_OUT

-- Since the entire partition was switched out it may also include adhoc/non-adhoc.  We need to include any adhoc/non-adhoc allocation
-- data in the flip back in.  ie.  if the current allocation proc run is for Adhoc only if we don't include the existing non-adhoc that was in 
-- the history partition table it won't be included in the switch back in of the current IN partition (unless the insert below is processes as well).
	DECLARE @AdhocAllocationFlag_Inclusion BIT 
	SET @AdhocAllocationFlag_Inclusion=CASE WHEN @AdhocAllocationFlag=1 THEN 0 ELSE 1 END 


-- Populate the partition swap IN table with existing staged data and the missing adhoc/regular allocation data from the OUT partition
	INSERT INTO 
		IBNR.work.IBNR_History_Swap_DragonGrs_IN
		(
			PartitionKey,
			SunPeriod, 
			AllocationSourceID, 
			PolicySourceID,
			PolicyNumber, 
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
			AssuredCountryID, 
			RiskLocationCountryID, 
			FinProdGroupID, 
			TransactionLobID, 
			CatAllocation, 
			EarnPremUSD, 
			GrossIBNR, 
			AdhocAllocationFlag, 
			AlaePercentage, 
			LossPercentage, 
			GrossAlaeIBNR, 
			GrossLossIBNR,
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
			GrossIbnrOrigCur
		)
	SELECT 
		PartitionKey,
		SunPeriod,
		AllocationSourceID, 
		PolicySourceID,
		PolicyNumber, 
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
		AssuredCountryID, 
		RiskLocationCountryID, 
		FinProdGroupID, 
		TransactionLobID, 
		0 AS CatAllocation, 
		EarnPremUSD, 
		GrossIBNR, 
		@AdhocAllocationFlag AS AdhocAllocationFlag, 
		AlaePercentage, 
		LossPercentage, 
		GrossAlaeIBNR, 
		GrossLossIBNR,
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
		GrossIbnrOrigCur
	FROM
		IBNR.work.StageDragonGrs (NOLOCK)
	WHERE
		GrossIBNR <>0

-- Missing data from the OUT partition based on the adhocallocation option chosen
	INSERT INTO 
		IBNR.work.IBNR_History_Swap_DragonGrs_IN
		(
			PartitionKey,
			SunPeriod, 
			AllocationSourceID, 
			PolicySourceID,
			PolicyNumber, 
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
			AssuredCountryID, 
			RiskLocationCountryID, 
			FinProdGroupID, 
			TransactionLobID, 
			CatAllocation, 
			EarnPremUSD, 
			GrossIBNR, 
			AdhocAllocationFlag, 
			AlaePercentage, 
			LossPercentage, 
			GrossAlaeIBNR, 
			GrossLossIBNR,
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
			GrossIbnrOrigCur
		)
	SELECT 
			PartitionKey,
			SunPeriod, 
			AllocationSourceID, 
			PolicySourceID,
			PolicyNumber, 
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
			AssuredCountryID, 
			RiskLocationCountryID, 
			FinProdGroupID, 
			TransactionLobID, 
			CatAllocation, 
			EarnPremUSD, 
			GrossIBNR, 
			AdhocAllocationFlag, 
			AlaePercentage, 
			LossPercentage, 
			GrossAlaeIBNR, 
			GrossLossIBNR,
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
			GrossIbnrOrigCur
	FROM
		IBNR.work.IBNR_History_Swap_DragonGrs_OUT (NOLOCK)
	WHERE
		AdhocAllocationFlag=@AdhocAllocationFlag_Inclusion

	


	ALTER TABLE work.IBNR_History_Swap_DragonGrs_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 
	PRINT 'END Switch partition to History Direct table:' + CAST(GETDATE() AS VARCHAR(100))

	-- Empty the swap table to free up space
--	TRUNCATE TABLE work.IBNR_History_Swap_DragonGrs_OUT





	-------------------------------------------------------------
	-- UPDATE LastBuild Date for Dragon Gross Allocation Process
	--------------------------------------------------------------

	UPDATE  
		IBNR.admin.LastBuild 
	SET 
		LastBuildDate= GETDATE()
	WHERE
		AllocationSourceID=@AllocationSourceID	AND
		AdhocAllocationFlag=@AdhocAllocationFlag

END

