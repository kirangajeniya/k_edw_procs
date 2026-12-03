CREATE VIEW dbo.IBNR_History_Worktable_Ceded
	AS
SELECT 
	SunPeriod, 
    LEFT(SunPeriod, 4) + '/' + RIGHT(SunPeriod,2) Period,
	PolicySource, 
	CededPolicyNumber, 
	ActuarialLOB, 
	TransactionInsurerCode, 
	TransactionBranchCode, 
	Sun_T1_Code, 
	Sun_T2_Code, 
	AssumedDirectFlag, 
	PolicyYear, 
	TransactionASLOB, 
	StateCode, 
	TransactionICP, 
	transactionICPFlag, 
	AccidentYear, 
	AccidentQuarter, 
	AccidentMonth, 
	EarnCededPremUSD, 
	NULL AS GroupTotal_EarnedCededPremUSD, 
	NULL AS GroupTotal_CededIBNR, 
	NULL AS CededRatio, 
	CededIBNR, 
	PolicyNumber, 
	Sol2Key, 
	ParticipantCode, 
	AwwFlag, 
	MasterAffiliateFlag, 
	AFFILIATE_BRANCH_CD, 
	AFFILIATE_DEPT_CD, 
	AFFILIATE_GL_T1CODE, 
	MasterRegion, 
	AssuredCountry, 
	RiskLocationCountry, 
	FinProdGroup, 
	TransactionLob, 
	ParticipantName, 
	OnShoreFlag
FROM
	IBNR.dbo.IBNR_History_Direct_Detail
WHERE
	AllocationSource IN ('Aww Int','Aww Usa','Dragon Grs','Genius US','Genius Int')

