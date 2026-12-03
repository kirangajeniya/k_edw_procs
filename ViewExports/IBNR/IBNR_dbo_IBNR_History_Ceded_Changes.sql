CREATE VIEW 
	dbo.IBNR_History_Ceded_Changes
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
		CededIBNRQtrChange as CededIBNR_Qtr_Change,
		CededIBNRCurrent as CededIBNR_CurrentQTR, 
		CededIBNRMonthly as CededIBNR_ChangeMth, 
		CededIBNRPrevious as CededIBNR_PreviousQTR, 
		CededCatLoss as Ceded_CatLoss, 
		NULL AS TopSideIBNR, 
		ActuarialLob, 
		TransactionICP, 
		MasterRegion, 
		AwwFlag, 
		MasterAffiliateFlag, 
		AFFILIATE_BRANCH_CD, 
		AFFILIATE_DEPT_CD, 
		AFFILIATE_GL_T1CODE
	FROM
		IBNR.dbo.IBNR_History_Direct_Changes 
	WHERE
		AllocationSource  IN ('AWW Int','AWW USA','Genius US','Genius INT','Dragon')

