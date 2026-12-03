-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyChangeCalc_Genius_US_Key_OC_Refactor




CREATE PROCEDURE  [dbo].[sp_IBNR_QuarterlyChangeCalc_Genius_US_Key_OC_Refactor]
	@Period VARCHAR(7),
	@AdhocAllocationFlag TINYINT=0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyChangeCalc_Genius_US_Key_OC_Refactor
	**		Desc:	Quarterly change in IBNR calc from previous quarter

	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2014-07-31	Gray Eastaugh	Initial verstion
			2015-05-04	Gray Eastaugh	Update to use Key history table for performance improvements
	**		2015-06-01	Gray Eastaugh	Update to use allocation source field from monthly process
			2015-10-14	Gray Eastaugh	Update to use GL6 fields and original currency
			2016-06-06	Gray Eastaugh	Update to include AY flip
			2016-12-13	Gray Eastaugh	Update to include sol2key field for reporting needs
			2020-06-09	Gray Eastaugh	Update to factor in no actuarial close Q1 and Q3
			2024-10-29  Infosys			Update SP to include Q1,Q3 Special Adjustment related code changes
	******************************************************************************/

	SET NOCOUNT ON
	SET ANSI_WARNINGS OFF 
	

BEGIN

DECLARE @Period_Current VARCHAR(7)
DECLARE @Period_Prev VARCHAR(7)
DECLARE @Month_Period_Prev VARCHAR(7)
DECLARE @Period_SpecialAdjustment VARCHAR(7)   ---Q1,Q3 Special Adjustment Changes
SET @Period_Current=@Period
SET @Period_Prev = CASE 
					WHEN RIGHT(@Period_Current,2)  IN ('03','06') THEN CAST((CAST(LEFT(@Period_Current,4) as INT) -1) AS CHAR(4)) + '012' -- Prior year since current period is Q1 or Q2
					WHEN RIGHT(@Period_Current,2)  IN ('09','12') THEN LEFT(@Period_Current,4) + '006'
					END 
					
					--**********Q1/Q3 Adjustment related changes*******
					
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
	GrossIBNRMonthly float NULL,
	CededIBNRMonthly float NULL,
	GrossIBNRMonthlyOrigCur float NULL,
	CededIBNRMonthlyOrigCur float NULL,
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

/*
SELECT DISTINCT 
	Adj_Qtr_Reserve_Group as ActuarialLobCheck
INTO 
	#ActuarialIBNR
FROM
	IBNR.dbo.Adjustments_Qtr 
WHERE
	PolicySource='GENIUS' and Region='USA'
	AND REPLACE(Adj_Qtr_Period,'/','0')=@Period
*/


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
			GrossIBNRMonthly,
			CededIBNRMonthly,
			GrossIBNRMonthlyOrigCur,
			CededIBNRMonthlyOrigCur,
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
			IBNR.dbo.IBNR_WorkTable_Monthly_Final T1 INNER JOIN
			IBNR.map.TransactionInsurer Comp ON T1.TransactionInsurerCode=Comp.TransactionInsurerCode
		WHERE
			SunPeriod IN (@LastIBNRMonthYTD,@Month_Period_Prev)
			AND AllocationSource='Genius US'
		GROUP BY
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
			OrigCurCode,
			Sol2Key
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
				END) <> 0 OR
			SUM(
				CASE 
					WHEN SunPeriod=@LastIBNRMonthYTD THEN GrossIBNRChangeOrigCur
					WHEN SunPeriod=@Month_Period_Prev THEN GrossIBNRChangeOrigCur * -1 
				END) <>0 OR
			SUM(
				CASE 
					WHEN SunPeriod=@LastIBNRMonthYTD THEN CededIBNRChangeOrigCur
					WHEN SunPeriod=@Month_Period_Prev THEN CededIBNRChangeOrigCur * -1 
				END) <>0
									

DECLARE @AllocationSourceID TINYINT
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='Genius US'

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
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRSpecialAdjustment, --Q1,Q3 Special Adjustment Changes
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRCurrent, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRPrevious,
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRSpecialAdjustment,--Q1,Q3 Special Adjustment Changes
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRCurrentOrigCur, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRPreviousOrigCur,
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRSpecialAdjustmentOrigCur,  --Q1,Q3 Special Adjustment Changes
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRCurrentOrigCur, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRPreviousOrigCur,
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRSpecialAdjustmentOrigCur,--Q1,Q3 Special Adjustment Changes
		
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
		SunPeriod IN (@Period_Current,@Period_Prev,@Period_SpecialAdjustment)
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
		OrigCurCode,
		Sol2Key

PRINT 'End Quarterly Tmp: ' + CAST(GETDATE() AS VARCHAR(100))
	
	---Q1/Q3 Adjustment Changes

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
		GrossIBNRSpecialAdjustment,    --Q1,Q3 Special Adjustment Changes
		CededIBNRCurrent, 
		CededIBNRPrevious,
		CededIBNRSpecialAdjustment,    --Q1,Q3 Special Adjustment Changes
		GrossIBNRCurrentOrigCur, 
		GrossIBNRPreviousOrigCur,
		GrossIBNRSpecialAdjustmentOrigCur,  --Q1,Q3 Special Adjustment Changes
		CededIBNRCurrentOrigCur, 
		CededIBNRPreviousOrigCur,
		CededIBNRSpecialAdjustmentOrigCur,    --Q1,Q3 Special Adjustment Changes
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
		IBNR.map.StateCode MapState ON Main.StateCodeID=MapState.StateCodeID 

PRINT 'End Quarterly Final: ' + CAST(GETDATE() AS VARCHAR(100))

DELETE IBNR.dbo.IBNR_History_Direct_Changes WHERE SunPeriod=@Period_Current	AND	AllocationSource='Genius US' AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag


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
	'Genius US' as AllocationSource,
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
	SUM(GrossIBNRCurrent - GrossIBNRMonthly - GrossIBNRPrevious- GrossIBNRSpecialAdjustment - CatLossTotal) as GrossIBNRQtrChange,    --Q1,Q3 Special Adjustment Changes
	SUM(GrossIBNRCurrent) GrossIBNRCurrent, 
	SUM(GrossIBNRPrevious) GrossIBNRPrevious,
	SUM(GrossIBNRMonthly) GrossIBNRMonthly,
	SUM(CatLossTotal) as GrossCatLoss,
	SUM(CededIBNRCurrent + CededIBNRMonthly - CededIBNRPrevious - CededIBNRSpecialAdjustment  + CatLossTotalCeded) as CededIBNRQtrChange,    --Q1,Q3 Special Adjustment Changes
	SUM(CededIBNRCurrent) CededIBNRCurrent, 
	SUM(CededIBNRPrevious) CededIBNRPrevious,
	SUM(CededIBNRMonthly) CededIBNRMonthly,
	SUM(CatLossTotalCeded) as CededCatLoss,
	SUM(GrossIBNRCurrentOrigCur - GrossIBNRMonthlyOrigCur - GrossIBNRPreviousOrigCur - GrossIBNRSpecialAdjustmentOrigCur - CatLossTotalOrigCur) as GrossIBNRQtrChangeOrigCur,   --Q1,Q3 Special Adjustment Changes 
	SUM(GrossIBNRCurrentOrigCur) AS GrossIBNRCurrentOrigCur, 
	SUM(GrossIBNRPreviousOrigCur) AS GrossIBNRPreviousOrigCur, 
	SUM(GrossIBNRMonthlyOrigCur) AS GrossIBNRMonthlyOrigCur, 
	SUM(CatLossTotalOrigCur) AS GrossCatLossOrigCur, 
	SUM(CededIBNRCurrentOrigCur + CededIBNRMonthlyOrigCur - CededIBNRPreviousOrigCur -CededIBNRSpecialAdjustmentOrigCur + CatLossTotalCededOrigCur) as CededIBNRQtrChangeOrigCur,   --Q1,Q3 Special Adjustment Changes
	SUM(CededIBNRCurrentOrigCur) AS CededIBNRCurrentOrigCur, 
	SUM(CededIBNRPreviousOrigCur) AS CededIBNRPreviousOrigCur, 
	SUM(CededIBNRMonthlyOrigCur) AS CededIBNRMonthlyOrigCur, 
	SUM(CatLossTotalCededOrigCur) AS CededCatLossOrigCur,
	@AdhocAllocationFlag AS AdhocAllocationFlag,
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
		GrossIBNRCurrent,
		GrossIBNRPrevious,
		ISNULL(GrossIBNRSpecialAdjustment,0) AS GrossIBNRSpecialAdjustment,   --Q1,Q3 Special Adjustment Changes
		CededIBNRCurrent,
		CededIBNRPrevious,
		ISNULL(CededIBNRSpecialAdjustment,0) AS CededIBNRSpecialAdjustment,       --Q1,Q3 Special Adjustment Changes
		CAST(0 as FLOAT) as	GrossIBNRMonthly,
		CAST(0 as FLOAT) as	CededIBNRMonthly,	
		CAST(0 as FLOAT) as	CatLossTotal,
		CAST(0 as FLOAT) as	CatLossTotalCeded,
		ISNULL(GrossIBNRCurrentOrigCur,0) AS GrossIBNRCurrentOrigCur,
		ISNULL(GrossIBNRPreviousOrigCur,0) AS GrossIBNRPreviousOrigCur,
		ISNULL(GrossIBNRSpecialAdjustmentOrigCur,0) AS GrossIBNRSpecialAdjustmentOrigCur,  --Q1,Q3 Special Adjustment Changes
		ISNULL(CededIBNRCurrentOrigCur,0) AS CededIBNRCurrentOrigCur,
		ISNULL(CededIBNRPreviousOrigCur,0) AS CededIBNRPreviousOrigCur,
		ISNULL(CededIBNRSpecialAdjustmentOrigCur,0) AS CededIBNRSpecialAdjustmentOrigCur,     --Q1,Q3 Special Adjustment Changes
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
		CAST(0 as FLOAT) as GrossIBNRCurrent,
		CAST(0 as FLOAT) as GrossIBNRPrevious,
		CAST(0 as FLOAT) as GrossIBNRSpecialAdjustment,
		CAST(0 as FLOAT) as CededIBNRCurrent,
		CAST(0 as FLOAT) as CededIBNRPrevious,
		CAST(0 as FLOAT) as CededIBNRSpecialAdjustment,
		GrossIBNRMonthly,
		CededIBNRMonthly,
		CAST(0 as FLOAT) as	CatLossTotal,
		CAST(0 as FLOAT) as	CatLossTotalCeded,
		CAST(0 as FLOAT)  AS GrossIBNRCurrentOrigCur,
		CAST(0 as FLOAT)  AS GrossIBNRPreviousOrigCur,
		CAST(0 as FLOAT) AS GrossIBNRSpecialAdjustmentOrigCur,
		CAST(0 as FLOAT)  AS CededIBNRCurrentOrigCur,
		CAST(0 as FLOAT)  AS CededIBNRPreviousOrigCur,
		CAST(0 as FLOAT) AS CededIBNRSpecialAdjustmentOrigCur,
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
		Sol2Key
	FROM
		#tmpMonthly 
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
		CAST(TransactionICP as DECIMAL(6,5)) as TransactionICP, 
		AssuredCountry,
		RiskLocationCountry,
		CAST(0 as FLOAT) as GrossIBNRCurrent,
		CAST(0 as FLOAT) as GrossIBNRPrevious,
		CAST(0 as FLOAT) as GrossIBNRSpecialAdjustment,
		CAST(0 as FLOAT) as CededIBNRCurrent,
		CAST(0 as FLOAT) as CededIBNRPrevious,
		CAST(0 as FLOAT) as CededIBNRSpecialAdjustment,
		CAST(0 as FLOAT) as GrossIBNRMonthly,
		CAST(0 as FLOAT) as CededIBNRMonthly,
		CatLossTotal, 
		CatLossTotalCeded,
		CAST(0 as FLOAT) AS GrossIBNRCurrentOrigCur,
		CAST(0 as FLOAT) AS GrossIBNRPreviousOrigCur,
		CAST(0 as FLOAT) AS GrossIBNRSpecialAdjustmentOrigCur,
		CAST(0 as FLOAT) AS CededIBNRCurrentOrigCur,
		CAST(0 as FLOAT) AS CededIBNRPreviousOrigCur,
		CAST(0 as FLOAT) AS CededIBNRSpecialAdjustmentOrigCur,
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
		Sol2Key
	FROM 
		IBNR.dbo.IBNR_WorkTable_QTD_Final_Summary 
	WHERE 
		SunPeriod=@Period_Current
		AND AllocationSource='Genius US'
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
	Sol2Key

		EXEC dbo.sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix @Period,'Genius US'

END
