
CREATE VIEW [dbo].[IBNR_History_SwingRated]
as
SELECT
	SunPeriod, 
	MapCeded.CededPolicyNumber AS CededPolicyNumber, 
	PolicyNumber, 
	InceptionDate, 
	MapState.StateCode AS StateCode, 
	FinTreaty, 
	MapActLob.ActuarialLob AS ActuarialLob, 
	MapASLOB.TransactionASLOB AS TransactionAslob, 
	MapInsurer.TransactionInsurerCode AS  TransactionInsurerCode, 
	MapFinProd.FinProdGroup AS FinProdGroup, 
	Sun_T1_code, 
	Sun_T2_code, 
	AccidentYear, 
	PolicyYear, 
	TransactionBranchCode, 
	TransactionICP, 
	AssumedDirectFlag, 
	CededEarnedPrem, 
	SubjectEarnPrem, 
	CededPremChgPriorQTRITD, 
	CededEarnedPremAdjusted, 
	GroupCededEarnedPremAdjusted, 
	AllocationPercent, 
	CededIBNR, 
	CededPremiumChange,
	new_cededearnprem, 
	LayerNum, 
	LCF, 
	MinRate, 
	CededIncurredLayer1USD, 
	CededPaidLossLayer1USD, 
	ParticipantCode, 
	Sol2Key, 
	MapAssuredCountry.Country AS AssuredCountry, 
	MapRiskCountry.Country AS RiskLocationCountry,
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
	GD8,
	OrigCurCode,
	CededPremiumChangeOrigCur
FROM
	IBNR.dbo.IBNR_History_SwingRated_Key  Main INNER JOIN
	IBNR.map.ActuarialLob MapActLob ON Main.ActuarialLobID=MapActLob.ActuarialLobID INNER JOIN
	IBNR.map.TransactionInsurer MapInsurer ON Main.TransactionInsurerID=MapInsurer.TransactionInsurerID INNER JOIN
	IBNR.map.TransactionBranch MapBranch ON Main.TransactionBranchID=MapBranch.TransactionBranchID INNER JOIN
	IBNR.map.SunT1Code MapSunT1 ON Main.SunT1codeID=MapSunT1.SunT1CodeID INNER JOIN
	IBNR.map.SunT2Code MapSunT2 ON Main.SunT2codeID=MapSunT2.SunT2CodeID INNER JOIN
	IBNR.map.FinProdGroup MapFinProd ON Main.FinProdGroupID=MapFinProd.FinProdGroupID INNER JOIN
	IBNR.map.Participant MapPart ON Main.ParticipantID=MapPart.ParticipantID LEFT OUTER JOIN
	IBNR.map.StateCode MapState ON Main.StateCodeID=MapState.StateCodeID LEFT OUTER JOIN
	IBNR.map.TransactionASLOB MapASLOB ON Main.TransactionAslobID=MapASLOB.TransactionASLOBID LEFT OUTER JOIN
	IBNR.map.CededPolicy MapCeded ON Main.CededPolicyNumberID=MapCeded.CededPolicyID LEFT OUTER JOIN
	IBNR.map.Country MapAssuredCountry ON Main.AssuredCountryID=MapAssuredCountry.CountryID LEFT OUTER JOIN
	IBNR.map.Country MapRiskCountry ON Main.RiskLocationCountryID=MapRiskCountry.CountryID 




