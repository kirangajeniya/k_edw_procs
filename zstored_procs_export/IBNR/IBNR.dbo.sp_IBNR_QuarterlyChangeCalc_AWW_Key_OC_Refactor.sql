-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyChangeCalc_AWW_Key_OC_Refactor


-- sp_IBNR_QuarterlyChangeCalc_AWW_Key_OC_Refactor '2020006','USA'
CREATE   PROCEDURE [dbo].[sp_IBNR_QuarterlyChangeCalc_AWW_Key_OC_Refactor]
	@Period VARCHAR(7),
	@MasterRegion VARCHAR(5),
	@AdhocAllocationFlag BIT =0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyChangeCalc_AWW_Key_OC
	**		Desc:	Quarterly change in IBNR calc from previous quarter

	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2014-09-22	Gray Eastaugh	Initial verstion
			2015-05-04	Gray Eastaugh	Update to use Key history table
	**		2015-06-03	Gray Eastaugh	Update to use Allocation Source from monthly and quarterly change table
			2015-09-15	Gray Eastaugh	Update to include Lloyds specific fields for AWW
			2015-10-27	Gray Eastaugh	Update to include GL6 fields and original currency
			2016-12-12	Gray Eastaugh	Update to include Sol2Key field for reporting
			2020-06-09	Gray Eastaugh	Update to factor in no actuarial close Q1 and Q3
			2024-11-07  Infosys			Update to include Q1,Q3 adjustments in Quarterly Change Calculations

	******************************************************************************/

	SET NOCOUNT ON
	SET ANSI_WARNINGS OFF 
	

BEGIN

DECLARE @Period_Current VARCHAR(7)
DECLARE @Period_Prev VARCHAR(7)
DECLARE @Month_Period_Prev VARCHAR(7)
DECLARE @Period_SpecialAdjustment VARCHAR(7)  ---IBNR Refactor-Q1,Q3 Adjustment related changes

SET @Period_Current=@Period
/*
SET @Period_Prev = CASE RIGHT(@Period_Current,2)
					WHEN '03' THEN CAST((CAST(LEFT(@Period_Current,4) as INT) -1) AS CHAR(4)) + '012' -- Prior year since current period is Q1
					WHEN '06' THEN LEFT(@Period_Current,4) + '003'
					WHEN '09' THEN LEFT(@Period_Current,4) + '006'
					WHEN '12' THEN LEFT(@Period_Current,4) + '009'
					END 
*/

SET @Period_Prev = CASE 
					WHEN RIGHT(@Period_Current,2)  IN ('03','06') THEN CAST((CAST(LEFT(@Period_Current,4) as INT) -1) AS CHAR(4)) + '012' -- Prior year since current period is Q1 or Q2
					WHEN RIGHT(@Period_Current,2)  IN ('09','12') THEN LEFT(@Period_Current,4) + '006'
					END 

---IBNR Refactor-Q1,Q3 Adjustment related changes
					
SET @Period_SpecialAdjustment = CASE 
					WHEN RIGHT(@Period_Current,2)  IN ('12') THEN CAST((CAST(LEFT(@Period_Current,4) as INT)) AS CHAR(4)) + '009' 
					WHEN RIGHT(@Period_Current,2)  IN ('06') THEN LEFT(@Period_Current,4) + '003'
					END


/*
-- Initial Setup of Table for QTR Loss/CatLoss
DECLARE @Period_Start_Month VARCHAR(10)
SELECT @Period_Start_Month=CASE	RIGHT(@Period_Current,2)
							WHEN '03' THEN LEFT(@Period_Current,5) + '01'
							WHEN '06' THEN LEFT(@Period_Current,5) + '04'
							WHEN '09' THEN LEFT(@Period_Current,5) + '07'
							WHEN '12' THEN LEFT(@Period_Current,5) + '10'
							END 
*/

DECLARE @AWW_Stream VARCHAR(10)
SET @AWW_Stream = CASE WHEN @MasterRegion='USA' THEN 'Aww USA' ELSE 'Aww Int' END

DECLARE @AllocationSourceID TINYINT
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource=@AWW_Stream

IF @AdhocAllocationFlag=0 
BEGIN
	-- Create Summary table for interim monthly changes

	DECLARE @LastIBNRMonthYTD VARCHAR(7)  -- This is the 'real' date to use for claim or earnings based calcs
	SELECT @LastIBNRMonthYTD=MAX(SunPeriod) FROM IBNR.dbo.IBNR_WorkTable_Monthly_Final -- The last month that we have run Monthly IBNR Process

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
		FinProdGroup varchar(15) NOT NULL,
		StateCode varchar(10) NULL,
		PolicyYear int NULL,
		TransactionASLOB varchar(10) NULL,
		TransactionICP decimal(6,5) NULL,
		AssuredCountry varchar(100) NULL,
		RiskLocationCountry varchar(100) NULL,
		MasterAffiliateFlag varchar(5) NULL,
		[AFFILIATE_BRANCH_CD] varchar(20),
		[AFFILIATE_DEPT_CD] varchar(20),
		[AFFILIATE_GL_T1CODE] varchar(10),
		OnShoreFlag varchar(10),
		PropCasFlag VARCHAR(5),
		GrossIBNRMonthly float NULL,
		CededIBNRMonthly float NULL,
		GrossIBNRMonthlyOrigCur float NULL,
		CededIBNRMonthlyOrigCur float NULL,
		GrossIBNRMonthlyRpt1Cur float NULL,
		CededIBNRMonthlyRpt1Cur float NULL,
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
				PolicySource ,
				ActuarialLOB,
				Sun_T1_Code,
				Sun_T2_Code,
				TransactionBranchCode,
				TransactionInsurerCode,
				AccidentYear,
				AssumedDirectFlag,
				FinProdGroup,
				StateCode,
				PolicyYear,
				TransactionASLOB,
				TransactionICP,
				AssuredCountry,
				RiskLocationCountry,
				MasterAffiliateFlag,
				[AFFILIATE_BRANCH_CD],
				[AFFILIATE_DEPT_CD],
				[AFFILIATE_GL_T1CODE] ,
				OnShoreFlag,
				PropCasFlag,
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
				OrigCurCode,
				Sol2Key,
				Rpt1CurCode
			)
			SELECT
				T1.PolicySource, 
				ActuarialLOB,
				Sun_T1_Code, 
				Sun_T2_Code, 
				TransactionBranchCode,
				T1.TransactionInsurerCode, 
				AccidentYear, 
				AssumedDirectFlag, 
				ISNULL(FinProdGroup,'') AS FinProdGroup, 
				StateCode, 
				PolicyYear, 
				TransactionASLOB, 
				TransactionICP, 
				AssuredCountry,
				RiskLocationCountry,
				MasterAffiliateFlag,
				[AFFILIATE_BRANCH_CD],
				[AFFILIATE_DEPT_CD],
				[AFFILIATE_GL_T1CODE] ,
				OnShoreFlag,
				PropCasFlag,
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
				OrigCurCode,
				Sol2Key,
				Rpt1CurCode
			FROM
				IBNR.dbo.IBNR_WorkTable_Monthly_Final T1
			WHERE
				SunPeriod IN (@LastIBNRMonthYTD,@Month_Period_Prev)
				AND AllocationSource=@AWW_Stream
	--			AND ISNULL(AwwFlag,'N') ='Y'
	--			and MasterRegion=@MasterRegion
			GROUP BY
				T1.PolicySource,
				ActuarialLOB,
				Sun_T1_Code, 
				Sun_T2_Code, 
				TransactionBranchCode, 
				T1.TransactionInsurerCode, 
				AccidentYear, 
				AssumedDirectFlag, 
				ISNULL(FinProdGroup,'') , 
				StateCode, 
				PolicyYear, 
				TransactionASLOB, 
				TransactionICP,
				AssuredCountry,
				RiskLocationCountry ,
				MasterAffiliateFlag,
				[AFFILIATE_BRANCH_CD],
				[AFFILIATE_DEPT_CD],
				[AFFILIATE_GL_T1CODE] ,
				OnShoreFlag,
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
				Sol2Key,
				Rpt1CurCode
			HAVING
				SUM(
					CASE 
						WHEN SunPeriod=@LastIBNRMonthYTD THEN GrossIBNRChange
						WHEN SunPeriod=@Month_Period_Prev THEN GrossIBNRChange * -1 
					END) <>0 OR 
				SUM(
					CASE 
						WHEN SunPeriod=@LastIBNRMonthYTD THEN CededIBNRChange
						WHEN SunPeriod=@Month_Period_Prev THEN CededIBNRChange * -1 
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
			FinProdGroupID, 
			StateCodeID, 
			PolicyYear, 
			TransactionASLOBID, 
			TransactionICP, 
			AssuredCountryID,
			RiskLocationCountryID,
			OnShoreFlagID,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
			PropCasFlag,
			SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRCurrent, -- Exclude current quarter adhoc as it has to be rerun separately
			SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRPrevious,
			SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRSpecialAdjustment, --IBNR Refactor--Q1/Q3 Adjustment related changes-- 
			SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRCurrent, -- Exclude current quarter adhoc as it has to be rerun separately
			SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRPrevious,
			SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRSpecialAdjustment, --IBNR Refactor--Q1/Q3 Adjustment related changes--
			SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRCurrentOrigCur, -- Exclude current quarter adhoc as it has to be rerun separately
			SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRPreviousOrigCur,
			SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRSpecialAdjustmentOrigCur, --IBNR Refactor--Q1/Q3 Adjustment related changes--
			SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRCurrentOrigCur, -- Exclude current quarter adhoc as it has to be rerun separately
			SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRPreviousOrigCur,
			SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRSpecialAdjustmentOrigCur,  --IBNR Refactor--Q1/Q3 Adjustment related changes-- 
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
			SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN Main.GrossIbnrRpt1Cur ELSE 0 END as FLOAT)) as GrossIbnrCurrentRpt1, 
			SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN GrossIbnrRpt1Cur ELSE 0 END as FLOAT)) as GrossIbnrPreviousRpt1,
			SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN Main.GrossIbnrRpt1Cur ELSE 0 END as FLOAT)) as GrossIbnrSpecialAdjustmentRpt1,  --IBNR Refactor--Q1/Q3 Adjustment related changes-- 
			SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN Main.CededIbnrRpt1Cur ELSE 0 END as FLOAT)) as CededIBNRCurrentRpt1, 
			SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN Main.CededIbnrRpt1Cur ELSE 0 END as FLOAT)) as CededIBNRPreviousRpt1,
			SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN Main.CededIbnrRpt1Cur ELSE 0 END as FLOAT)) as CededIbnrSpecialAdjustmentRpt1  --IBNR Refactor--Q1/Q3 Adjustment related changes-- 		
		
		INTO 
			#tmpSummaryKey
		FROM
			IBNR.dbo.IBNR_History_Direct_Detail_Key Main
		WHERE
			SunPeriod IN (@Period_Current,@Period_Prev,@Period_SpecialAdjustment)  --IBNR Refactor--Q1/Q3 Adjustment related changes-- 
			AND AllocationSourceID=@AllocationSourceID
		group by 
			PolicySourceID, 
			ActuarialLOBID,
			SunT1CodeID, 
			SunT2CodeID, 
			TransactionBranchID, 
			TransactionInsurerID, 
			AccidentYear, 
			AssumedDirectFlag, 
			FinProdGroupID, 
			StateCodeID, 
			PolicyYear, 
			TransactionASLOBID, 
			TransactionICP, 
			AssuredCountryID,
			RiskLocationCountryID,
			OnShoreFlagID,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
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
			MapFinProd.FinProdGroup,
			MapState.StateCode, 
			PolicyYear, 
			TransactionASLOB, 
			TransactionICP, 
			AsrdCountry.Country AS  AssuredCountry,
			RiskCountry.Country AS  RiskLocationCountry,
			MapOnShore.OnShoreFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
			PropCasFlag,
			GrossIBNRCurrent, 
			GrossIBNRPrevious,
			GrossIBNRSpecialAdjustment, ---IBNR Refactor-Q1/Q3 Adjustment related changes--
			CededIBNRCurrent, 
			CededIBNRPrevious,
			CededIBNRSpecialAdjustment, ---IBNR Refactor-Q1/Q3 Adjustment related changes--
			GrossIBNRCurrentOrigCur, 
			GrossIBNRPreviousOrigCur,
			GrossIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor-Q1/Q3 Adjustment related changes--
			CededIBNRCurrentOrigCur, 
			CededIBNRPreviousOrigCur,
			CededIBNRSpecialAdjustmentOrigCur, ---IBNR Refactor-Q1/Q3 Adjustment related changes--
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
			Main.GrossIbnrCurrentRpt1, 
			GrossIBNRPreviousRpt1,
			GrossIbnrSpecialAdjustmentRpt1, ---IBNR Refactor-Q1/Q3 Adjustment related changes--
			CededIBNRCurrentRpt1, 
			CededIBNRPreviousRpt1,
			CededIbnrSpecialAdjustmentRpt1	---IBNR Refactor-Q1/Q3 Adjustment related changes--	
		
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


	DELETE IBNR.dbo.IBNR_History_Direct_Changes WHERE SunPeriod=@Period_Current	AND	AllocationSource=@Aww_Stream AND ISNULL(AdhocAllocationFlag,0)=0

	INSERT INTO IBNR.dbo.IBNR_History_Direct_Changes
		(
		SunPeriod, 
		AllocationSource, 
		CatAllocation,
		PolicySource, 
		ActuarialLOB, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		FinProdGroup, 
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
		AwwFlag,
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE] ,
		MasterRegion,
		OnShoreFlag,
		PropCasFlag,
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
		AdhocAllocationFlag,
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
		@AWW_Stream as AllocationSource,
		0 as CatAllocation,
		PolicySource,
		ActuarialLOB,
		Sun_T1_Code,
		Sun_T2_Code,
		FinProdGroup,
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
		'Y' as AwwFlag,
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE] ,
		@MasterRegion,
		NULLIF(OnShoreFlag,'Uncoded') AS  OnShoreFlag,
		PropCasFlag,
		--SUM(GrossIBNRCurrent - GrossIBNRMonthly - GrossIBNRPrevious - CatLossTotal) as GrossIBNRQtrChange, --IBNR Refactor--Q1/Q3 Adjustment related changes-- 
		SUM(GrossIBNRCurrent - GrossIBNRMonthly - GrossIBNRPrevious - GrossIBNRSpecialAdjustment - CatLossTotal) as GrossIBNRQtrChange,
		SUM(GrossIBNRCurrent) GrossIBNRCurrent, 
		SUM(GrossIBNRPrevious) GrossIBNRPrevious,
		SUM(GrossIBNRMonthly) GrossIBNRMonthly,
		SUM(CatLossTotal) as GrossCatLoss,
		--SUM(CededIBNRCurrent + CededIBNRMonthly - CededIBNRPrevious + CatLossTotalCeded) as CededIBNRQtrChange, --IBNR Refactor--Q1/Q3 Adjustment related changes-- 
		SUM(CededIBNRCurrent + CededIBNRMonthly - CededIBNRPrevious - CededIBNRSpecialAdjustment + CatLossTotalCeded) as CededIBNRQtrChange,
		SUM(CededIBNRCurrent) CededIBNRCurrent, 
		SUM(CededIBNRPrevious) CededIBNRPrevious,
		SUM(CededIBNRMonthly) CededIBNRMonthly,
		SUM(CatLossTotalCeded) as CededCatLoss,
		0 AS AdhocAllocationFlag,
		--SUM(GrossIBNRCurrentOrigCur - GrossIBNRMonthlyOrigCur - GrossIBNRPreviousOrigCur - CatLossTotalOrigCur) as GrossIBNRQtrChangeOrigCur, --IBNR Refactor--Q1/Q3 Adjustment related changes-- 
		SUM(GrossIBNRCurrentOrigCur - GrossIBNRMonthlyOrigCur - GrossIBNRPreviousOrigCur - GrossIBNRSpecialAdjustmentOrigCur - CatLossTotalOrigCur) as GrossIBNRQtrChangeOrigCur,
		SUM(GrossIBNRCurrentOrigCur) AS GrossIBNRCurrentOrigCur, 
		SUM(GrossIBNRPreviousOrigCur) AS GrossIBNRPreviousOrigCur, 
		SUM(GrossIBNRMonthlyOrigCur) AS GrossIBNRMonthlyOrigCur, 
		SUM(CatLossTotalOrigCur) AS GrossCatLossOrigCur, 
		--SUM(CededIBNRCurrentOrigCur + CededIBNRMonthlyOrigCur - CededIBNRPreviousOrigCur + CatLossTotalCededOrigCur) as CededIBNRQtrChangeOrigCur, --IBNR Refactor--Q1/Q3 Adjustment related changes--  
		SUM(CededIBNRCurrentOrigCur + CededIBNRMonthlyOrigCur - CededIBNRPreviousOrigCur - CededIBNRSpecialAdjustmentOrigCur + CatLossTotalCededOrigCur) as CededIBNRQtrChangeOrigCur, 
		SUM(CededIBNRCurrentOrigCur) AS CededIBNRCurrentOrigCur, 
		SUM(CededIBNRPreviousOrigCur) AS CededIBNRPreviousOrigCur, 
		SUM(CededIBNRMonthlyOrigCur) AS CededIBNRMonthlyOrigCur, 
		SUM(CatLossTotalCededOrigCur) AS CededCatLossOrigCur,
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
		--SUM(GrossIBNRCurrentRpt1 - GrossIBNRMonthlyRpt1 - GrossIBNRPreviousRpt1 - CatLossTotalRpt1) as GrossIBNRQtrChangeRpt1, --IBNR Refactor--Q1/Q3 Adjustment related changes-- 
		SUM(GrossIBNRCurrentRpt1 - GrossIBNRMonthlyRpt1 - GrossIBNRPreviousRpt1 - GrossIbnrSpecialAdjustmentRpt1 - CatLossTotalRpt1) as GrossIBNRQtrChangeRpt1,
		SUM(GrossIBNRCurrentRpt1) AS GrossIBNRCurrentRpt1, 
		SUM(GrossIBNRPreviousRpt1)AS  GrossIBNRPreviousRpt1,
		SUM(GrossIBNRMonthlyRpt1) AS GrossIBNRMonthlyRpt1,
		SUM(CatLossTotalRpt1) as GrossCatLossRpt1,
		--SUM(CededIBNRCurrentRpt1 + CededIBNRMonthlyRpt1 - CededIBNRPreviousRpt1 + CatLossTotalCededRpt1) as CededIBNRQtrChangeRpt1, --IBNR Refactor--Q1/Q3 Adjustment related changes-- 
		SUM(CededIBNRCurrentRpt1 + CededIBNRMonthlyRpt1 - CededIBNRPreviousRpt1 - CededIbnrSpecialAdjustmentRpt1 + CatLossTotalCededRpt1) as CededIBNRQtrChangeRpt1,
		SUM(CededIBNRCurrentRpt1) AS CededIBNRCurrentRpt1, 
		SUM(CededIBNRPreviousRpt1) AS CededIBNRPreviousRpt1,
		SUM(CededIBNRMonthlyRpt1) AS CededIBNRMonthlyRpt1,
		SUM(CatLossTotalCededRpt1) as CededCatLossRpt1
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
			FinProdGroup, 
			StateCode, 
			PolicyYear, 
			TransactionASLOB, 
			TransactionICP, 
			AssuredCountry,
			RiskLocationCountry,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
			OnShoreFlag,
			PropCasFlag,
			GrossIBNRCurrent,
			GrossIBNRPrevious,
			GrossIBNRSpecialAdjustment,	--IBNR Refactor - Q1/Q3 Adjustment related changes--
			CededIBNRCurrent,
			CededIBNRPrevious,
			CededIBNRSpecialAdjustment, --IBNR Refactor - Q1/Q3 Adjustment related changes--
			CAST(0 as FLOAT) as	GrossIBNRMonthly,
			CAST(0 as FLOAT) as	CededIBNRMonthly,	
			CAST(0 as FLOAT) as	CatLossTotal,
			CAST(0 as FLOAT) as	CatLossTotalCeded,
			ISNULL(GrossIBNRCurrentOrigCur,0) AS GrossIBNRCurrentOrigCur,
			ISNULL(GrossIBNRPreviousOrigCur,0) AS GrossIBNRPreviousOrigCur,
			ISNULL(GrossIBNRSpecialAdjustmentOrigCur,0) AS GrossIBNRSpecialAdjustmentOrigCur, --IBNR Refactor - Q1/Q3 Adjustment related changes--
			ISNULL(CededIBNRCurrentOrigCur,0) AS CededIBNRCurrentOrigCur,
			ISNULL(CededIBNRPreviousOrigCur,0) AS CededIBNRPreviousOrigCur,
			ISNULL(CededIBNRSpecialAdjustmentOrigCur,0) AS CededIBNRSpecialAdjustmentOrigCur, --IBNR Refactor - Q1/Q3 Adjustment related changes--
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
			OrigCurCode,
			Sol2Key,
			Rpt1CurCode,
			ISNULL(GrossIBNRCurrentRpt1,0) AS GrossIBNRCurrentRpt1,
			ISNULL(GrossIBNRPreviousRpt1,0) AS GrossIBNRPreviousRpt1,
			ISNULL(GrossIbnrSpecialAdjustmentRpt1,0) AS GrossIbnrSpecialAdjustmentRpt1, --IBNR Refactor - Q1/Q3 Adjustment related changes--
			ISNULL(CededIBNRCurrentRpt1,0) AS CededIBNRCurrentRpt1,
			ISNULL(CededIBNRPreviousRpt1,0) AS CededIBNRPreviousRpt1,
			ISNULL(CededIbnrSpecialAdjustmentRpt1,0) AS CededIbnrSpecialAdjustmentRpt1, --IBNR Refactor - Q1/Q3 Adjustment related changes--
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
			FinProdGroup, 
			StateCode, 
			PolicyYear, 
			TransactionASLOB, 
			TransactionICP, 
			AssuredCountry,
			RiskLocationCountry,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
			OnShoreFlag,
			PropCasFlag,
			CAST(0 as FLOAT) as GrossIBNRCurrent,
			CAST(0 as FLOAT) as GrossIBNRPrevious,
			CAST(0 as FLOAT) as GrossIBNRSpecialAdjustment, --IBNR Refactor - Q1/Q3 Adjustment related changes--
			CAST(0 as FLOAT) as CededIBNRCurrent,
			CAST(0 as FLOAT) as CededIBNRPrevious,
			CAST(0 as FLOAT) as CededIBNRSpecialAdjustment,	--IBNR Refactor - Q1/Q3 Adjustment related changes--	
			GrossIBNRMonthly,
			CededIBNRMonthly,
			CAST(0 as FLOAT) as	CatLossTotal,
			CAST(0 as FLOAT) as	CatLossTotalCeded	,
			CAST(0 as FLOAT)  AS GrossIBNRCurrentOrigCur,
			CAST(0 as FLOAT)  AS GrossIBNRPreviousOrigCur,
			CAST(0 as FLOAT)  AS GrossIBNRSpecialAdjustmentOrigCur, --IBNR Refactor - Q1/Q3 Adjustment related changes--
			CAST(0 as FLOAT)  AS CededIBNRCurrentOrigCur,
			CAST(0 as FLOAT)  AS CededIBNRPreviousOrigCur,
			CAST(0 as FLOAT)  AS CededIBNRSpecialAdjustmentOrigCur, --IBNR Refactor - Q1/Q3 Adjustment related changes--			
			GrossIBNRMonthlyOrigCur as	GrossIBNRMonthlyOrigCur,
			CededIBNRMonthlyOrigCur as	CededIBNRMonthlyOrigCur,	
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
			OrigCurCode,
			Sol2Key,
			Rpt1CurCode,
			CAST(0 as FLOAT) as	GrossIBNRCurrentRpt1,
			CAST(0 as FLOAT) as	GrossIBNRPreviousRpt1,
			CAST(0 as FLOAT) as	GrossIbnrSpecialAdjustmentRpt1, --IBNR Refactor - Q1/Q3 Adjustment related changes--			
			CAST(0 as FLOAT) as	CededIBNRCurrentRpt1,
			CAST(0 as FLOAT) as	CededIBNRPreviousRpt1,
			CAST(0 as FLOAT) as	CededIbnrSpecialAdjustmentRpt1, --IBNR Refactor - Q1/Q3 Adjustment related changes--			
			ISNULL(GrossIBNRMonthlyRpt1Cur,0) as	GrossIBNRMonthlyRpt1,
			ISNULL(CededIBNRMonthlyRpt1Cur,0) as	CededIBNRMonthlyRpt1,	
			CAST(0 as FLOAT) as	CatLossTotalRpt1,
			CAST(0 as FLOAT) as	CatLossTotalCededRpt1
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
			FinProdGroup, 
			StateCode, 
			PolicyYear, 
			TransactionASLOB, 
			CAST(TransactionICP as DECIMAL(6,5)) as TransactionICP, 
			AssuredCountry,
			RiskLocationCountry,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
			OnShoreFlag,
			PropCasFlag,
			CAST(0 as FLOAT) as GrossIBNRCurrent,
			CAST(0 as FLOAT) as GrossIBNRPrevious,
			CAST(0 as FLOAT) as GrossIBNRSpecialAdjustment, --IBNR Refactor - Q1/Q3 Adjustment related changes--
			CAST(0 as FLOAT) as CededIBNRCurrent,
			CAST(0 as FLOAT) as CededIBNRPrevious,
			CAST(0 as FLOAT) as CededIBNRSpecialAdjustment, --IBNR Refactor - Q1/Q3 Adjustment related changes--
			CAST(0 as FLOAT) as GrossIBNRMonthly,
			CAST(0 as FLOAT) as CededIBNRMonthly,
			CatLossTotal, 
			CatLossTotalCeded ,
			CAST(0 as FLOAT) AS GrossIBNRCurrentOrigCur,
			CAST(0 as FLOAT) AS GrossIBNRPreviousOrigCur,
			CAST(0 as FLOAT) AS GrossIBNRSpecialAdjustmentOrigCur, --IBNR Refactor - Q1/Q3 Adjustment related changes--
			CAST(0 as FLOAT) AS CededIBNRCurrentOrigCur,
			CAST(0 as FLOAT) AS CededIBNRPreviousOrigCur,
			CAST(0 as FLOAT) AS CededIBNRSpecialAdjustmentOrigCur, --IBNR Refactor - Q1/Q3 Adjustment related changes--	
			CAST(0 as FLOAT) as	GrossIBNRMonthlyOrigCur,
			CAST(0 as FLOAT) as	CededIBNRMonthlyOrigCur,	
			ISNULL(CatLossTotalOrigCur,0) AS CatLossTotalOrigCur,
			ISNULL(CatLossTotalCededOrigCur,0) AS CatLossTotalCededOrigCur,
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
			CAST('' AS VARCHAR(3)) AS Rpt1CurCode,
			CAST(0 as FLOAT) AS	GrossIBNRCurrentRpt1,
			CAST(0 as FLOAT) AS	GrossIBNRPreviousRpt1,
			CAST(0 as FLOAT) AS	GrossIbnrSpecialAdjustmentRpt1, --IBNR Refactor - Q1/Q3 Adjustment related changes--
			CAST(0 as FLOAT) AS	CededIBNRCurrentRpt1,
			CAST(0 as FLOAT) AS	CededIBNRPreviousRpt1,
			CAST(0 as FLOAT) AS	CededIbnrSpecialAdjustmentRpt1, --IBNR Refactor - Q1/Q3 Adjustment related changes--
			CAST(0 as FLOAT) AS	GrossIBNRMonthlyRpt1,
			CAST(0 as FLOAT) AS	CededIBNRMonthlyRpt1,	
			CAST(0 as FLOAT) AS	CatLossTotalRpt1,
			CAST(0 as FLOAT) AS	CatLossTotalCededRpt1
		FROM 
			IBNR.dbo.IBNR_WorkTable_QTD_Final_Summary T1 
		WHERE 
			SunPeriod=@Period_Current 
			AND AllocationSource=@AWW_Stream
	--		AND ISNULL(AwwFlag,'N') ='Y'
	--		AND MasterRegion=@MasterRegion
	) CombinedTotal
	GROUP BY
		PolicySource,
		ActuarialLOB,
		Sun_T1_Code,
		Sun_T2_Code,
		FinProdGroup,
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
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE] ,
		NULLIF(OnShoreFlag,'Uncoded'),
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
		Sol2Key,
		Rpt1CurCode
END -- AdhocALlocation check	

IF @AdhocAllocationFlag=1
	BEGIN

		DELETE IBNR.dbo.IBNR_History_Direct_Changes WHERE SunPeriod=@Period_Current	AND	AllocationSource=@Aww_Stream AND ISNULL(AdhocAllocationFlag,0)=1

		INSERT INTO IBNR.dbo.IBNR_History_Direct_Changes
			(
			SunPeriod, 
			AllocationSource, 
			CatAllocation,
			PolicySource, 
			ActuarialLOB, 
			Sun_T1_Code, 
			Sun_T2_Code, 
			FinProdGroup, 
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
			AwwFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
			MasterRegion,
			OnShoreFlag,
			PropCasFlag,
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
			AdhocAllocationFlag,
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
			@AWW_Stream as AllocationSource,
			0 as CatAllocation,
			PolicySource,
			ActuarialLOB,
			Sun_T1_Code,
			Sun_T2_Code,
			FinProdGroup,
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
			'Y' as AwwFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
			@MasterRegion,
			CASE WHEN OnShoreFlag='Uncoded' THEN '' ELSE OnShoreFlag END OnShoreFlag,
			PropCasFlag,
			SUM(GrossIBNR) as GrossIBNRQtrChange,
			SUM(GrossIBNR) GrossIBNRCurrent, 
			0 GrossIBNRPrevious,
			0 GrossIBNRMonthly,
			0 as GrossCatLoss,
			SUM(CededIBNR) as CededIBNRQtrChange,
			SUM(CededIBNR) CededIBNRCurrent, 
			0 CededIBNRPrevious,
			0 CededIBNRMonthly,
			0 as CededCatLoss,
			1 AS AdhocAllocationFlag,
			SUM(GrossIbnrOrigCur) as GrossIBNRQtrChangeOrigCur, 
			SUM(GrossIbnrOrigCur) AS GrossIBNRCurrentOrigCur, 
			0 AS GrossIBNRPreviousOrigCur, 
			0 AS GrossIBNRMonthlyOrigCur, 
			0 AS GrossCatLossOrigCur, 
			SUM(CededIbnrOrigCur) as CededIBNRQtrChangeOrigCur, 
			SUM(CededIbnrOrigCur) AS CededIBNRCurrentOrigCur, 
			0 AS CededIBNRPreviousOrigCur, 
			0 AS CededIBNRMonthlyOrigCur, 
			0 AS CededCatLossOrigCur,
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
			IBNR.dbo.IBNR_History_Direct_Detail Main 
		WHERE
			SunPeriod=@Period AND AllocationSource='Aww Int' AND AdhocAllocationFlag=1
		GROUP BY
			PolicySource, 
			ActuarialLOB, 
			Sun_T1_Code, 
			Sun_T2_Code, 
			FinProdGroup, 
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
			AwwFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
			MasterRegion,
			CASE WHEN OnShoreFlag='Uncoded' THEN '' ELSE OnShoreFlag END,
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
			Sol2Key

	END







END
