-- Database: LRD
-- Schema: ffx
-- Procedure: spStageDirectIBNR


CREATE PROCEDURE ffx.spStageDirectIBNR
	@SunPeriod INT
AS 
 
BEGIN
	DECLARE	@ReportingYear INT = CAST(LEFT(CAST(@SunPeriod AS VARCHAR(7)),4) AS INT)
	DECLARE @ReportingDate DATETIME =CAST(LEFT(CAST(@SunPeriod AS VARCHAR(7)),4) +'-' + RIGHT(CAST(@SunPeriod AS VARCHAR(7)),2) + '-01' AS DATETIME)
	DECLARE @Qtr TINYINT = datepart(qq,@ReportingDate)

	DELETE ffx.DirectIBNR WHERE SunPeriod=@SunPeriod

	INSERT INTO LRD.ffx.DirectIBNR
		(
		SunPeriod,
		ReportingYear,
		Qtr ,
		AllocationSource,
		AdhocAllocationFlag,
		PolicySource,
		ActuarialLob,
		AccidentYear,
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
		GrossIbnrUSD,
		CededIbnrUSD,
		AddDate,
		Active
		)
	SELECT
		@SunPeriod, 
		@ReportingYear AS ReportingYear, 
		@QTR,
		AllocationSource,
		AdhocAllocationFlag,
		PolicySource,
		ActuarialLob,
		AccidentYear,
		ISNULL(Sol2Key,-1) AS Sol2Key,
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
		SUM(ISNULL(GrossIbnr,0)) AS GrossIbnrUSD, 
		SUM(ISNULL(CededIbnr,0)) AS CededIbnrUSD, 
		GETDATE() AS AddDate, 
		1 AS Active
	FROM
		IBNR.dbo.IBNR_History_Direct_Detail MainIbnr 
	WHERE
		Sunperiod=@SunPeriod
	GROUP BY 
		AllocationSource,
		AdhocAllocationFlag,
		PolicySource,
		ActuarialLob,
		AccidentYear,
		ISNULL(Sol2Key,-1),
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
		GD1
	
-- Insert any manual adjustments for Direct IBNR
	INSERT INTO LRD.ffx.DirectIBNR
		(
		SunPeriod,
		ReportingYear,
		Qtr ,
		AllocationSource,
		AdhocAllocationFlag,
		PolicySource,
		ActuarialLob,
		AccidentYear,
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
		GrossIbnrUSD,
		CededIbnrUSD,
		AddDate,
		Active
		)
	SELECT
		@SunPeriod, 
		@ReportingYear AS ReportingYear, 
		@QTR,
		AllocationSource,
		AdhocAllocationFlag,
		PolicySource,
		ActuarialLob,
		AccidentYear,
		ISNULL(Sol2Key,-1) AS Sol2Key,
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
		SUM(ISNULL(GrossIbnrUsd,0)) AS GrossIbnrUSD, 
		SUM(ISNULL(CededIbnrUsd,0)) AS CededIbnrUSD, 
		GETDATE() AS AddDate, 
		1 AS Active
	FROM
		LRD.stgEDW.DirectIBNRAdjustments Main
		LEFT OUTER JOIN IBNR.map.AllocationSource MapAlloc ON Main.AllocationSourceID=MapAlloc.AllocationSourceID
		LEFT OUTER JOIN IBNR.map.PolicySource MapPolicySource ON Main.PolicySourceID=MapPolicySource.PolicySourceID
		LEFT OUTER JOIN IBNR.map.ActuarialLob MapActLob ON Main.ActuarialLobID=MapActLob.ActuarialLobID
	WHERE
		Sunperiod=@SunPeriod AND Active=1
	GROUP BY 
		AllocationSource,
		AdhocAllocationFlag,
		PolicySource,
		ActuarialLob,
		AccidentYear,
		ISNULL(Sol2Key,-1),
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
		GD1


/*
	INSERT INTO LRD.stgEDW.DirectIBNR
		(
		SunPeriod, 
		ReportingYear, 
		AllocationSourceID, 
		AdhocAllocationFlag, 
		PolicySourceID, 
		ActuarialLobID, 
		TransactionInsurerID, 
		TransactionBranchID, 
		SunT1CodeID,
		SunT2CodeID,
		FinProdGroupID, 
		PolicyYear, 
		AccidentYear, 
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
		PolicyNumber, 
		CededPolicyNumber, 
		GrossIbnrUSD, 
		CededIbnrUSD, 
		AddDate, 
		Active
		)
	SELECT
		SunPeriod,
		ReportingYear, 
		AllocationSourceID, 
		AdhocAllocationFlag, 
		PolicySourceID, 
		ActuarialLobID, 
		TransactionInsurerID, 
		TransactionBranchID, 
		SunT1CodeID,
		SunT2CodeID,
		FinProdGroupID, 
		PolicyYear, 
		AccidentYear, 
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
		PolicyNumber, 
		CededPolicyNumber, 
		GrossIbnrUSD, 
		CededIbnrUSD, 
		AddDate, 
		Active
	FROM
		LRD.stgEDW.DirectIBNRAdjustments
	WHERE
		Sunperiod=@SunPeriod AND Active=1
*/


END