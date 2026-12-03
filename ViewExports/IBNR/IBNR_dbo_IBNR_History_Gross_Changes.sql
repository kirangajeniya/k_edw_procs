CREATE VIEW 
	dbo.IBNR_History_Gross_Changes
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
		GrossIBNRQtrChange as GrossIBNR_Qtr_Change,
		GrossIBNRCurrent as GrossIBNR_CurrentQTR, 
		GrossIBNRMonthly as GrossIBNR_ChangeMth, 
		GrossIBNRPrevious as GrossIBNR_PreviousQTR, 
		GrossCatLoss as CatLoss, 
		NULL AS TopSideIBNR, 
		ActuarialLob, 
		TransactionICP, 
		MasterRegion, 
		AwwFlag, 
		MasterAffiliateFlag, 
		AFFILIATE_BRANCH_CD, 
		AFFILIATE_DEPT_CD, 
		AFFILIATE_GL_T1CODE, 
		AssuredCountry, 
		RiskLocationCountry, 
		OnShoreFlag	
	FROM
		IBNR.dbo.IBNR_History_Direct_Changes 
	WHERE
		AllocationSource  IN ('AWW Int','AWW USA','Genius US','Genius INT','Dragon')

