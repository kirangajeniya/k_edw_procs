-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyChangeCalc_US_CAT_Key_OC

-- sp_IBNR_QuarterlyChangeCalc_US_CAT_Key_OC 'Genius','2021012',0
CREATE PROC dbo.sp_IBNR_QuarterlyChangeCalc_US_CAT_Key_OC
	@PolicySource VARCHAR(50),
	@Period VARCHAR(10),
	@AdhocAllocationFlag TINYINT=0
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyChangeCalc_US_CAT_Key_OC
	**		Desc:	Quarterly change calcualtion for US CAT IBNR from previous quarter
	**		Tables:  
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		06/02/2015	Gray Eastaugh	Initial verstion - switch from old to use Key method
			06/02/2015	Gray Eastaugh	Update to include Bermuda in US CAT
			2015-10-15	Gray Eastaugh	Update to use GL6 fields and original currency
			2016-06-08	Gray Eastaugh	Update to include AY flip
			2016-12-13	Gray Eastaugh	Update to include Sol2Key for reporting needs
			2020-06-09	Gray Eastaugh	Update to factor in no actuarial close Q1 and Q3

	******************************************************************************/
BEGIN
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 

DECLARE @Period_Current VARCHAR(10)
DECLARE @Period_Prev VARCHAR(10)
DECLARE @AdhocBetweenPeriod VARCHAR(10)

SET @Period_Current=@Period
SET @Period_Prev = CASE 
				   	WHEN RIGHT(@Period_Current,2)  IN ('03','06') THEN CAST((CAST(LEFT(@Period_Current,4) as INT) -1) AS CHAR(4)) + '012' -- Prior year since current period is Q1 or Q2
					WHEN RIGHT(@Period_Current,2)  IN ('09','12') THEN LEFT(@Period_Current,4) + '006'
					END 

-- AdhocBetweenPeriod is meant to catch just the Adhoc adjustments that could have been pushed through on the 'odd numbered quarter', these are quarters that are not meant to have an actuarial close typically
SET @AdhocBetweenPeriod=CASE 
				   	WHEN RIGHT(@Period_Current,2)  IN ('06') THEN LEFT(@Period_Current,4) + '003'
					WHEN RIGHT(@Period_Current,2)  IN ('12') THEN LEFT(@Period_Current,4) + '009'
				 END 


DECLARE @AllocationSourceID TINYINT
SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource='US Cat'

DECLARE @PolicySourceID SMALLINT
SELECT @PolicySourceID=PolicySourceID FROM IBNR.map.PolicySource WHERE PolicySource=@PolicySource



IF @AdhocAllocationFlag=0
BEGIN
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
				CatCode,
				SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRCurrent, -- Exclude current quarter adhoc as it has to be rerun separately
				SUM(CAST(CASE WHEN Sunperiod<>@Period_Current THEN GrossIBNR ELSE 0 END as FLOAT)) as GrossIBNRPrevious,
				SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRCurrent, -- Exclude current quarter adhoc as it has to be rerun separately
				SUM(CAST(CASE WHEN Sunperiod<>@Period_Current THEN CededIBNR ELSE 0 END as FLOAT)) as CededIBNRPrevious,
				SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocAllocationFlag,0)=0 THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRCurrentOrigCur, -- Exclude current quarter adhoc as it has to be rerun separately
				SUM(CAST(CASE WHEN Sunperiod<>@Period_Current THEN GrossIBNROrigCur ELSE 0 END as FLOAT)) as GrossIBNRPreviousOrigCur,
				SUM(CAST(CASE WHEN Sunperiod=@Period_Current AND ISNULL(AdhocALlocationFlag,0)=0 THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRCurrentOrigCur, -- Exclude current quarter adhoc as it has to be rerun separately
				SUM(CAST(CASE WHEN Sunperiod<>@Period_Current THEN CededIBNROrigCur ELSE 0 END as FLOAT)) as CededIBNRPreviousOrigCur,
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
				(
				(SunPeriod IN (@Period_Prev , @Period_Current))
				OR
				(Sunperiod=@AdhocBetweenPeriod AND Main.AdhocAllocationFlag=1)
				)
				AND AllocationSourceID=@AllocationSourceID
				AND PolicySourceID=@PolicySourceID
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
				CatCode,
				GrossIBNRCurrent, 
				GrossIBNRPrevious,
				CededIBNRCurrent, 
				CededIBNRPrevious,
				GrossIBNRCurrentOrigCur, 
				GrossIBNRPreviousOrigCur,
				CededIBNRCurrentOrigCur, 
				CededIBNRPreviousOrigCur,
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
				IBNR.map.StateCode MapState ON Main.StateCodeID=MapState.StateCodeID LEFT OUTER JOIN
				IBNR.map.FinProdGroup MapFinProd ON Main.FinProdGroupID=MapFinProd.FinProdGroupID

		PRINT 'End Quarterly Final: ' + CAST(GETDATE() AS VARCHAR(100))


		DELETE IBNR.dbo.IBNR_History_Direct_Changes WHERE SunPeriod=@Period AND AllocationSource='US Cat' and PolicySource=@PolicySource AND ISNULL(AdhocAllocationFlag,0)=0

		INSERT INTO IBNR.dbo.IBNR_History_Direct_Changes
			(SunPeriod, 
			PolicySource, 
			ActuarialLOB, 
			Sun_T1_Code, 
			Sun_T2_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			AssumedDirectFlag, 
			StateCode, 
			FinProdGroup, 
			PolicyYear, 
			AccidentYear, 
			TransactionASLOB, 
			TransactionICP, 
			CatCode, 
			GrossIBNRQtrChange,
			CededIBNRQtrChange,
			GrossIBNRCurrent,
			GrossCatLoss,
			GrossIBNRPrevious,
			CededIBNRCurrent,
			CededCatLoss,
			CededIBNRPrevious,
			GrossIBNRMonthly,
			CededIBNRMonthly,
			AWWFlag,
			AllocationSource,
			CatAllocation,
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
			PolicySource,
			ActuarialLOB,
			Sun_T1_Code,
			Sun_T2_Code,
			TransactionBranchCode,
			TransactionInsurerCode,
			AssumedDirectFlag,
			StateCode,
			FinProdGroup,
			PolicyYear,
			AccidentYear,
			TransactionASLOB,
			TransactionICP,
			CatCode,
			SUM(ISNULL(GrossIBNRCurrent,0) + ISNULL(GrossCatLossTotal,0) - ISNULL(GrossIBNRPrevious,0)) as GrossIBNRQtrChange,
			SUM(ISNULL(CededIBNRCurrent,0) - ISNULL(CededCatLossTotal,0) - ISNULL(CededIBNRPrevious,0)) as CededIBNRQtrChange,
			SUM(ISNULL(GrossIBNRCurrent,0)) as GrossIBNRCurrent,
			SUM(ISNULL(GrossCatLossTotal,0)) as GrossCatLossTotal,
			SUM(ISNULL(GrossIBNRPrevious,0)) as GrossIBNRPrevious,
			SUM(ISNULL(CededIBNRCurrent,0)) as CededIBNRCurrent,
			SUM(ISNULL(CededCatLossTotal,0)) as CededCatLossTotal,
			SUM(ISNULL(CededIBNRPrevious,0)) as CededIBNRPrevious,
			0 as GrossIBNRMonthly,
			0 as CededIBNRMonthly,
			'N' as AwwFlag,
			AllocationSource='US Cat',
			1 as CatAllocation,
			0 AS AdhocAllocationFlag,
			SUM(ISNULL(GrossIBNRCurrentOrigCur,0) + ISNULL(GrossCatLossTotalOrigCur,0) - ISNULL(GrossIBNRPreviousOrigCur,0)) AS GrossIBNRQtrChangeOrigCur, 
			SUM(ISNULL(GrossIBNRCurrentOrigCur,0)) AS GrossIBNRCurrentOrigCur, 
			SUM(ISNULL(GrossIBNRPreviousOrigCur,0)) AS GrossIBNRPreviousOrigCur, 
			0 AS GrossIBNRMonthlyOrigCur, 
			SUM(ISNULL(GrossCatLossTotalOrigCur,0)) AS GrossCatLossOrigCur, 
			SUM(ISNULL(CededIBNRCurrentOrigCur,0) - ISNULL(CededCatLossTotalOrigCur,0) - ISNULL(CededIBNRPreviousOrigCur,0))  AS CededIBNRQtrChangeOrigCur, 
			SUM(ISNULL(CededIBNRCurrentOrigCur,0)) AS CededIBNRCurrentOrigCur, 
			SUM(ISNULL(CededIBNRPreviousOrigCur,0)) AS CededIBNRPreviousOrigCur, 
			0 AS CededIBNRMonthlyOrigCur, 
			SUM(ISNULL(CededCatLossTotalOriGcur,0)) AS CededCatLossOrigCur,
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
				FinProdGroup, 
				StateCode, 
				PolicyYear, 
				TransactionASLOB, 
				TransactionICP, 
				AssuredCountry,
				RiskLocationCountry,
				CatCode,
				GrossIBNRCurrent,
				GrossIBNRPrevious,
				CededIBNRCurrent,
				CededIBNRPrevious,
				CAST(0 as FLOAT) as	GrossCatLossTotal,
				CAST(0 as FLOAT) as	CededCatLossTotal,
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
				GrossIBNRCurrentOrigCur,
				GrossIBNRPreviousOrigCur,
				CededIBNRCurrentOrigCur,
				CededIBNRPreviousOrigCur,
				CAST(0 as FLOAT) as	GrossCatLossTotalOrigCur,
				CAST(0 as FLOAT) as	CededCatLossTotalOrigCur,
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
			FinProdGroup, 
			StateCode, 
			PolicyYear, 
			TransactionASLOB, 
			TransactionICP, 
			AssuredCountry,
			RiskLocationCountry,
			CatCode,
			CAST(0 as FLOAT) as GrossIBNRCurrent,
			CAST(0 as FLOAT) as GrossIBNRPrevious,
			CAST(0 as FLOAT) as CededIBNRCurrent,
			CAST(0 as FLOAT) as CededIBNRPrevious,
			SUM(CatLossTotal) as GrossCatLossTotal, 
			SUM(CatLossTotalCeded) as CededCatLossTotal,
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
			CAST(0 AS FLOAT) AS GrossIBNRCurrentOrigCur,
			CAST(0 AS FLOAT) AS GrossIBNRPreviousOrigCur,
			CAST(0 AS FLOAT) AS CededIBNRCurrentOrigCur,
			CAST(0 AS FLOAT) AS CededIBNRPreviousOrigCur,
			SUM(CatLossTotalOrigCur) as GrossCatLossTotalOrigCur,
			SUM(CatLossTotalCededOrigCur) as CededCatLossTotalOrigCur,
			Sol2Key	
		FROM 
			IBNR.dbo.IBNR_WorkTable_QTD_Final_Summary_CAT 
		WHERE
			SunPeriod=@Period_Current
			AND AllocationSource='US Cat'
			AND PolicySource=@PolicySource
		GROUP BY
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


		EXEC dbo.sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix @Period,'US Cat'

END

IF @AdhocAllocationFlag=1
BEGIN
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
				CatCode,
				SUM(GrossIBNR) as GrossIBNRAdhoc, 
				SUM(CededIBNR) as CededIBNRAdhoc,
				Sol2Key,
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
				SUM(GrossIBNROrigCur) as GrossIbnrOrigCur,
				SUM(CededIBNROrigCur) as CededIbnrOrigCur
			INTO 
				#tmpSummaryKeyAdhoc
			FROM
				IBNR.dbo.IBNR_History_Direct_Detail_Key Main
			WHERE
				SunPeriod=@Period_Current
				AND AllocationSourceID=@AllocationSourceID
				AND PolicySourceID=@PolicySourceID
				AND AdhocAllocationFlag=1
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
				CatCode,
				Sol2Key,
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
				OrigCurCode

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
				CatCode,
				SUM(GrossIBNRAdhoc) AS GrossIBNRAdhoc, 
				SUM(CededIBNRAdhoc) AS CededIBNRAdhoc,
				Sol2Key,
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
				SUM(GrossIBNROrigCur) as GrossIbnrOrigCur,
				SUM(CededIBNROrigCur) as CededIbnrOrigCur
			INTO 
				#tmpSummaryAdhoc
			FROM
				#tmpSummaryKeyAdhoc Main INNER JOIN
				IBNR.map.TransactionInsurer Insurer ON Main.TransactionInsurerID=Insurer.TransactionInsurerID INNER JOIN
				IBNR.map.TransactionBranch Branch ON Main.TransactionBranchID=Branch.TransactionBranchID  INNER JOIN
				IBNR.map.ActuarialLob ActLob ON Main.ActuarialLobID=ActLob.ActuarialLobID INNER JOIN
				IBNR.map.SunT1Code SunT1 ON Main.SunT1CodeID=SunT1.SunT1CodeID INNER JOIN
				IBNR.map.SunT2Code SunT2 ON Main.SunT2CodeID=SunT2.SunT2CodeID INNER JOIN
				IBNR.map.PolicySource MapPolSource ON Main.PolicySourceID=MapPolSource.PolicySourceID LEFT OUTER JOIN
				IBNR.map.TransactionASLOB ASLOB ON Main.TransactionASLOBID=ASLOB.TransactionASLOBID LEFT OUTER JOIN
				IBNR.map.Country AsrdCountry ON Main.AssuredCountryID=AsrdCountry.CountryID LEFT OUTER JOIN
				IBNR.map.Country RiskCountry ON Main.RiskLocationCountryID=RiskCountry.CountryID LEFT OUTER JOIN
				IBNR.map.StateCode MapState ON Main.StateCodeID=MapState.StateCodeID LEFT OUTER JOIN
				IBNR.map.FinProdGroup MapFinProd ON Main.FinProdGroupID=MapFinProd.FinProdGroupID
		GROUP BY 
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
				AsrdCountry.Country,
				RiskCountry.Country,
				CatCode,
				Sol2Key,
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
				OrigCurCode

		PRINT 'End Quarterly Final: ' + CAST(GETDATE() AS VARCHAR(100))







	DELETE IBNR.dbo.IBNR_History_Direct_Changes WHERE SunPeriod=@Period AND AllocationSource='US Cat' and PolicySource=@PolicySource AND AdhocAllocationFlag=1

	INSERT INTO IBNR.dbo.IBNR_History_Direct_Changes
		(SunPeriod, 
		PolicySource, 
		ActuarialLOB, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		TransactionBranchCode, 
		TransactionInsurerCode, 
		AssumedDirectFlag, 
		StateCode, 
		FinProdGroup, 
		PolicyYear, 
		AccidentYear, 
		TransactionASLOB, 
		TransactionICP, 
		CatCode, 
		GrossIBNRQtrChange,
		CededIBNRQtrChange,
		GrossIBNRCurrent,
		GrossCatLoss,
		GrossIBNRPrevious,
		CededIBNRCurrent,
		CededCatLoss,
		CededIBNRPrevious,
		GrossIBNRMonthly,
		CededIBNRMonthly,
		AWWFlag,
		AllocationSource,
		CatAllocation,
		AdhocAllocationFlag,
		Sol2Key,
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
			GrossIBNRQtrChangeOrigCur, 
			GrossIBNRCurrentOrigCur, 
			GrossIBNRPreviousOrigCur, 
			GrossIBNRMonthlyOrigCur, 
			GrossCatLossOrigCur, 
			CededIBNRQtrChangeOrigCur, 
			CededIBNRCurrentOrigCur, 
			CededIBNRPreviousOrigCur, 
			CededIBNRMonthlyOrigCur, 
			CededCatLossOrigCur

		)
	SELECT 
		@Period_Current as SunPeriod,
		PolicySource,
		ActuarialLOB,
		Sun_T1_Code,
		Sun_T2_Code,
		TransactionBranchCode,
		TransactionInsurerCode,
		AssumedDirectFlag,
		StateCode,
		FinProdGroup,
		PolicyYear,
		AccidentYear,
		TransactionASLOB,
		TransactionICP,
		CatCode,
		ISNULL(GrossIBNRAdhoc,0) AS GrossIBNRQtrChange,
		ISNULL(CededIBNRAdhoc,0)  as CededIBNRQtrChange,
		ISNULL(GrossIBNRAdhoc,0) as GrossIBNRCurrent,
		0 as GrossCatLossTotal,
		0 as GrossIBNRPrevious,
		ISNULL(CededIBNRAdhoc,0) as CededIBNRCurrent,
		0 as CededCatLossTotal,
		0 as CededIBNRPrevious,
		0 as GrossIBNRMonthly,
		0 as CededIBNRMonthly,
		'N' as AwwFlag,
		AllocationSource='US Cat',
		1 as CatAllocation,
		1 AS AdhocAllocationFlag,
		Sol2Key,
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
			GrossIbnrOrigCur AS GrossIBNRQtrChangeOrigCur, 
			GrossIbnrOrigCur AS GrossIBNRCurrentOrigCur, 
			0 as GrossIBNRPreviousOrigCur, 
			0 as GrossIBNRMonthlyOrigCur, 
			0 as GrossCatLossOrigCur, 
			CededIbnrOrigCur AS CededIBNRQtrChangeOrigCur, 
			CededIbnrOrigCur AS  CededIBNRCurrentOrigCur, 
			0 as CededIBNRPreviousOrigCur, 
			0 as CededIBNRMonthlyOrigCur, 
			0 as CededCatLossOrigCur
	FROM
		#tmpSummaryAdhoc
	END

						

						

END

