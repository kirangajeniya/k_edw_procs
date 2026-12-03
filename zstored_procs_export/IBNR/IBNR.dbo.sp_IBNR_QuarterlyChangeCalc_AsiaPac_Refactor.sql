-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyChangeCalc_AsiaPac_Refactor


-- sp_IBNR_QuarterlyChangeCalc_AsiaPac_Refactor '2020012' ,0
CREATE       PROCEDURE [dbo].[sp_IBNR_QuarterlyChangeCalc_AsiaPac_Refactor]
	@Period VARCHAR(10),@CatFlag SMALLINT=0, @AdhocAllocationFlag SMALLINT=0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyChangeCalc_AsiaPac_Refactor
	**		Desc:	Quarterly change in IBNR calc from previous quarter

	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2018-05-09	Gray Eastaugh	Initial verstion
			2020-06-09	Gray Eastaugh	Update to factor in no actuarial close Q1 and Q3
			2021-04-27	Gray Eastaugh	Updates for Genius Australia processing in AsiaPac stream	
			2021-04-30	Gray Eastaugh	Update to calculate reporting currency changes
			2021-05-13	Gray Eastaugh	Updaet to include AsiaPac Cat allocation stream 
			2021-11-25	Gray Eastaugh	Update to remove USD field calc (unless it's for Labuan)
			2023-05-05  Rochamberlain   Update to add USD field calc
			2024-11-01  Infosys         Update to add Q1,Q3 Adjustments related code changes 
	******************************************************************************/
BEGIN

	SET NOCOUNT ON
	SET ANSI_WARNINGS OFF 
	
		
DECLARE @AllocationSourceID TINYINT , @AllocationSource VARCHAR(15)
SELECT @AllocationSourceID=AllocationSourceID,@AllocationSource=AllocationSource FROM IBNR.map.AllocationSource WHERE AllocationSource=CASE WHEN @CatFlag=0 THEN 'AsiaPac' ELSE 'AsiaPac Cat' END 
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))


DECLARE @Period_Current VARCHAR(7)
DECLARE @Period_Prev VARCHAR(7)
DECLARE @Month_Period_Prev VARCHAR(7)
DECLARE @Period_SpecialAdjustment VARCHAR(7)   ---IBNR Refactor - Q1/Q3 Adjustment related changes

SET @Period_Current=@Period
SET @Period_Prev = CASE 
					WHEN RIGHT(@Period_Current,2)  IN ('03','06') THEN CAST((CAST(LEFT(@Period_Current,4) as INT) -1) AS CHAR(4)) + '012' -- Prior year since current period is Q1 or Q2
					WHEN RIGHT(@Period_Current,2)  IN ('09','12') THEN LEFT(@Period_Current,4) + '006'
					END 
					
					--**********IBNR Refactor - Q1/Q3 Adjustment related changes*******
					
SET @Period_SpecialAdjustment = CASE 
					WHEN RIGHT(@Period_Current,2)  IN ('12') THEN CAST((CAST(LEFT(@Period_Current,4) as INT)) AS CHAR(4)) + '009' 
					WHEN RIGHT(@Period_Current,2)  IN ('06') THEN LEFT(@Period_Current,4) + '003'
					END


-- Create Summary table for interim monthly changes
DECLARE @LastIBNRMonthYTD VARCHAR(7)  -- This is the 'real' date to use for claim or earnings based calcs
SELECT @LastIBNRMonthYTD=MAX(SunPeriod) FROM IBNR.dbo.IBNR_WorkTable_Monthly_Final -- The last month that we have run Monthly IBNR Process

IF @AdhocAllocationFlag=0 
	BEGIN

		IF @Period<@LastIBNRMonthYTD  
		  BEGIN
			SET @LastIBNRMonthYTD=@Period	
		  END


		CREATE TABLE #tmpMonthly
			(
			AllocationSource VARCHAR(15) NULL,
			PolicySource varchar(15) NULL,
			ActuarialLOB varchar(75) NULL,
			Sun_T1_Code varchar(1) NULL,
			Sun_T2_Code varchar(10) NULL,
			TransactionBranchCode varchar(10) NULL,
			TransactionInsurerCode varchar(10) NULL,
			AccidentYear INT NULL,
			AssumedDirectFlag varchar(1) NULL,
			StateCode varchar(10) NULL,
			PolicyYear int NULL,
			TransactionASLOB varchar(10) NULL,
			TransactionICP decimal(6,5) NULL,
			AssuredCountry varchar(100) NULL,
			RiskLocationCountry varchar(100) NULL,
			GrossIBNRMonthly float NULL,
			CededIBNRMonthly float NULL,
			GrossIBNRMonthlyOrigCur float NULL,
			CededIBNRMonthlyOrigCur float NULL,
			GrossIBNRMonthlyRpt1Cur float NULL,
			CededIBNRMonthlyRpt1Cur float NULL,
			FinProdGroup VARCHAR(20) NULL,
			MBU VARCHAR(3) NULL,
			L01 VARCHAR(3) NULL, 
			L02 VARCHAR(3) NULL,
			L03 VARCHAR(7) NULL,
			L04 VARCHAR(9) NULL,
			L05 VARCHAR(8) NULL,
			L06 VARCHAR(4) NULL,
			L07 VARCHAR(15) NULL,
			L08 VARCHAR(15) NULL,
			L09 VARCHAR(15) NULL,
			L10 VARCHAR(10) NULL,
			GD1  VARCHAR(10) NULL,
--			GD8 VARCHAR(10) NULL,
			OrigCurCode VARCHAR(3) NULL,
			Sol2Key INT NULL,
			Rpt1CurCode VARCHAR(3) NULL
			)


		IF LEFT(@Period_Prev,4) = LEFT(@Period_Current,4)
			BEGIN  -- This is 2nd, 3rd, or 4th quarter so need to subtract previous QTR YTD monthly amount from current QTR to get accurate amount
				PRINT '2nd, 3rd,4th Quarter - subtracting previous QTR monthly YTD amount for monthly period change'
				SET @Month_Period_Prev=@Period_Prev
			END
		ELSE
			BEGIN	
				PRINT 'First quarter - simply take first quarter YTD amount for monthly period change'
				SET @Month_Period_Prev='0000000' -- This will not match an entry in the monthly table so only the current period will be used (1st quarter)
			END	

		SELECT @LastIBNRMonthYTD as LastMonth, @Month_Period_Prev as PriorMonthlyPeriod

			INSERT INTO
				#tmpMonthly
				(
					AllocationSource,
					PolicySource ,
					ActuarialLOB,
					Sun_T1_Code,
					Sun_T2_Code,
					TransactionBranchCode,
					TransactionInsurerCode,
					AccidentYear,
					AssumedDirectFlag,
					StateCode,
					PolicyYear,
					TransactionASLOB,
					TransactionICP,
					AssuredCountry,
					RiskLocationCountry,
					GrossIBNRMonthly,
					CededIBNRMonthly,
					GrossIBNRMonthlyOrigCur,
					CededIBNRMonthlyOrigCur,
					GrossIBNRMonthlyRpt1Cur,
					CededIBNRMonthlyRpt1Cur,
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
--					GD8,
					OrigCurCode,
					Sol2Key,
					Rpt1CurCode
				)
				SELECT
					@AllocationSource AS AllocationSource,					
					PolicySource, 
					ActuarialLOB,
					Sun_T1_Code, 
					Sun_T2_Code, 
					TransactionBranchCode,
					TransactionInsurerCode, 
					AccidentYear, 
					AssumedDirectFlag, 
					StateCode, 
					PolicyYear, 
					TransactionASLOB, 
					TransactionICP, 
					AssuredCountry,
					RiskLocationCountry,
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN GrossIBNRChange
							WHEN SunPeriod=@Month_Period_Prev THEN GrossIBNRChange * -1 
						END) as GrossIBNRMonth,
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN CededIBNRChange
							WHEN SunPeriod=@Month_Period_Prev THEN CededIBNRChange * -1 
						END) as CededIBNRMonth,
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN GrossIBNRChangeOrigCur
							WHEN SunPeriod=@Month_Period_Prev THEN GrossIBNRChangeOrigCur * -1 
						END) as GrossIBNRMonthOrigCur,
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN CededIBNRChangeOrigCur
							WHEN SunPeriod=@Month_Period_Prev THEN CededIBNRChangeOrigCur * -1 
						END) as CededIBNRMonthOrigCur,
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN GrossIBNRChangeRpt1
							WHEN SunPeriod=@Month_Period_Prev THEN GrossIBNRChangeRpt1 * -1 
						END) as GrossIBNRMonthRpt1Cur,
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN CededIBNRChangeRpt1
							WHEN SunPeriod=@Month_Period_Prev THEN CededIBNRChangeRpt1 * -1 
						END) as CededIBNRMonthRpt1Cur,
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
--					GD8,
					OrigCurCode,
					Sol2Key,
					Rpt1CurCode
				FROM
					IBNR.dbo.IBNR_WorkTable_Monthly_Final 
				WHERE
					SunPeriod IN (@LastIBNRMonthYTD,@Month_Period_Prev)
					AND AllocationSource='AsiaPac'
					AND ISNUMERIC(L04)=CASE WHEN @CatFlag=0 THEN 1 ELSE 0 END
				GROUP BY
					PolicySource,
					ActuarialLOB,
					Sun_T1_Code, 
					Sun_T2_Code, 
					TransactionBranchCode, 
					TransactionInsurerCode, 
					AccidentYear, 
					AssumedDirectFlag, 
					StateCode, 
					PolicyYear, 
					TransactionASLOB, 
					TransactionICP,
					AssuredCountry,
					RiskLocationCountry ,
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
--					GD8,
					OrigCurCode,
					Sol2Key,
					Rpt1CurCode
				HAVING
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN GrossIBNRChange
							WHEN SunPeriod=@Month_Period_Prev THEN GrossIBNRChange * -1 
						END) <>0 
					OR 
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN CededIBNRChange
							WHEN SunPeriod=@Month_Period_Prev THEN CededIBNRChange * -1 
						END) <> 0
					OR
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN GrossIBNRChangeOrigCur
							WHEN SunPeriod=@Month_Period_Prev THEN GrossIBNRChangeOrigCur * -1 
						END) <>0 
					OR 
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN CededIBNRChangeOrigCur
							WHEN SunPeriod=@Month_Period_Prev THEN CededIBNRChangeOrigCur * -1 
						END) <> 0
					OR
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN GrossIBNRChangeRpt1
							WHEN SunPeriod=@Month_Period_Prev THEN GrossIBNRChangeRpt1 * -1 
						END) <>0 
					OR 
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN CededIBNRChangeRpt1
							WHEN SunPeriod=@Month_Period_Prev THEN CededIBNRChangeRpt1 * -1 
						END) <> 0
									
	
PRINT 'Start Quarterly : ' + CAST(GETDATE() AS VARCHAR(100))


	SELECT
		PolicySourceID, 
		ActuarialLOBID,
		SunT1CodeID, 
		SunT2CodeID, 
		TransactionBranchID, 
		TransactionInsurerID, 
		AccidentYear, 
		AssumedDirectFlag, 
		StateCodeID, 
		PolicyYear, 
		TransactionASLOBID, 
		TransactionICP, 
		AssuredCountryID,
		RiskLocationCountryID,
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRCurrent, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRPrevious,
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRSpecialAdjustment, ---IBNR Refactor - Q1/Q3 Adjustment related changes
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRCurrent, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRPrevious,
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRSpecialAdjustment,---IBNR Refactor - Q1/Q3 Adjustment related changes
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRCurrentOrigCur, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRPreviousOrigCur,
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRSpecialAdjustmentOrigCur,  ---IBNR Refactor - Q1/Q3 Adjustment related changes
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRCurrentOrigCur, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRPreviousOrigCur,
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes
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
--		GD8,
		OrigCurCode,
		Sol2Key,		
		Rpt1CurCode,
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN Main.GrossIbnrRpt1Cur ELSE 0 END as FLOAT)) as GrossIbnrCurrentRpt1, 
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN GrossIbnrRpt1Cur ELSE 0 END as FLOAT)) as GrossIbnrPreviousRpt1,
		---IBNR Refactor - Q1/Q3 Adjustment related changes
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN Main.GrossIbnrRpt1Cur ELSE 0 END as FLOAT)) as GrossIBNRSpecialAdjustmentRpt1Cur,
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN Main.CededIbnrRpt1Cur ELSE 0 END as FLOAT)) as CededIBNRCurrentRpt1, 
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN Main.CededIbnrRpt1Cur ELSE 0 END as FLOAT)) as CededIBNRPreviousRpt1,
		---IBNR Refactor - Q1/Q3 Adjustment related changes
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN Main.CededIbnrRpt1Cur ELSE 0 END as FLOAT)) as CededIBNRSpecialAdjustmentRpt1Cur

	INTO 
		#tmpSummaryKey
	FROM
		IBNR.dbo.IBNR_History_Direct_Detail_Key Main
	WHERE
		PartitionKey IN (CAST(CAST(LEFT(@Period_Current,4) AS VARCHAR(4)) + CAST(RIGHT(@Period_Current,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT),
		CAST(CAST(LEFT(@Period_Prev,4) AS VARCHAR(4)) + CAST(RIGHT(@Period_Prev,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT) 
		---IBNR Refactor - Q1/Q3 Adjustment related changes
		,CAST(CAST(LEFT(@Period_SpecialAdjustment,4) AS VARCHAR(4)) + CAST(RIGHT(@Period_SpecialAdjustment,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)
		)
	group by 
		PolicySourceID, 
		ActuarialLOBID,
		SunT1CodeID, 
		SunT2CodeID, 
		TransactionBranchID, 
		TransactionInsurerID, 
		AccidentYear, 
		AssumedDirectFlag, 
		StateCodeID, 
		PolicyYear, 
		TransactionASLOBID, 
		TransactionICP, 
		AssuredCountryID,
		RiskLocationCountryID,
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
--		GD8,
		OrigCurCode,
		Sol2Key,
		Rpt1CurCode

PRINT 'End Quarterly Tmp: ' + CAST(GETDATE() AS VARCHAR(100))


	SELECT
		PolicySource, 
		ActuarialLOB,
		Sun_T1_Code, 
		Sun_T2_Code, 
		TransactionBranchCode, 
		TransactionInsurerCode, 
		AccidentYear, 
		AssumedDirectFlag, 
		MapState.StateCode, 
		PolicyYear, 
		TransactionASLOB, 
		TransactionICP, 
		AsrdCountry.Country AS  AssuredCountry,
		RiskCountry.Country AS  RiskLocationCountry,
		GrossIBNRCurrent, 
		GrossIBNRPrevious,
		GrossIBNRSpecialAdjustment,    ---IBNR Refactor - Q1/Q3 Adjustment related changes
		CededIBNRCurrent, 
		CededIBNRPrevious,
		CededIBNRSpecialAdjustment,    ---IBNR Refactor - Q1/Q3 Adjustment related changes
		GrossIBNRCurrentOrigCur, 
		GrossIBNRPreviousOrigCur,
		GrossIBNRSpecialAdjustmentOrigCur,  ---IBNR Refactor - Q1/Q3 Adjustment related changes	
		CededIBNRCurrentOrigCur, 
		CededIBNRPreviousOrigCur,
		CededIBNRSpecialAdjustmentOrigCur,    ---IBNR Refactor - Q1/Q3 Adjustment related changes	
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
--		GD8,
		OrigCurCode,
		Sol2Key,
		Rpt1CurCode,
		Main.GrossIbnrCurrentRpt1, 
		GrossIBNRPreviousRpt1,
		GrossIBNRSpecialAdjustmentRpt1Cur,    ---IBNR Refactor - Q1/Q3 Adjustment related changes
		CededIBNRCurrentRpt1, 
		CededIBNRPreviousRpt1,
		CededIBNRSpecialAdjustmentRpt1Cur    ---IBNR Refactor - Q1/Q3 Adjustment related changes
	
	INTO 
		#tmpSummary
	FROM
		#tmpSummaryKey Main INNER JOIN
		IBNR.map.TransactionInsurer Insurer ON Main.TransactionInsurerID=Insurer.TransactionInsurerID INNER JOIN
		IBNR.map.TransactionBranch Branch ON Main.TransactionBranchID=Branch.TransactionBranchID  INNER JOIN
		IBNR.map.ActuarialLob ActLob ON Main.ActuarialLobID=ActLob.ActuarialLobID INNER JOIN
		IBNR.map.SunT1Code SunT1 ON Main.SunT1CodeID=SunT1.SunT1CodeID INNER JOIN
		IBNR.map.SunT2Code SunT2 ON Main.SunT2CodeID=SunT2.SunT2CodeID INNER JOIN
		IBNR.map.PolicySource MapPolSource ON Main.PolicySourceID=MapPolSource.PolicySourceID LEFT OUTER JOIN
		IBNR.map.TransactionASLOB ASLOB ON Main.TransactionASLOBID=ASLOB.TransactionASLOBID LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry ON Main.AssuredCountryID=AsrdCountry.CountryID LEFT OUTER JOIN
		IBNR.map.Country RiskCountry ON Main.RiskLocationCountryID=RiskCountry.CountryID LEFT OUTER JOIN
		IBNR.map.StateCode MapState ON Main.StateCodeID=MapState.StateCodeID 

PRINT 'End Quarterly Final: ' + CAST(GETDATE() AS VARCHAR(100))


		SELECT 
			@Period_Current as SunPeriod,
			@AllocationSource as AllocationSource,
			@CatFlag as CatAllocation,
			PolicySource,
			ActuarialLOB,
			Sun_T1_Code,
			Sun_T2_Code,
			TransactionBranchCode,
			TransactionInsurerCode,
			AssumedDirectFlag,
			StateCode,
			PolicyYear,
			AccidentYear,
			TransactionASLOB,
			TransactionICP,
			AssuredCountry,
			RiskLocationCountry,

			--Commented out by Rochamberlain 

			--SUM(CASE WHEN CombinedTotal.Rpt1CurCode='USD' THEN (GrossIBNRCurrent - GrossIBNRMonthly - GrossIBNRPrevious - CatLossTotal) ELSE 0 END ) AS GrossIBNRQtrChange,
			--SUM(CASE WHEN CombinedTotal.Rpt1CurCode='USD' THEN (GrossIBNRCurrent)  ELSE 0 END )GrossIBNRCurrent, 
			--SUM(CASE WHEN CombinedTotal.Rpt1CurCode='USD' THEN (GrossIBNRPrevious) ELSE 0 END ) GrossIBNRPrevious,
			--SUM(CASE WHEN CombinedTotal.Rpt1CurCode='USD' THEN (GrossIBNRMonthly) ELSE 0 END ) GrossIBNRMonthly,
			--SUM(CASE WHEN CombinedTotal.Rpt1CurCode='USD' THEN (CatLossTotal) ELSE 0 END ) as GrossCatLoss,
			--SUM(CASE WHEN CombinedTotal.Rpt1CurCode='USD' THEN (CededIBNRCurrent + CededIBNRMonthly - CededIBNRPrevious + CatLossTotalCeded) ELSE 0 END ) as CededIBNRQtrChange,
			--SUM(CASE WHEN CombinedTotal.Rpt1CurCode='USD' THEN (CededIBNRCurrent) ELSE 0 END ) CededIBNRCurrent, 
			--SUM(CASE WHEN CombinedTotal.Rpt1CurCode='USD' THEN (CededIBNRPrevious) ELSE 0 END ) CededIBNRPrevious,
			--SUM(CASE WHEN CombinedTotal.Rpt1CurCode='USD' THEN (CededIBNRMonthly) ELSE 0 END ) CededIBNRMonthly,
			--SUM(CASE WHEN CombinedTotal.Rpt1CurCode='USD' THEN (CatLossTotalCeded) ELSE 0 END ) as CededCatLoss,

			--Added by Rochamberlain to include USD amounts when Report currency <> 'USD'
			---IBNR Refactor - Q1/Q3 Adjustment related changes
			--SUM(GrossIBNRCurrent - GrossIBNRMonthly - GrossIBNRPrevious - CatLossTotal)		 AS GrossIBNRQtrChange,
			SUM(GrossIBNRCurrent - GrossIBNRMonthly - GrossIBNRPrevious- GrossIBNRSpecialAdjustment - CatLossTotal) as GrossIBNRQtrChange,    --Q1,Q3 Special Adjustment Changes
			SUM(GrossIBNRCurrent)															 AS GrossIBNRCurrent, 
			SUM(GrossIBNRPrevious)															 AS GrossIBNRPrevious,
			SUM(GrossIBNRMonthly)															 AS GrossIBNRMonthly,
			SUM(CatLossTotal)																 AS GrossCatLoss,
			---IBNR Refactor - Q1/Q3 Adjustment related changes
			--SUM(CededIBNRCurrent + CededIBNRMonthly - CededIBNRPrevious + CatLossTotalCeded) AS CededIBNRQtrChange,
			SUM(CededIBNRCurrent + CededIBNRMonthly - CededIBNRPrevious - CededIBNRSpecialAdjustment  + CatLossTotalCeded) as CededIBNRQtrChange,    --Q1,Q3 Special Adjustment Changes
			SUM(CededIBNRCurrent)														     AS CededIBNRCurrent, 
			SUM(CededIBNRPrevious)															 AS CededIBNRPrevious,
			SUM(CededIBNRMonthly)														     AS CededIBNRMonthly,
			SUM(CatLossTotalCeded)															 AS CededCatLoss,
			---IBNR Refactor - Q1/Q3 Adjustment related changes
			--SUM(GrossIBNRCurrentOrigCur - GrossIBNRMonthlyOrigCur - GrossIBNRPreviousOrigCur - CatLossTotalOrigCur) as GrossIBNRQtrChangeOrigCur,
			SUM(GrossIBNRCurrentOrigCur - GrossIBNRMonthlyOrigCur - GrossIBNRPreviousOrigCur - GrossIBNRSpecialAdjustmentOrigCur - CatLossTotalOrigCur) as GrossIBNRQtrChangeOrigCur,   --Q1,Q3 Special Adjustment Changes 
			SUM(GrossIBNRCurrentOrigCur) GrossIBNRCurrentOrigCur, 
			SUM(GrossIBNRPreviousOrigCur) GrossIBNRPreviousOrigCur,
			SUM(GrossIBNRMonthlyOrigCur) GrossIBNRMonthlyOrigCur,
			SUM(CatLossTotalOrigCur) as GrossCatLossOrigCur,
			---IBNR Refactor - Q1/Q3 Adjustment related changes
			--SUM(CededIBNRCurrentOrigCur + CededIBNRMonthlyOrigCur - CededIBNRPreviousOrigCur + CatLossTotalCededOrigCur) as CededIBNRQtrChangeOrigCur,
			SUM(CededIBNRCurrentOrigCur + CededIBNRMonthlyOrigCur - CededIBNRPreviousOrigCur - CededIBNRSpecialAdjustmentOrigCur + CatLossTotalCededOrigCur) as CededIBNRQtrChangeOrigCur,   --Q1,Q3 Special Adjustment Changes
			SUM(CededIBNRCurrentOrigCur) CededIBNRCurrentOrigCur, 
			SUM(CededIBNRPreviousOrigCur) CededIBNRPreviousOrigCur,
			SUM(CededIBNRMonthlyOrigCur) CededIBNRMonthlyOrigCur,
			SUM(CatLossTotalCededOrigCur) as CededCatLossOrigCur,
			0 as AdhocAllocationFlag,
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
			Sol2Key,
			Rpt1CurCode,
			---IBNR Refactor - Q1/Q3 Adjustment related changes
			--SUM(GrossIBNRCurrentRpt1 - GrossIBNRMonthlyRpt1 - GrossIBNRPreviousRpt1 - CatLossTotalRpt1) as GrossIBNRQtrChangeRpt1,
			SUM(GrossIBNRCurrentRpt1 - GrossIBNRMonthlyRpt1 - GrossIBNRPreviousRpt1 - GrossIBNRSpecialAdjustmentRpt1Cur - CatLossTotalRpt1) as GrossIBNRQtrChangeRpt1, --Q1,Q3 Special Adjustment Changes	
			SUM(GrossIBNRCurrentRpt1) AS GrossIBNRCurrentRpt1, 
			SUM(GrossIBNRPreviousRpt1)AS  GrossIBNRPreviousRpt1,
			SUM(GrossIBNRMonthlyRpt1) AS GrossIBNRMonthlyRpt1,
			SUM(CatLossTotalRpt1) as GrossCatLossRpt1,
			---IBNR Refactor - Q1/Q3 Adjustment related changes
			--SUM(CededIBNRCurrentRpt1 + CededIBNRMonthlyRpt1 - CededIBNRPreviousRpt1 + CatLossTotalCededRpt1) as CededIBNRQtrChangeRpt1,
			SUM(CededIBNRCurrentRpt1 + CededIBNRMonthlyRpt1 - CededIBNRPreviousRpt1 - CededIBNRSpecialAdjustmentRpt1Cur + CatLossTotalCededRpt1) as CededIBNRQtrChangeRpt1, --Q1,Q3 Special Adjustment Changes	
			SUM(CededIBNRCurrentRpt1) AS CededIBNRCurrentRpt1, 
			SUM(CededIBNRPreviousRpt1) AS CededIBNRPreviousRpt1,
			SUM(CededIBNRMonthlyRpt1) AS CededIBNRMonthlyRpt1,
			SUM(CatLossTotalCededRpt1) as CededCatLossRpt1
		INTO #STG_IBNR_History_Direct_Changes
		FROM
		(
			SELECT
				PolicySource, 
				ActuarialLOB,
				Sun_T1_Code, 
				Sun_T2_Code, 
				TransactionBranchCode, 
				TransactionInsurerCode, 
				AccidentYear, 
				AssumedDirectFlag, 
				StateCode, 
				PolicyYear, 
				TransactionASLOB, 
				TransactionICP, 
				AssuredCountry,
				RiskLocationCountry,
				ISNULL(GrossIBNRCurrent,0) AS GrossIBNRCurrent,
				ISNULL(GrossIBNRPrevious,0) AS GrossIBNRPrevious,
				ISNULL(GrossIBNRSpecialAdjustment,0) AS GrossIBNRSpecialAdjustment,   ---IBNR Refactor - Q1/Q3 Adjustment related changes
				ISNULL(CededIBNRCurrent,0) AS CededIBNRCurrent,
				ISNULL(CededIBNRPrevious,0) AS CededIBNRPrevious,
				ISNULL(CededIBNRSpecialAdjustment,0) AS CededIBNRSpecialAdjustment,   ---IBNR Refactor - Q1/Q3 Adjustment related changes	
				CAST(0 as FLOAT) as	GrossIBNRMonthly,
				CAST(0 as FLOAT) as	CededIBNRMonthly,	
				CAST(0 as FLOAT) as	CatLossTotal,
				CAST(0 as FLOAT) as	CatLossTotalCeded,
				ISNULL(GrossIBNRCurrentOrigCur,0) AS GrossIBNRCurrentOrigCur,
				ISNULL(GrossIBNRPreviousOrigCur,0) AS GrossIBNRPreviousOrigCur,
				ISNULL(GrossIBNRSpecialAdjustmentOrigCur,0) AS GrossIBNRSpecialAdjustmentOrigCur,  ---IBNR Refactor - Q1/Q3 Adjustment related changes				
				ISNULL(CededIBNRCurrentOrigCur,0) AS CededIBNRCurrentOrigCur,
				ISNULL(CededIBNRPreviousOrigCur,0) AS CededIBNRPreviousOrigCur,
				ISNULL(CededIBNRSpecialAdjustmentOrigCur,0) AS CededIBNRSpecialAdjustmentOrigCur,  ---IBNR Refactor - Q1/Q3 Adjustment related changes			
				CAST(0 as FLOAT) as	GrossIBNRMonthlyOrigCur,
				CAST(0 as FLOAT) as	CededIBNRMonthlyOrigCur,	
				CAST(0 as FLOAT) as	CatLossTotalOrigCur,
				CAST(0 as FLOAT) as	CatLossTotalCededOrigCur,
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
				--GD8,
				OrigCurCode,
				Sol2Key,			
				Rpt1CurCode,
				ISNULL(GrossIBNRCurrentRpt1,0) AS GrossIBNRCurrentRpt1,
				ISNULL(GrossIBNRPreviousRpt1,0) AS GrossIBNRPreviousRpt1,
				ISNULL(GrossIBNRSpecialAdjustmentRpt1Cur,0) AS GrossIBNRSpecialAdjustmentRpt1Cur,  ---IBNR Refactor - Q1/Q3 Adjustment related changes		
				ISNULL(CededIBNRCurrentRpt1,0) AS CededIBNRCurrentRpt1,
				ISNULL(CededIBNRPreviousRpt1,0) AS CededIBNRPreviousRpt1,
				ISNULL(CededIBNRSpecialAdjustmentRpt1Cur,0) AS CededIBNRSpecialAdjustmentRpt1Cur,   ---IBNR Refactor - Q1/Q3 Adjustment related changes		
				CAST(0 as FLOAT) as	GrossIBNRMonthlyRpt1,
				CAST(0 as FLOAT) as	CededIBNRMonthlyRpt1,	
				CAST(0 as FLOAT) as	CatLossTotalRpt1,
				CAST(0 as FLOAT) as	CatLossTotalCededRpt1
			FROM
				#tmpSummary
		UNION ALL
			SELECT
				PolicySource, 
				ActuarialLOB,
				Sun_T1_Code, 
				Sun_T2_Code, 
				TransactionBranchCode, 
				TransactionInsurerCode, 
				AccidentYear, 
				AssumedDirectFlag, 
				StateCode, 
				PolicyYear, 
				TransactionASLOB, 
				TransactionICP, 
				AssuredCountry,
				RiskLocationCountry,
				CAST(0 as FLOAT) as GrossIBNRCurrent,
				CAST(0 as FLOAT) as GrossIBNRPrevious,
				CAST(0 as FLOAT) as GrossIBNRSpecialAdjustment, ---IBNR Refactor - Q1/Q3 Adjustment related changes				
				CAST(0 as FLOAT) as CededIBNRCurrent,
				CAST(0 as FLOAT) as CededIBNRPrevious,
				CAST(0 as FLOAT) as CededIBNRSpecialAdjustment, ---IBNR Refactor - Q1/Q3 Adjustment related changes				
				ISNULL(GrossIBNRMonthly,0) AS GrossIBNRMonthly,
				ISNULL(CededIBNRMonthly,0) AS CededIBNRMonthly,
				CAST(0 as FLOAT) as	CatLossTotal,
				CAST(0 as FLOAT) as	CatLossTotalCeded	,
				CAST(0 as FLOAT) as GrossIBNRCurrentOrigCur,
				CAST(0 as FLOAT) as GrossIBNRPreviousOrigCur,
				CAST(0 as FLOAT) AS GrossIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes				
				CAST(0 as FLOAT) as CededIBNRCurrentOrigCur,
				CAST(0 as FLOAT) as CededIBNRPreviousOrigCur,
				CAST(0 as FLOAT) AS CededIBNRSpecialAdjustmentOrigCur,   ---IBNR Refactor - Q1/Q3 Adjustment related changes				
				ISNULL(GrossIBNRMonthlyOrigCur,0) AS GrossIBNRMonthlyOrigCur,
				ISNULL(CededIBNRMonthlyOrigCur,0) AS CededIBNRMonthlyOrigCur,
				CAST(0 as FLOAT) as	CatLossTotalOrigCur,
				CAST(0 as FLOAT) as	CatLossTotalCededOrigCur	,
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
				--GD8,
				OrigCurCode,
				Sol2Key,			
				Rpt1CurCode,
				CAST(0 as FLOAT) as	GrossIBNRCurrentRpt1,
				CAST(0 as FLOAT) as	GrossIBNRPreviousRpt1,
				CAST(0 as FLOAT) as GrossIBNRSpecialAdjustmentRpt1Cur, ---IBNR Refactor - Q1/Q3 Adjustment related changes
				CAST(0 as FLOAT) as	CededIBNRCurrentRpt1,
				CAST(0 as FLOAT) as	CededIBNRPreviousRpt1,
				CAST(0 as FLOAT ) as CededIBNRSpecialAdjustmentRpt1Cur,  ---IBNR Refactor - Q1/Q3 Adjustment related changes
				ISNULL(GrossIBNRMonthlyRpt1Cur,0) as	GrossIBNRMonthlyRpt1,
				ISNULL(CededIBNRMonthlyRpt1Cur,0) as	CededIBNRMonthlyRpt1,	
				CAST(0 as FLOAT) as	CatLossTotalRpt1,
				CAST(0 as FLOAT) as	CatLossTotalCededRpt1
			FROM
				#tmpMonthly
/*		UNION ALL
			SELECT 
				T1.PolicySource, 
				ActuarialLOB,
				Sun_T1_Code, 
				Sun_T2_Code, 
				TransactionBranchCode, 
				T1.TransactionInsurerCode, 
				AccidentYear, 
				AssumedDirectFlag, 
				StateCode, 
				PolicyYear, 
				TransactionASLOB, 
				CAST(TransactionICP as DECIMAL(6,5)) as TransactionICP, 
				AssuredCountry,
				RiskLocationCountry,
				CAST(0 as FLOAT) as GrossIBNRCurrent,
				CAST(0 as FLOAT) as GrossIBNRPrevious,
				CAST(0 as FLOAT) as CededIBNRCurrent,
				CAST(0 as FLOAT) as CededIBNRPrevious,
				CAST(0 as FLOAT) as GrossIBNRMonthly,
				CAST(0 as FLOAT) as CededIBNRMonthly,
				ISNULL(CatLossTotal,0) CatLossTotal, 
				ISNULL(CatLossTotalCeded,0) CatLossTotalCeded,
				CAST(0 as FLOAT) as GrossIBNRCurrentOrigCur,
				CAST(0 as FLOAT) as GrossIBNRPreviousOrigCur,
				CAST(0 as FLOAT) as CededIBNRCurrentOrigCur,
				CAST(0 as FLOAT) as CededIBNRPreviousOrigCur,
				CAST(0 as FLOAT) as GrossIBNRMonthlyOrigCur,
				CAST(0 as FLOAT) as CededIBNRMonthlyOrigCur,
				ISNULL(CatLossTotalOrigCur,0) CatLossTotalOrigCur, 
				ISNULL(CatLossTotalCededOrigCur,0) CatLossTotalCededOrigCur,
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
				--GD8,
				OrigCurCode,
				Sol2Key,
				Rpt1CurCode,
				CAST(0 as FLOAT) as	GrossIBNRCurrentRpt1,
				CAST(0 as FLOAT) as	GrossIBNRPreviousRpt1,
				CAST(0 as FLOAT) as	CededIBNRCurrentRpt1,
				CAST(0 as FLOAT) as	CededIBNRPreviousRpt1,
				CAST(0 as FLOAT) as	GrossIBNRMonthlyRpt1,
				CAST(0 as FLOAT) as	CededIBNRMonthlyRpt1,	
				ISNULL(CatLossTotalRpt1Cur,0)  as	CatLossTotalRpt1,
				ISNULL(CatLossTotalCededRpt1Cur,0)  AS	CatLossTotalCededRpt1
			FROM 
				IBNR.dbo.IBNR_WorkTable_QTD_Final_Summary T1 
			WHERE 
				SunPeriod=@Period_Current 
				AND AllocationSource='AsiaPac'
*/
		) CombinedTotal
		GROUP BY
			PolicySource,
			ActuarialLOB,
			Sun_T1_Code,
			Sun_T2_Code,
			TransactionBranchCode,
			TransactionInsurerCode,
			AssumedDirectFlag,
			StateCode,
			PolicyYear,
			AccidentYear,
			TransactionASLOB,
			TransactionICP,
			AssuredCountry,
			RiskLocationCountry,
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
			Sol2Key,
			Rpt1CurCode


DECLARE @FXDate VARCHAR(8)

SELECT @FXDate = MAX(ExchangeRateDate)
FROM EDW_Preprod.dbo.LOOKUP_GENIUS_CURRENCYRATES
WHERE REPLACE(ExchangeRateDate,'/','0') <= @Period 

	DELETE IBNR.dbo.IBNR_History_Direct_Changes WHERE SunPeriod=@Period_Current	AND	AllocationSource=@AllocationSource AND ISNULL(AdhocAllocationFlag,0)=0

		INSERT INTO IBNR.dbo.IBNR_History_Direct_Changes
			(
			SunPeriod, 
			AllocationSource, 
			CatAllocation,
			PolicySource, 
			ActuarialLOB, 
			Sun_T1_Code, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			AssumedDirectFlag, 
			StateCode, 
			PolicyYear, 
			AccidentYear, 
			TransactionASLOB, 
			TransactionICP, 
			AssuredCountry, 
			RiskLocationCountry,
			GrossIBNRQtrChange, 
			GrossIBNRCurrent, 
			GrossIBNRPrevious, 
			GrossIBNRMonthly, 
			GrossCatLoss, 
			CededIBNRQtrChange, 
			CededIBNRCurrent, 
			CededIBNRPrevious, 
			CededIBNRMonthly, 
			CededCatLoss,
			GrossIBNRQtrChangeOrigCur, 
			GrossIBNRCurrentOrigCur, 
			GrossIBNRPreviousOrigCur, 
			GrossIBNRMonthlyOrigCur, 
			GrossCatLossOrigCur, 
			CededIBNRQtrChangeOrigCur, 
			CededIBNRCurrentOrigCur, 
			CededIBNRPreviousOrigCur, 
			CededIBNRMonthlyOrigCur, 
			CededCatLossOrigCur,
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
--			GD8,
			OrigCurCode,
			Sol2Key	,		
			Rpt1CurCode,
			GrossIBNRQtrChangeRpt1, 
			GrossIbnrCurrentRpt1, 
			GrossIBNRPreviousRpt1,
			GrossIBNRMonthlyRpt1, 
			GrossCatLossRpt1, 
			CededIBNRQtrChangeRpt1, 
			CededIBNRCurrentRpt1, 
			CededIBNRPreviousRpt1, 
			CededIBNRMonthlyRpt1, 
			CededCatLossRpt1
			)

		SELECT 
			@Period_Current as SunPeriod,
			@AllocationSource as AllocationSource,
			0 as CatAllocation,
			PolicySource,
			ActuarialLOB,
			Sun_T1_Code,
			Sun_T2_Code,
			TransactionBranchCode,
			TransactionInsurerCode,
			AssumedDirectFlag,
			StateCode,
			PolicyYear,
			AccidentYear,
			TransactionASLOB,
			TransactionICP,
			AssuredCountry,
			RiskLocationCountry,

			GrossIBNRQtrChange,
			GrossIBNRCurrent, 
			GrossIBNRPrevious,
			GrossIBNRMonthly,
			GrossCatLoss,
			CededIBNRQtrChange,
			CededIBNRCurrent, 
			CededIBNRPrevious,
			CededIBNRMonthly,
			CededCatLoss,

			GrossIBNRQtrChangeOrigCur,
			GrossIBNRCurrentOrigCur, 
			GrossIBNRPreviousOrigCur,
			GrossIBNRMonthlyOrigCur,
			GrossCatLossOrigCur,
			CededIBNRQtrChangeOrigCur,
			CededIBNRCurrentOrigCur, 
			CededIBNRPreviousOrigCur,
			CededIBNRMonthlyOrigCur,
			CededCatLossOrigCur,

			0 as AdhocAllocationFlag,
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
			Sol2Key,
			Rpt1CurCode,

			GrossIBNRQtrChangeRpt1,
			GrossIBNRCurrentRpt1, 
			GrossIBNRPreviousRpt1,
			GrossIBNRMonthlyRpt1,
			GrossCatLossRpt1,
			CededIBNRQtrChangeRpt1,
			CededIBNRCurrentRpt1, 
			CededIBNRPreviousRpt1,
			CededIBNRMonthlyRpt1,
			CededCatLossRpt1
				
		FROM #STG_IBNR_History_Direct_Changes STG
			   
	END

IF @AdhocAllocationFlag=1
	BEGIN
		DELETE IBNR.dbo.IBNR_History_Direct_Changes WHERE SunPeriod=@Period_Current	AND	AllocationSource='AsiaPac' AND ISNULL(AdhocAllocationFlag,0)=1

		INSERT INTO IBNR.dbo.IBNR_History_Direct_Changes
			(
			SunPeriod, 
			AllocationSource, 
			CatAllocation,
			PolicySource, 
			ActuarialLOB, 
			Sun_T1_Code, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			AssumedDirectFlag, 
			StateCode, 
			PolicyYear, 
			AccidentYear, 
			TransactionASLOB, 
			TransactionICP, 
			AssuredCountry, 
			RiskLocationCountry,
			GrossIBNRQtrChange, 
			GrossIBNRCurrent, 
			GrossIBNRPrevious, 
			GrossIBNRMonthly, 
			GrossCatLoss, 
			CededIBNRQtrChange, 
			CededIBNRCurrent, 
			CededIBNRPrevious, 
			CededIBNRMonthly, 
			CededCatLoss,
			GrossIBNRQtrChangeOrigCur, 
			GrossIBNRCurrentOrigCur, 
			GrossIBNRPreviousOrigCur, 
			GrossIBNRMonthlyOrigCur, 
			GrossCatLossOrigCur, 
			CededIBNRQtrChangeOrigCur, 
			CededIBNRCurrentOrigCur, 
			CededIBNRPreviousOrigCur, 
			CededIBNRMonthlyOrigCur, 
			CededCatLossOrigCur,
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
			Sol2Key
			)
		SELECT 
			@Period_Current as SunPeriod,
			'AsiaPac' as AllocationSource,
			0 as CatAllocation,
			MapPolSource.PolicySource,
			ActLob.ActuarialLOB,
			SunT1.Sun_T1_Code,
			SunT2.Sun_T2_Code,
			Branch.TransactionBranchCode,
			Insurer.TransactionInsurerCode,
			AssumedDirectFlag,
			MapState.StateCode,
			PolicyYear,
			AccidentYear,
			ASLOB.TransactionASLOB,
			TransactionICP,
			AsrdCountry.Country AS  AssuredCountry,
			RiskCountry.Country AS RiskLocationCountry,
			SUM(ISNULL(GrossIBNR,0)) as GrossIBNRQtrChange,
			SUM(ISNULL(GrossIBNR,0)) as GrossIBNRCurrent, 
			0 as GrossIBNRPrevious,
			0 as GrossIBNRMonthly,
			0 as GrossCatLoss,
			SUM(ISNULL(CededIBNR,0)) as CededIBNRQtrChange,
			SUM(ISNULL(CededIBNR,0)) as CededIBNRCurrent, 
			0 as CededIBNRPrevious,
			0 as CededIBNRMonthly,
			0 as CededCatLoss,
			SUM(ISNULL(GrossIBNROrigCur,0)) as GrossIBNRQtrChangeOrigCur,
			SUM(ISNULL(GrossIBNROrigCur,0)) as GrossIBNRCurrentOrigCur, 
			0 as GrossIBNRPreviousOrigCur,
			0 as GrossIBNRMonthlyOrigCur,
			0 as GrossCatLossOrigCur,
			SUM(ISNULL(CededIBNROrigCur,0)) as CededIBNRQtrChangeOrigCur,
			SUM(ISNULL(CededIBNROrigCur,0)) as CededIBNRCurrentOrigCur, 
			0 as CededIBNRPreviousOrigCur,
			0 as CededIBNRMonthlyOrigCur,
			0 as CededCatLossOrigCur,
			1 as AdhocAllocationFlag,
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
			Sol2Key
		FROM
			IBNR.dbo.IBNR_History_Direct_Detail_Key Main INNER JOIN
			IBNR.map.TransactionInsurer Insurer ON Main.TransactionInsurerID=Insurer.TransactionInsurerID INNER JOIN
			IBNR.map.TransactionBranch Branch ON Main.TransactionBranchID=Branch.TransactionBranchID  INNER JOIN
			IBNR.map.ActuarialLob ActLob ON Main.ActuarialLobID=ActLob.ActuarialLobID INNER JOIN
			IBNR.map.SunT1Code SunT1 ON Main.SunT1CodeID=SunT1.SunT1CodeID INNER JOIN
			IBNR.map.SunT2Code SunT2 ON Main.SunT2CodeID=SunT2.SunT2CodeID INNER JOIN
			IBNR.map.PolicySource MapPolSource ON Main.PolicySourceID=MapPolSource.PolicySourceID LEFT OUTER JOIN
			IBNR.map.TransactionASLOB ASLOB ON Main.TransactionASLOBID=ASLOB.TransactionASLOBID LEFT OUTER JOIN
			IBNR.map.Country AsrdCountry ON Main.AssuredCountryID=AsrdCountry.CountryID LEFT OUTER JOIN
			IBNR.map.Country RiskCountry ON Main.RiskLocationCountryID=RiskCountry.CountryID LEFT OUTER JOIN
			IBNR.map.StateCode MapState ON Main.StateCodeID=MapState.StateCodeID 
		WHERE
			SunPeriod=@Period AND AllocationSourceID=@AllocationSourceID AND AdhocAllocationFlag=1
		GROUP BY
			MapPolSource.PolicySource,
			ActLob.ActuarialLOB,
			SunT1.Sun_T1_Code,
			SunT2.Sun_T2_Code,
			Branch.TransactionBranchCode,
			Insurer.TransactionInsurerCode,
			AssumedDirectFlag,
			MapState.StateCode,
			PolicyYear,
			AccidentYear,
			ASLOB.TransactionASLOB,
			TransactionICP,
			AsrdCountry.Country,
			RiskCountry.Country,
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
			Sol2Key
	END
		 END



