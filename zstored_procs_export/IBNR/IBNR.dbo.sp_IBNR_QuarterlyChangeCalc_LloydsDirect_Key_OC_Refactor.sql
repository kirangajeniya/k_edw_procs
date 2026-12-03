-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyChangeCalc_LloydsDirect_Key_OC_Refactor


-- sp_IBNR_QuarterlyChangeCalc_LloydsDirect_Key_OC_Refactor '2018009','N',0,'USA'
-- sp_IBNR_QuarterlyChangeCalc_LloydsDirect_Key_OC_Refactor '2024006','n',0,'INT'
CREATE     PROCEDURE [dbo].[sp_IBNR_QuarterlyChangeCalc_LloydsDirect_Key_OC_Refactor]
	@Period VARCHAR(10),		-- Expects period in the sunperiod format ie. 2014001
	@CatOption VARCHAR(1),			-- Expects Y for CAT or N for Non-Cat
	@AdhocAllocationFlag	BIT =0,
	@MasterRegion	VARCHAR(10)
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyChangeCalc_LloydsDirect_Key_OC_Refactor
	**		Desc:	Quarterly gross change in IBNR calc from previous quarter

	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		01/27/2014	Gray Eastaugh	Initial verstion
	**		09/16/2014	Gray Eastaugh	Bermuda retrocession changes to use actuariallob instead of insurer code to determine source
			10/09/2014	Gray Eastaugh	Change to use combined history direct detail table
			04/27/2015	Gray Eastaugh	Change to use new key history table for performance improvement
			10-29-2015	Gray Eastaugh	Change to include GL6 fields and Original currency
			2016-12-12	Gray Eastaugh	Update to include Sol2Key field for reporting
			2017-09-06	Gray Eastaugh	Update to split Lloyds US and Lloyds Int
			2018-12-26	Gray Eastaugh	Update to remove accident year fix code
			2020-06-08	Gray Eastaugh	Update to factor in no actuarial close Q1 and Q3
			2024-06-20  Gray Eastaugh	Update to factor missing ICP
			2024-11-06  Infosys         Update to add Q1,Q3 Adjustment related changes 
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
		

BEGIN

IF @MasterRegion IS NULL 
	BEGIN
		PRINT 'Error: no master region provided'
		RETURN
	END
	

DECLARE @AllocationSource VARCHAR(10)
SET @AllocationSource=	CASE 
							WHEN @CatOption ='Y' AND @MasterRegion='INT' THEN 'Lloyds Cat' 
							WHEN @CatOption ='N' AND @MasterRegion='INT' THEN 'Lloyds' 
							WHEN @CatOption ='N' AND @MasterRegion='USA' THEN 'Lloyds US' 
						END

DECLARE @Period_Current VARCHAR(7)
DECLARE @Period_Prev VARCHAR(7)
DECLARE @Month_Period_Prev VARCHAR(7)
DECLARE @Period_SpecialAdjustment VARCHAR(7) --IBNR Refactor Q1,Q3 Adjustment related changes

SET @Period_Current=@Period
/*
-- Change made June 8th, 2020 to factor for no actuarial close in Q1 and Q3.  Prior quarter logic must be changed to reflect that

SET @Period_Prev = CASE RIGHT(@Period_Current,2)
				   	WHEN '03' THEN CAST((CAST(LEFT(@Period_Current,4) as INT) -1) AS CHAR(4)) + '012' -- Prior year since current period is Q1
					WHEN '06' THEN LEFT(@Period_Current,4) + '003'
					WHEN '09' THEN LEFT(@Period_Current,4) + '006'
					WHEN '12' THEN LEFT(@Period_Current,4) + '009'
					END 

*/
SET @Period_Prev = CASE 
				   	WHEN RIGHT(@Period_Current,2)  IN ('03','06') THEN CAST((CAST(LEFT(@Period_Current,4) AS INT) -1) AS CHAR(4)) + '012' -- Prior year since current period is Q1 or Q2
					WHEN RIGHT(@Period_Current,2)  IN ('09','12') THEN LEFT(@Period_Current,4) + '006'
					END 

-----IBNR Refactor - Q1/Q3 Adjustment related changes-----
					
SET @Period_SpecialAdjustment = CASE 
					WHEN RIGHT(@Period_Current,2)  IN ('12') THEN CAST((CAST(LEFT(@Period_Current,4) as INT)) AS CHAR(4)) + '009' 
					WHEN RIGHT(@Period_Current,2)  IN ('06') THEN LEFT(@Period_Current,4) + '003'
					END


-- Initial Setup of Table for QTR Loss/CatLoss
/*DECLARE @Period_Start_Month VARCHAR(10)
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

IF @AdhocAllocationFlag=0
BEGIN

	CREATE TABLE #tmpMonthly
		(
		PolicySource VARCHAR(20) NULL,
		ActuarialLOB VARCHAR(150) NULL,
		Sun_T1_Code VARCHAR(1) NULL,
		Sun_T2_Code VARCHAR(10) NULL,
		TransactionBranchCode VARCHAR(10) NULL,
		TransactionInsurerCode VARCHAR(10) NULL,
		AccidentYear INT NULL,
		AssumedDirectFlag VARCHAR(1) NULL,
		StateCode VARCHAR(15) NULL,
		PolicyYear INT NULL,
		TransactionASLOB VARCHAR(10) NULL,
		TransactionICP DECIMAL(6,5) NULL,
		AssuredCountry VARCHAR(75) NULL,
		RiskLocationCountry VARCHAR(75) NULL,
		OnShoreFlag VARCHAR(10) NULL,
		PropCasFlag VARCHAR(10) NULL,
		GrossIBNRMonthly FLOAT NULL,
		CededIBNRMonthly FLOAT NULL,
		GrossIBNRMonthlyOrigCur FLOAT NULL,
		CededIBNRMonthlyOrigCur FLOAT NULL,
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


PRINT 'Start Monthly : ' + CAST(GETDATE() AS VARCHAR(100))
IF @CatOption='N'
BEGIN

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

		SELECT @LastIBNRMonthYTD AS LastMonth, @Month_Period_Prev AS PriorMonthlyPeriod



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
				PropCasFlag,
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
				OnShoreFlag,
				PropCasFlag,
				SUM(
					CASE 
						WHEN SunPeriod=@LastIBNRMonthYTD THEN GrossIBNRChange
						WHEN SunPeriod=@Month_Period_Prev THEN GrossIBNRChange * -1 
					END) AS GrossIBNRMonth,
				SUM(
					CASE 
						WHEN SunPeriod=@LastIBNRMonthYTD THEN CededIBNRChange
						WHEN SunPeriod=@Month_Period_Prev THEN CededIBNRChange * -1 
					END) AS CededIBNRMonth,
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN GrossIBNRChangeOrigCur
							WHEN SunPeriod=@Month_Period_Prev THEN GrossIBNRChangeOrigCur * -1 
						END) AS GrossIBNRMonthOrigCur,
					SUM(
						CASE 
							WHEN SunPeriod=@LastIBNRMonthYTD THEN CededIBNRChangeOrigCur
							WHEN SunPeriod=@Month_Period_Prev THEN CededIBNRChangeOrigCur * -1 
						END) AS CededIBNRMonthOrigCur,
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
				IBNR.dbo.IBNR_WorkTable_Monthly_Final T1
			WHERE
				SunPeriod IN (@LastIBNRMonthYTD,@Month_Period_Prev)
				AND AllocationSource=@AllocationSource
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
					END) <> 0
									
END
PRINT 'End Monthly : ' + CAST(GETDATE() AS VARCHAR(100))


PRINT 'Start Quarterly : ' + CAST(GETDATE() AS VARCHAR(100))

DECLARE @AllocationSourceID TINYINT 
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource=@AllocationSource
-----IBNR Refactor - Q1/Q3 Adjustment related changes-----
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
		PropCasFlag,
		CatCode,
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN GrossIBNR ELSE 0 END AS FLOAT)) AS GrossIBNRCurrent, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN GrossIBNR ELSE 0 END AS FLOAT)) AS GrossIBNRPrevious,
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRSpecialAdjustment, --IBNR Refactor - Q1/Q3 Adjustment related changes----- 
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN CededIBNR ELSE 0 END AS FLOAT)) AS CededIBNRCurrent, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN CededIBNR ELSE 0 END AS FLOAT)) AS CededIBNRPrevious,
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRSpecialAdjustment, --IBNR Refactor - Q1/Q3 Adjustment related changes-----
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN GrossIBNROrigCur ELSE 0 END AS FLOAT)) AS GrossIBNRCurrentOrigCur, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN GrossIBNROrigCur ELSE 0 END AS FLOAT)) AS GrossIBNRPreviousOrigCur,
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRSpecialAdjustmentOrigCur, --IBNR Refactor - Q1/Q3 Adjustment related changes-----
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN CededIBNROrigCur ELSE 0 END AS FLOAT)) AS CededIBNRCurrentOrigCur, -- Exclude current quarter adhoc as it has to be rerun separately
		SUM(CAST(CASE WHEN Sunperiod=@Period_Prev THEN CededIBNROrigCur ELSE 0 END AS FLOAT)) AS CededIBNRPreviousOrigCur,
		
		SUM(CAST(CASE WHEN Sunperiod=@Period_SpecialAdjustment AND ISNULL(AdhocAllocationFlag,0)=1 AND @Period_SpecialAdjustment IS NOT NULL THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRSpecialAdjustmentOrigCur,--IBNR Refactor - Q1/Q3 Adjustment related changes-----  
		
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
		--SunPeriod IN (@Period_Current,@Period_Prev)
		SunPeriod IN (@Period_Current,@Period_Prev,@Period_SpecialAdjustment) --IBNR Refactor - Q1/Q3 Adjustment related changes-----
		AND AllocationSourceID=@AllocationSourceID
	GROUP BY 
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
		PropCasFlag,
		CatCode,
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



--DROP TABLE #tmpSummary
SELECT
		CAST(PolicySource AS VARCHAR(20)) AS PolicySource, 
		CAST(ActuarialLOB AS VARCHAR(150)) AS ActuarialLob,
		CAST(Sun_T1_Code AS VARCHAR(1)) AS Sun_T1_Code, 
		CAST(Sun_T2_Code AS VARCHAR(10)) AS Sun_T2_Code, 
		CAST(TransactionBranchCode AS VARCHAR(10)) AS TransactionBranchCode , 
		CAST(TransactionInsurerCode AS VARCHAR(10)) AS TransactionInsurerCode , 
		CAST(AccidentYear AS INT) AS AccidentYear, 
		CAST(AssumedDirectFlag AS VARCHAR(1)) AS AssumedDirectFlag, 
		MapState.StateCode, 
		CAST(PolicyYear AS INT) AS PolicyYear, 
		CAST(TransactionASLOB AS VARCHAR(10)) TransactionASLOB, 
		CAST(TransactionICP AS DECIMAL(6,5)) AS  TransactionICP , 
		AsrdCountry.Country AS  AssuredCountry,
		RiskCountry.Country AS  RiskLocationCountry,
		CAST(CatCode AS VARCHAR(10)) AS CatCode ,
		MapOnShore.OnShoreFlag,
		CAST(PropCasFlag AS VARCHAR(1)) AS PropCasFlag ,
		GrossIBNRCurrent, 
		GrossIBNRPrevious,
		GrossIBNRSpecialAdjustment,--IBNR Refactor - Q1/Q3 Adjustment related changes-----
		CededIBNRCurrent, 
		CededIBNRPrevious,
		CededIBNRSpecialAdjustment,--IBNR Refactor - Q1/Q3 Adjustment related changes-----		
		GrossIBNRCurrentOrigCur, 
		GrossIBNRPreviousOrigCur,
		GrossIBNRSpecialAdjustmentOrigCur,--IBNR Refactor - Q1/Q3 Adjustment related changes-----	
		CededIBNRCurrentOrigCur, 
		CededIBNRPreviousOrigCur,
		CededIBNRSpecialAdjustmentOrigCur,	--IBNR Refactor - Q1/Q3 Adjustment related changes-----		
		CAST(MBU AS VARCHAR(3)) AS MBU,
		CAST(L01 AS VARCHAR(3)) AS L01, 
		CAST(L02 AS VARCHAR(3)) AS L02,
		CAST(L03 AS VARCHAR(7)) AS L03,
		CAST(L04 AS VARCHAR(9)) AS L04,
		CAST(L05 AS VARCHAR(8)) AS L05,
		CAST(L06 AS VARCHAR(4)) AS L06,
		CAST(L07 AS VARCHAR(15)) AS L07,
		CAST(L08 AS VARCHAR(15)) AS L08,
		CAST(L09 AS VARCHAR(15)) AS L09,
		CAST(L10 AS VARCHAR(10)) AS L10,
		CAST(GD1 AS VARCHAR(10)) AS GD1 ,
		CAST(OrigCurCode AS VARCHAR(3)) AS OrigCurCode,
		CAST(Sol2Key AS INT) AS Sol2Key
	INTO 
		#tmpSummary
	FROM
		#tmpSummaryKey Main INNER JOIN
		IBNR.map.TransactionInsurer Insurer ON Main.TransactionInsurerID=Insurer.TransactionInsurerID INNER JOIN
		IBNR.map.TransactionBranch Branch ON Main.TransactionBranchID=Branch.TransactionBranchID  INNER JOIN
		IBNR.map.ActuarialLob ActLob ON Main.ActuarialLobID=ActLob.ActuarialLobID INNER JOIN
		IBNR.map.StateCode MapState ON Main.StateCodeID=MapState.StateCodeID INNER JOIN
		IBNR.map.SunT1Code SunT1 ON Main.SunT1CodeID=SunT1.SunT1CodeID INNER JOIN
		IBNR.map.SunT2Code SunT2 ON Main.SunT2CodeID=SunT2.SunT2CodeID INNER JOIN
		IBNR.map.PolicySource MapPolSource ON Main.PolicySourceID=MapPolSource.PolicySourceID LEFT OUTER JOIN
		IBNR.map.TransactionASLOB ASLOB ON Main.TransactionASLOBID=ASLOB.TransactionASLOBID LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry ON Main.AssuredCountryID=AsrdCountry.CountryID LEFT OUTER JOIN
		IBNR.map.Country RiskCountry ON Main.RiskLocationCountryID=RiskCountry.CountryID LEFT OUTER JOIN
		IBNR.map.OnShoreFlag MapOnShore ON Main.OnShoreFlagID=MapOnShore.OnShoreFlagID
PRINT 'End Quarterly Final: ' + CAST(GETDATE() AS VARCHAR(100))



--	select * from IBNR.dbo.IBNR_History_Direct_Changes WHERE SunPeriod='2014006' AND AllocationSource='Lloyds'
PRINT 'Delete Start: ' + CAST(GETDATE() AS VARCHAR(100))
DELETE 	IBNR.dbo.IBNR_History_Direct_Changes WHERE SunPeriod=@Period AND AllocationSource=@AllocationSource AND ISNULL(AdhocAllocationFlag,0)=0
PRINT 'Delete End: ' + CAST(GETDATE() AS VARCHAR(100))

PRINT 'Insert Start: ' + CAST(GETDATE() AS VARCHAR(100))

-----IBNR Refactor - Q1/Q3 Adjustment related changes-----
INSERT INTO
	IBNR.dbo.IBNR_History_Direct_Changes
	(
	AllocationSource,
	SunPeriod, 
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
	CatCode, 
	TransactionICP, 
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
	AwwFlag, 
	AssuredCountry, 
	RiskLocationCountry,
	OnShoreFlag,
	PropCasFlag,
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
	CededCatLossOrigCur	,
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
	@AllocationSource as AllocationSource,
	@Period_Current as SunPeriod,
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
	CASE 
		WHEN @CatOption ='Y' THEN 
			CatCode
		ELSE 
			'-9999' 
	END	as CatCode,
	TransactionICP,

	ISNULL(CASE WHEN @CatOption='Y' THEN 
	--SUM(ISNULL(GrossIBNRCurrent,0) - ISNULL(GrossIBNRPrevious,0) + ISNULL(CatLossTotal,0))
	  SUM(ISNULL(GrossIBNRCurrent,0) - ISNULL(GrossIBNRPrevious,0) - ISNULL(GrossIBNRSpecialAdjustment,0) + ISNULL(CatLossTotal,0))
	ELSE 
	--SUM(ISNULL(GrossIBNRCurrent,0) - ISNULL(GrossIBNRMonthly,0) - ISNULL(GrossIBNRPrevious,0) - ISNULL(CatLossTotal,0))
	  SUM(ISNULL(GrossIBNRCurrent,0) - ISNULL(GrossIBNRMonthly,0) - ISNULL(GrossIBNRPrevious,0) - ISNULL(GrossIBNRSpecialAdjustment,0) - ISNULL(CatLossTotal,0)) 
	END,0) as GrossIBNR_Qtr_Change,	
	SUM(ISNULL(GrossIBNRCurrent,0)) GrossIBNRCurrent, 
	SUM(ISNULL(GrossIBNRPrevious,0)) GrossIBNRPrevious,
	SUM(ISNULL(GrossIBNRMonthly,0)) GrossIBNRMonthlyChange,
	SUM(ISNULL(CatLossTotal,0)) as GrossCatLoss,
	CASE 
		WHEN @CatOption='Y' THEN	
		--SUM(ISNULL(CededIBNRCurrent,0) - ISNULL(CededIBNRPrevious,0) - ISNULL(CatLossTotalCeded,0))
		SUM(ISNULL(CededIBNRCurrent,0) - ISNULL(CededIBNRPrevious,0) - ISNULL(CededIBNRSpecialAdjustment,0) - ISNULL(CatLossTotalCeded,0))
		ELSE	
		--SUM(ISNULL(CededIBNRCurrent,0) - (ISNULL(CededIBNRMonthly,0) * -1) - ISNULL(CededIBNRPrevious,0) + ISNULL(CatLossTotalCeded,0))
		  SUM(ISNULL(CededIBNRCurrent,0) - (ISNULL(CededIBNRMonthly,0) * -1) - ISNULL(CededIBNRPrevious,0) - ISNULL(CededIBNRSpecialAdjustment,0) + ISNULL(CatLossTotalCeded,0)) 
	END as CededIBNRQtrChange,
	SUM(ISNULL(CededIBNRCurrent,0)) CededIBNRCurrent, 
	SUM(ISNULL(CededIBNRPrevious,0)) CededIBNRPrevious,
	SUM(ISNULL(CededIBNRMonthly,0)) CededIBNRMonthly,
	SUM(ISNULL(CatLossTotalCeded,0)) as CededCatLoss,
	'N' as AwwFlag,
	AssuredCountry,
	RiskLocationCountry,
	NULLIF(OnShoreFlag,'Uncoded') AS OnShoreFlag,
	PropCasFlag,
	0 AS AdhocAllocationFlag,
	ISNULL(CASE WHEN @CatOption='Y' THEN 
		--SUM(ISNULL(GrossIBNRCurrentOrigCur,0) - ISNULL(GrossIBNRPreviousOrigCur,0) + ISNULL(CatLossTotalOrigCur,0))
		SUM(ISNULL(GrossIBNRCurrentOrigCur,0) - ISNULL(GrossIBNRPreviousOrigCur,0) - ISNULL(GrossIBNRSpecialAdjustmentOrigCur,0) + ISNULL(CatLossTotalOrigCur,0))
	ELSE 
		--SUM(ISNULL(GrossIBNRCurrentOrigCur,0) - ISNULL(GrossIBNRMonthlyOrigCur,0) - ISNULL(GrossIBNRPreviousOrigCur,0) - ISNULL(CatLossTotalOrigCur,0))
		SUM(ISNULL(GrossIBNRCurrentOrigCur,0) - ISNULL(GrossIBNRMonthlyOrigCur,0) - ISNULL(GrossIBNRPreviousOrigCur,0) - ISNULL(GrossIBNRSpecialAdjustmentOrigCur,0) - CatLossTotalOrigCur) END,0) as GrossIBNRQtrChangeOrigCur,
	--END,0) as GrossIBNRQtrChangeOrigCur,	
	SUM(GrossIBNRCurrentOrigCur) GrossIBNRCurrentOrigCur, 
	SUM(GrossIBNRPreviousOrigCur) GrossIBNRPreviousOrigCur,
	SUM(GrossIBNRMonthlyOrigCur) GrossIBNRMonthlyOrigCur,
	SUM(CatLossTotalOrigCur) as GrossCatLossOrigCur,
	CASE 
		WHEN @CatOption='Y' THEN	
		--SUM(ISNULL(CededIBNRCurrentOrigCur,0) - ISNULL(CededIBNRPreviousOrigCur,0) - ISNULL(CatLossTotalCeded,0))
		SUM(ISNULL(CededIBNRCurrentOrigCur,0) - ISNULL(CededIBNRPreviousOrigCur,0) - ISNULL(CededIBNRSpecialAdjustmentOrigCur,0) - ISNULL(CatLossTotalCeded,0))
		ELSE	
	   --SUM(ISNULL(CededIBNRCurrentOrigCur,0) - (ISNULL(CededIBNRMonthlyOrigCur,0) * -1) - ISNULL(CededIBNRPreviousOrigCur,0) + ISNULL(CatLossTotalCededOrigCur,0))
	SUM(ISNULL(CededIBNRCurrentOrigCur,0) - (ISNULL(CededIBNRMonthlyOrigCur,0) * -1) - ISNULL(CededIBNRPreviousOrigCur,0) - ISNULL(CededIBNRSpecialAdjustmentOrigCur,0) + ISNULL(CatLossTotalCededOrigCur,0)) 
	END as CededIBNRQtrChangeOrigCur,
	SUM(CededIBNRCurrentOrigCur) CededIBNRCurrentOrigCur, 
	SUM(CededIBNRPreviousOrigCur) CededIBNRPreviousOrigCur,
	SUM(CededIBNRMonthlyOrigCur) CededIBNRMonthlyOrigCur,
	SUM(CatLossTotalCededOrigCur) as CededCatLossOrigCur ,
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
		ISNULL(CatCode,'-9999') as CatCode,
		OnShoreFlag,
		PropCasFlag,
		GrossIBNRCurrent,
		GrossIBNRPrevious,
		ISNULL(GrossIBNRSpecialAdjustment,0) AS GrossIBNRSpecialAdjustment,--IBNR Refactor - Q1/Q3 Adjustment related changes--
		CededIBNRCurrent,
		CededIBNRPrevious,
		ISNULL(CededIBNRSpecialAdjustment,0) AS CededIBNRSpecialAdjustment,--IBNR Refactor - Q1/Q3 Adjustment related changes--		
		CAST(0 as FLOAT) as	GrossIBNRMonthly,
		CAST(0 as FLOAT) as	CededIBNRMonthly,	
		CAST(0 as FLOAT) as	CatLossTotal,
		CAST(0 as FLOAT) as	CatLossTotalCeded,
		ISNULL(GrossIBNRCurrentOrigCur,0) AS GrossIBNRCurrentOrigCur,
		ISNULL(GrossIBNRPreviousOrigCur,0) AS GrossIBNRPreviousOrigCur,
		ISNULL(GrossIBNRSpecialAdjustmentOrigCur,0) AS GrossIBNRSpecialAdjustmentOrigCur,--IBNR Refactor - Q1/Q3 Adjustment related changes--	
		ISNULL(CededIBNRCurrentOrigCur,0) AS CededIBNRCurrentOrigCur,
		ISNULL(CededIBNRPreviousOrigCur,0) AS CededIBNRPreviousOrigCur,
		ISNULL(CededIBNRSpecialAdjustmentOrigCur,0) AS CededIBNRSpecialAdjustmentOrigCur,--IBNR Refactor - Q1/Q3 Adjustment related changes--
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
		'-9999' as CatCode,
		OnShoreFlag,
		PropCasFlag,
		CAST(0 as FLOAT) as GrossIBNRCurrent,
		CAST(0 as FLOAT) as GrossIBNRPrevious,		
		CAST(0 as FLOAT) as GrossIBNRSpecialAdjustment,--IBNR Refactor - Q1/Q3 Adjustment related changes-----		
		CAST(0 as FLOAT) as CededIBNRCurrent,
		CAST(0 as FLOAT) as CededIBNRPrevious,		
		CAST(0 as FLOAT) as CededIBNRSpecialAdjustment,	--IBNR Refactor - Q1/Q3 Adjustment related changes-----		
		GrossIBNRMonthly,
		CededIBNRMonthly,
		CAST(0 as FLOAT) as	CatLossTotal,
		CAST(0 as FLOAT) as	CatLossTotalCeded,
		CAST(0 as FLOAT) as GrossIBNRCurrentOrigCur,
		CAST(0 as FLOAT) as GrossIBNRPreviousOrigCur,
		CAST(0 as FLOAT) AS GrossIBNRSpecialAdjustmentOrigCur,--IBNR Refactor - Q1/Q3 Adjustment related changes-----
		CAST(0 as FLOAT) as CededIBNRCurrentOrigCur,
		CAST(0 as FLOAT) as CededIBNRPreviousOrigCur,
		CAST(0 as FLOAT) AS CededIBNRSpecialAdjustmentOrigCur,--IBNR Refactor - Q1/Q3 Adjustment related changes-----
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
		CAST(AssumedDirectFlag AS VARCHAR(1)) AS AssumedDirectFlag, 
		StateCode, 
		YearOfAccount, 
		TransactionASLOB, 
		CAST(ISNULL(NULLIF(TransactionICP,'Uncoded'),0.00000) AS DECIMAL(6,5)) as TransactionICP, 
		CAST(AssuredCountry as VARCHAR(75)) as AssuredCountry,
		RiskLocationCountry,
		ISNULL(CatCode,'-9999') as CatCode,
		NULL AS OnShoreFlag,
		PropCasFlag,
		CAST(0 as FLOAT) as GrossIBNRCurrent,
		CAST(0 as FLOAT) as GrossIBNRPrevious,
		CAST(0 as FLOAT) as GrossIBNRSpecialAdjustment,--IBNR Refactor - Q1/Q3 Adjustment related changes-----	
		CAST(0 as FLOAT) as CededIBNRCurrent,
		CAST(0 as FLOAT) as CededIBNRPrevious,
		CAST(0 as FLOAT) as CededIBNRSpecialAdjustment,--IBNR Refactor - Q1/Q3 Adjustment related changes-----	
		CAST(0 as FLOAT) as GrossIBNRMonthly,
		CAST(0 as FLOAT) as CededIBNRMonthly,
		ISNULL(CatLossTotalFXUSD,0) as CatLossTotal, 
		ISNULL(CatLossTotalCededFXUSD,0) as CatLossTotalCeded,
		CAST(0 as FLOAT) as GrossIBNRCurrentOrigCur,
		CAST(0 as FLOAT) as GrossIBNRPreviousOrigCur,
		CAST(0 as FLOAT) as GrossIBNRSpecialAdjustmentOrigCur,--IBNR Refactor - Q1/Q3 Adjustment related changes-----	
		CAST(0 as FLOAT) as CededIBNRCurrentOrigCur,
		CAST(0 as FLOAT) as CededIBNRPreviousOrigCur,
		CAST(0 as FLOAT) as CededIBNRSpecialAdjustmentOrigCur,--IBNR Refactor - Q1/Q3 Adjustment related changes-----		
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
		OrigCurCode,
		Sol2Key
	FROM 
		IBNR.dbo.Ibnr_Worktable_QTD_LloydsDirect T1
	WHERE 
		SunPeriod=@Period_Current AND ISNULL(AwwFlag,'N') ='N' AND MasterRegion=@MasterRegion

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
	CatCode,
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
	Sol2Key

/*
IF @CatOption='Y'
	BEGIN
		DELETE 	IBNR.dbo.IBNR_History_LloydsDirect_Changes WHERE SunPeriod=@Period AND CatCode IS NULL
	END
*/
	PRINT 'Insert End: ' + CAST(GETDATE() AS VARCHAR(100))

	PRINT 'Start Acc Year Fix: ' + CAST(GETDATE() AS VARCHAR(100))
/*
	IF @CatOption='N'
		BEGIN
			exec dbo.sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix_LloydsDirect @Period
		END			
	PRINT 'End Acc Year Fix: ' + CAST(GETDATE() AS VARCHAR(100))
	*/
END -- AdhocAllocationCheck
						

	IF @AdhocAllocationFlag=1 
	BEGIN
		PRINT 'Delete Start: ' + CAST(GETDATE() AS VARCHAR(100))
		DELETE 	IBNR.dbo.IBNR_History_Direct_Changes WHERE SunPeriod=@Period AND AllocationSource=@AllocationSource AND ISNULL(AdhocAllocationFlag,0)=1
				
		PRINT 'Delete End: ' + CAST(GETDATE() AS VARCHAR(100))

		PRINT 'Insert Start: ' + CAST(GETDATE() AS VARCHAR(100))

		INSERT INTO
			IBNR.dbo.IBNR_History_Direct_Changes			  
			(
			AllocationSource,
			SunPeriod, 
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
			CatCode, 
			TransactionICP, 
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
			AwwFlag, 
			AssuredCountry, 
			RiskLocationCountry,
			OnShoreFlag,
			PropCasFlag,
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
			@AllocationSource as AllocationSource,
			@Period_Current as SunPeriod,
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
			CASE 
				WHEN @CatOption ='Y' THEN 
					CatCode
				ELSE 
					'-9999' 
			END	as CatCode,
			TransactionICP,
			SUM(ISNULL(GrossIBNR,0)) as	GrossIBNR_Qtr_Change,	
			SUM(ISNULL(GrossIBNR,0)) AS GrossIBNRCurrent, 
			0 AS  GrossIBNRPrevious,
			0 AS  GrossIBNRMonthlyChange,
			0 as GrossCatLoss,
			SUM(ISNULL(CededIBNR,0)) as CededIBNRQtrChange,
			SUM(ISNULL(CededIBNR,0)) CededIBNRCurrent, 
			0 AS CededIBNRPrevious,
			0 AS CededIBNRMonthly,
			0 as CededCatLoss,
			'N' as AwwFlag,
			AssuredCountry,
			RiskLocationCountry,
			NULLIF(OnShoreFlag,'Uncoded') AS OnShoreFlag,
			PropCasFlag,
			1 AS AdhocAllocationFlag,
			SUM(ISNULL(GrossIBNROrigCur,0) )AS GrossIBNRQtrChangeOrigCur,
			SUM(ISNULL(GrossIBNROrigCur,0))  as GrossIBNRCurrentOrigCur, 
			0 GrossIBNRPreviousOrigCur,
			0 GrossIBNRMonthlyOrigCur,
			0 as GrossCatLossOrigCur,
			SUM(ISNULL(CededIBNROrigCur,0)) as CededIBNRQtrChangeOrigCur,
			SUM(ISNULL(CededIBNROrigCur,0)) AS CededIBNRCurrentOrigCur, 
			0 CededIBNRPreviousOrigCur,
			0 CededIBNRMonthlyOrigCur,
			0 as CededCatLossOrigCur,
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
			IBNR.dbo.IBNR_History_Direct_Detail
		WHERE
			AdhocAllocationFlag=1 AND AllocationSource=@AllocationSource
			AND SunPeriod=@Period_Current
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
			CatCode,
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
			Sol2Key
	END	
END -- Proc