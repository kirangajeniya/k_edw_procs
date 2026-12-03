CREATE VIEW 
	dbo.IBNR_History_INT_CAT_Changes
AS
	SELECT 
		SunPeriod, 
		PolicySource, 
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
		CatCode, 
		GrossIBNRQtrChange AS GrossIBNR_Qtr_Change, 
		CededIBNRQtrChange AS CededIBNR_Qtr_Change, 
		GrossIBNRCurrent AS GrossIBNR_Current, 
		GrossCatLoss AS Gross_CatLossTotal, 
		GrossIBNRPrevious AS GrossIBNR_Previous, 
		CededIBNRCurrent AS CededIBNR_Current, 
		CededCatLoss AS Ceded_CatLossTotal, 
		CededIBNRPrevious AS CededIBNR_Previous, 
		TransactionICP, 
		ActuarialLOB, 
		AwwFlag, 
		MasterAffiliateFlag, 
		AFFILIATE_BRANCH_CD, 
		AFFILIATE_DEPT_CD, 
		AFFILIATE_GL_T1CODE, 
		AssuredCountry, 
		RiskLocationCountry, 
		MasterRegion, 
		OnShoreFlag
	FROM
		IBNR.dbo.IBNR_History_Direct_Changes
	WHERE
		AllocationSource='INT CAT'

