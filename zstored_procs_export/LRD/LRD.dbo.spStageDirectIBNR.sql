-- Database: LRD
-- Schema: dbo
-- Procedure: spStageDirectIBNR


CREATE PROCEDURE dbo.spStageDirectIBNR
	@ReportingYear INT,
	@SunPeriodCutOff VARCHAR(2) = '12'
AS 

BEGIN

	DECLARE @SunPeriod INT = CAST( CAST(@ReportingYear AS VARCHAR(4)) + '0' + COALESCE(@SunPeriodCutOff,'12' ) AS INT)

	DELETE stgEDW.DirectIBNR WHERE ReportingYear=@ReportingYear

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
		@SunPeriod, 
		@ReportingYear AS ReportingYear, 
		AllocationSourceID, 
		ISNULL(AdhocAllocationFlag,0) AS AdhocAllocationFlag, 
		PolicySourceID, 
		ActuarialLobID, 
		TransactionInsurerID, 
		TransactionBranchID, 
		SunT1CodeID,
		SunT2CodeID,
		ISNULL(FinProdGroupID,-1) as FinProdGroupID, 
		PolicyYear, 
		AccidentYear, 
		ISNULL(Sol2Key,-1) AS SolKey2, 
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
		SUM(ISNULL(GrossIbnr,0)) AS GrossIbnrUSD, 
		SUM(ISNULL(CededIbnr,0)) AS CededIbnrUSD, 
		GETDATE() AS AddDate, 
		1 AS Active
	FROM
		IBNR.dbo.IBNR_History_Direct_Detail_Key MainIbnr LEFT OUTER JOIN
		IBNR.map.CededPolicy MapCedPolicy ON MainIbnr.CededPolicyNumberID=MapCedPolicy.CededPolicyID
	WHERE
		Sunperiod=@SunPeriod
	GROUP BY 
		AllocationSourceID, 
		ISNULL(AdhocAllocationFlag,0), 
		PolicySourceID, 
		ActuarialLobID, 
		TransactionInsurerID, 
		TransactionBranchID, 
		SunT1CodeID,
		SunT2CodeID,
		ISNULL(FinProdGroupID,-1), 
		PolicyYear, 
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
		GD1, 
		PolicyNumber, 
		CededPolicyNumber
	
-- Insert any manual adjustments for Direct IBNR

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



END