-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyChangeCalc_Genius_INT_Key_OC_Refactor


-- sp_IBNR_QuarterlyChangeCalc_Genius_INT_Key_OC_Refactor '2023012' ,0
CREATE       PROCEDURE [dbo].[sp_IBNR_QuarterlyChangeCalc_Genius_INT_Key_OC_Refactor]
	@Period VARCHAR(10), @AdhocAllocationFlag SMALLINT=0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyChangeCalc_Genius_INT_Key_OC_Refactor
	**		Desc:	Quarterly change in IBNR calc from previous quarter

	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		07/15/2014	Gray Eastaugh	Initial verstion
	**		09/17/2014	Gray Eastaugh	Update for bermuda Retro to distinguish Genius INT
			11/24/2014	Gray Eastaugh	Update for Adhoc Allocation Flag
			03/25/2015	Gray Eastaugh	Update to undo the Bermuda retro change as it's causing issues - switch to use Company table instead
			04/27/2015	Gray Eastaugh	Changes to use key history table for performance improvements
			06/08/2015	Gray Eastaugh	Change to use allocationsource for monthly change calculation
			08/20/2015	Gray Eastaugh	Changes related to OC and L codes
			06/08/2016	Gray Eastuagh	Change to include AY flip
			2016-12-12	Gray Eastaugh	Update to include Sol2Key
			2020-06-09	Gray Eastaugh	Update to factor in no actuarial close Q1 and Q3
			2024-10-21  Infosys         Update to include Q1,Q3 Special Adjustments Changes 

	******************************************************************************/
BEGIN

	SET NOCOUNT ON
	SET ANSI_WARNINGS OFF 
	
		
DECLARE @AllocationSourceID TINYINT 
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Genius INT'
DECLARE @AllocationSourceChar VARCHAR(3)
SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(@AllocationSourceID AS VARCHAR(2)) ))+ CAST(@AllocationSourceID	AS VARCHAR(2))


DECLARE @Period_Current VARCHAR(7)
DECLARE @Period_Prev VARCHAR(7)
DECLARE @Month_Period_Prev VARCHAR(7)
DECLARE @Period_SpecialAdjustment VARCHAR(7)    ---IBNR Refactor - Q1/Q3 Adjustment related changes

SET @Period_Current=@Period
SET @Period_Prev = CASE 
					WHEN RIGHT(@Period_Current,2)  IN ('03','06') THEN CAST((CAST(LEFT(@Period_Current,4) as INT) -1) AS CHAR(4)) + '012' -- Prior year since current period is Q1 or Q2
					WHEN RIGHT(@Period_Current,2)  IN ('09','12') THEN LEFT(@Period_Current,4) + '006'
					END 

---IBNR Refactor - Q1/Q3 Adjustment related changes					
SET @Period_SpecialAdjustment = CASE 
					WHEN RIGHT(@Period_Current,2)  IN ('12') THEN CAST((CAST(LEFT(@Period_Current,4) as INT)) AS CHAR(4)) + '009' 
					WHEN RIGHT(@Period_Current,2)  IN ('06') THEN LEFT(@Period_Current,4) + '003'
					END
					
/*SET @Period_Prev = CASE RIGHT(@Period_Current,2)
					WHEN '03' THEN CAST((CAST(LEFT(@Period_Current,4) as INT) -1) AS CHAR(4)) + '012' -- Prior year since current period is Q1
					WHEN '06' THEN LEFT(@Period_Current,4) + '003'
					WHEN '09' THEN LEFT(@Period_Current,4) + '006'
					WHEN '12' THEN LEFT(@Period_Current,4) + '009'
					END 

-- Initial Setup of Table for QTR Loss/CatLoss
DECLARE @Period_Start_Month VARCHAR(10)
SELECT @Period_Start_Month=CASE	RIGHT(@Period_Current,2)
							WHEN '03' THEN LEFT(@Period_Current,5) + '01'
							WHEN '06' THEN LEFT(@Period_Current,5) + '04'
							WHEN '09' THEN LEFT(@Period_Current,5) + '07'
							WHEN '12' THEN LEFT(@Period_Current,5) + '10'
							END 
*/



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
			OnShoreFlag VARCHAR(10) NULL,
			GrossIBNRMonthly float NULL,
			CededIBNRMonthly float NULL,
			GrossIBNRMonthlyOrigCur float NULL,
			CededIBNRMonthlyOrigCur float NULL,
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
			OrigCurCode VARCHAR(3) NULL,
			Sol2Key INT NULL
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
					OnShoreFlag,
					GrossIBNRMonthly,
					CededIBNRMonthly,
					GrossIBNRMonthlyOrigCur,
					CededIBNRMonthlyOrigCur,
					FinProdGroup,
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
					OnShoreFlag,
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
					FinProdGroup,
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
					IBNR.dbo.IBNR_WorkTable_Monthly_Final --T1 INNER JOIN
--					IBNR.map.TransactionInsurer Comp ON
--						T1.TransactionInsurerCode=Comp.TransactionInsurerCode
				WHERE
					SunPeriod IN (@LastIBNRMonthYTD,@Month_Period_Prev)
					AND AllocationSource='Genius Int'
--					AND ISNULL(AwwFlag,'N') <>'Y'
--					AND T1.PolicySource='GENIUS'
--					AND Comp.USA=0
--					AND ISNULL(T1.LloydsFlag,0)=0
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
					OnShoreFlag,
					FinProdGroup,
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
		OnShoreFlagID,
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRCurrent, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRPrevious,
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRSpecialAdjustment, ---IBNR Refactor - Q1/Q3 Adjustment related changes
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRCurrent, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRPrevious,
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRSpecialAdjustment, ---IBNR Refactor - Q1/Q3 Adjustment related changes
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRCurrentOrigCur, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRPreviousOrigCur,
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes 
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRCurrentOrigCur, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRPreviousOrigCur,
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes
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
		Sol2Key
	INTO 
		#tmpSummaryKey
	FROM
		IBNR.dbo.IBNR_History_Direct_Detail_Key Main
	WHERE
--		SunPeriod IN (@Period_Current,@Period_Prev)
--		AND AllocationSourceID=@AllocationSourceID
		
		PartitionKey IN 
		(
		
		CAST(CAST(LEFT(@Period_Current,4) AS VARCHAR(4)) + CAST(RIGHT(@Period_Current,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT),
		CAST(CAST(LEFT(@Period_Prev,4) AS VARCHAR(4)) + CAST(RIGHT(@Period_Prev,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  
		---IBNR Refactor - Q1/Q3 Adjustment related changes
		,
CAST(CAST(LEFT(@Period_SpecialAdjustment,4) AS VARCHAR(4)) + CAST(RIGHT(@Period_SpecialAdjustment,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  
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
		OnShoreFlagID,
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
		Sol2Key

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
		MapOnShore.OnShoreFlag,
		GrossIBNRCurrent, 
		GrossIBNRPrevious,
		GrossIBNRSpecialAdjustment, ---IBNR Refactor - Q1/Q3 Adjustment related changes
		CededIBNRCurrent, 
		CededIBNRPrevious,
		CededIBNRSpecialAdjustment, ---IBNR Refactor - Q1/Q3 Adjustment related changes
		GrossIBNRCurrentOrigCur, 
		GrossIBNRPreviousOrigCur,
		GrossIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes
		CededIBNRCurrentOrigCur, 
		CededIBNRPreviousOrigCur,
		CededIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes
		FinProdGroup,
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
		IBNR.map.OnShoreFlag MapOnShore ON Main.OnShoreFlagID=MapOnShore.OnShoreFlagID LEFT OUTER JOIN
		IBNR.map.StateCode MapState ON Main.StateCodeID=MapState.StateCodeID LEFT OUTER JOIN
		IBNR.map.FinProdGroup MapFinProd ON Main.FinProdGroupID=MapFinProd.FinProdGroupID

PRINT 'End Quarterly Final: ' + CAST(GETDATE() AS VARCHAR(100))

		DELETE IBNR.dbo.IBNR_History_Direct_Changes WHERE SunPeriod=@Period_Current	AND	AllocationSource='Genius INT' AND ISNULL(AdhocAllocationFlag,0)=0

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
			OnShoreFlag,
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
			FinProdGroup,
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
			'Genius INT' as AllocationSource,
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
			CASE WHEN ISNULL(CombinedTotal.OnShoreFlag,'-9999') IN ('-9999','Uncoded') THEN NULL ELSE CombinedTotal.OnShoreFlag END OnShoreFlag,
			SUM(GrossIBNRCurrent - GrossIBNRMonthly - GrossIBNRPrevious - GrossIBNRSpecialAdjustment - CatLossTotal) as GrossIBNRQtrChange, ---IBNR Refactor - Q1/Q3 Adjustment related changes
			SUM(GrossIBNRCurrent) GrossIBNRCurrent, 
			SUM(GrossIBNRPrevious) GrossIBNRPrevious,
			SUM(GrossIBNRMonthly) GrossIBNRMonthly,
			SUM(CatLossTotal) as GrossCatLoss,
			SUM(CededIBNRCurrent + CededIBNRMonthly - CededIBNRPrevious - CededIBNRSpecialAdjustment + CatLossTotalCeded) as CededIBNRQtrChange, ---IBNR Refactor - Q1/Q3 Adjustment related changes
			SUM(CededIBNRCurrent) CededIBNRCurrent, 
			SUM(CededIBNRPrevious) CededIBNRPrevious,
			SUM(CededIBNRMonthly) CededIBNRMonthly,
			SUM(CatLossTotalCeded) as CededCatLoss,
			SUM(GrossIBNRCurrentOrigCur - GrossIBNRMonthlyOrigCur - GrossIBNRPreviousOrigCur - GrossIBNRSpecialAdjustmentOrigCur - CatLossTotalOrigCur) as GrossIBNRQtrChangeOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes
			SUM(GrossIBNRCurrentOrigCur) GrossIBNRCurrentOrigCur, 
			SUM(GrossIBNRPreviousOrigCur) GrossIBNRPreviousOrigCur,
			SUM(GrossIBNRMonthlyOrigCur) GrossIBNRMonthlyOrigCur,
			SUM(CatLossTotalOrigCur) as GrossCatLossOrigCur,
			SUM(CededIBNRCurrentOrigCur + CededIBNRMonthlyOrigCur - CededIBNRPreviousOrigCur - CededIBNRSpecialAdjustmentOrigCur + CatLossTotalCededOrigCur) as CededIBNRQtrChangeOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes
			SUM(CededIBNRCurrentOrigCur) CededIBNRCurrentOrigCur, 
			SUM(CededIBNRPreviousOrigCur) CededIBNRPreviousOrigCur,
			SUM(CededIBNRMonthlyOrigCur) CededIBNRMonthlyOrigCur,
			SUM(CatLossTotalCededOrigCur) as CededCatLossOrigCur,
			0 as AdhocAllocationFlag,
			FinProdGroup,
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
				OnShoreFlag,
				ISNULL(GrossIBNRCurrent,0) AS GrossIBNRCurrent,
				ISNULL(GrossIBNRPrevious,0) AS GrossIBNRPrevious,
				ISNULL(GrossIBNRSpecialAdjustment,0) AS GrossIBNRSpecialAdjustment, ---IBNR Refactor - Q1/Q3 Adjustment related changes
				ISNULL(CededIBNRCurrent,0) AS CededIBNRCurrent,
				ISNULL(CededIBNRPrevious,0) AS CededIBNRPrevious,
				ISNULL(CededIBNRSpecialAdjustment,0) AS CededIBNRSpecialAdjustment, ---IBNR Refactor - Q1/Q3 Adjustment related changes
				CAST(0 as FLOAT) as	GrossIBNRMonthly,
				CAST(0 as FLOAT) as	CededIBNRMonthly,	
				CAST(0 as FLOAT) as	CatLossTotal,
				CAST(0 as FLOAT) as	CatLossTotalCeded,
				ISNULL(GrossIBNRCurrentOrigCur,0) AS GrossIBNRCurrentOrigCur,
				ISNULL(GrossIBNRPreviousOrigCur,0) AS GrossIBNRPreviousOrigCur,
				ISNULL(GrossIBNRSpecialAdjustmentOrigCur,0) AS GrossIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes
				ISNULL(CededIBNRCurrentOrigCur,0) AS CededIBNRCurrentOrigCur,
				ISNULL(CededIBNRPreviousOrigCur,0) AS CededIBNRPreviousOrigCur,
				ISNULL(CededIBNRSpecialAdjustmentOrigCur,0) AS CededIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes
				CAST(0 as FLOAT) as	GrossIBNRMonthlyOrigCur,
				CAST(0 as FLOAT) as	CededIBNRMonthlyOrigCur,	
				CAST(0 as FLOAT) as	CatLossTotalOrigCur,
				CAST(0 as FLOAT) as	CatLossTotalCededOrigCur,
				FinProdGroup,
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
				OnShoreFlag,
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
				CAST(0 as FLOAT) AS CededIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes
				ISNULL(GrossIBNRMonthlyOrigCur,0) AS GrossIBNRMonthlyOrigCur,
				ISNULL(CededIBNRMonthlyOrigCur,0) AS CededIBNRMonthlyOrigCur,				
				CAST(0 as FLOAT) as	CatLossTotalOrigCur,
				CAST(0 as FLOAT) as	CatLossTotalCededOrigCur	,
				FinProdGroup,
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
				#tmpMonthly 
		UNION ALL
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
				OnShoreFlag,
				CAST(0 as FLOAT) as GrossIBNRCurrent,
				CAST(0 as FLOAT) as GrossIBNRPrevious,
				CAST(0 as FLOAT) as GrossIBNRSpecialAdjustment, ---IBNR Refactor - Q1/Q3 Adjustment related changes
				CAST(0 as FLOAT) as CededIBNRCurrent,
				CAST(0 as FLOAT) as CededIBNRPrevious,
				CAST(0 as FLOAT) as CededIBNRSpecialAdjustment, ---IBNR Refactor - Q1/Q3 Adjustment related changes
				CAST(0 as FLOAT) as GrossIBNRMonthly,
				CAST(0 as FLOAT) as CededIBNRMonthly,
				ISNULL(CatLossTotal,0) CatLossTotal, 
				ISNULL(CatLossTotalCeded,0) CatLossTotalCeded,
				CAST(0 as FLOAT) as GrossIBNRCurrentOrigCur,
				CAST(0 as FLOAT) as GrossIBNRPreviousOrigCur,
				CAST(0 as FLOAT) as GrossIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes
				CAST(0 as FLOAT) as CededIBNRCurrentOrigCur,
				CAST(0 as FLOAT) as CededIBNRPreviousOrigCur,
				CAST(0 as FLOAT) as CededIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor - Q1/Q3 Adjustment related changes
				CAST(0 as FLOAT) as GrossIBNRMonthlyOrigCur,
				CAST(0 as FLOAT) as CededIBNRMonthlyOrigCur,
				ISNULL(CatLossTotalOrigCur,0) CatLossTotalOrigCur, 
				ISNULL(CatLossTotalCededOrigCur,0) CatLossTotalCededOrigCur,
				FinProdGroup,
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
				IBNR.dbo.IBNR_WorkTable_QTD_Final_Summary T1 --INNER JOIN
			--	IBNR.map.TransactionInsurer Comp ON
			--		T1.TransactionInsurerCode=Comp.TransactionInsurerCode
			WHERE 
				SunPeriod=@Period_Current 
				AND AllocationSource='Genius Int'
			--	AND ISNULL(AwwFlag,'N') ='N'
			--	AND T1.PolicySource='GENIUS'
			--	AND T1.TransactionInsurerCode NOT IN ('AWAL','AWLL')
			--	AND Comp.USA=0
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
			CASE WHEN ISNULL(CombinedTotal.OnShoreFlag,'-9999') IN ('-9999','Uncoded') THEN NULL ELSE CombinedTotal.OnShoreFlag END,
			FinProdGroup,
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

--		EXEC dbo.sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix @Period,'Genius INT'


	END

IF @AdhocAllocationFlag=1
	BEGIN
		DELETE IBNR.dbo.IBNR_History_Direct_Changes WHERE SunPeriod=@Period_Current	AND	AllocationSource='Genius Int' AND ISNULL(AdhocAllocationFlag,0)=1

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
			OnShoreFlag,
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
			'Genius INT' as AllocationSource,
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
			CASE WHEN ISNULL(MapOnShore.OnShoreFlag,'-9999') IN ('-9999','Uncoded') THEN NULL ELSE MapOnShore.OnShoreFlag END AS OnShoreFlag,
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
			IBNR.map.OnShoreFlag MapOnShore ON Main.OnShoreFlagID=MapOnShore.OnShoreFlagID LEFT OUTER JOIN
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
			CASE WHEN ISNULL(MapOnShore.OnShoreFlag,'-9999') IN ('-9999','Uncoded') THEN NULL ELSE MapOnShore.OnShoreFlag END,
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


