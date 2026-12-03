
CREATE   VIEW [amlg].[Year] 
AS

SELECT	b.[YearKey],
		b.[YearKey] AS [Year]
FROM	
(
		SELECT  YearKey FROM [amlg].[fctClaim] GROUP BY YearKey 
		UNION
		SELECT  YearKey FROM [amlg].[fctUnderwriting] GROUP BY YearKey 
		UNION
		SELECT  YearKey FROM [amlg].[fctEarnings] GROUP BY YearKey
		UNION
		SELECT  YearKey FROM [amlg].[fctIBNR] GROUP BY YearKey
		/*UNION
		SELECT  YearKey FROM [amlg].[fctLedgerTransaction] GROUP BY YearKey 
		UNION
		SELECT  YearKey FROM [amlg].[fctSubLedgerTransaction] GROUP BY YearKey 
		*/
		UNION
		SELECT  YearKey FROM [amlg].[snapTechnicalProvisions] GROUP BY YearKey
		UNION
		SELECT  YearKey FROM [amlg].[snapBoundButNotIncepted] GROUP BY YearKey
		UNION
		SELECT  YearKey FROM [amlg].[snapRIPremiumLODRenewal] GROUP BY YearKey
)
b

