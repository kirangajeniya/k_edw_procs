

CREATE VIEW [Stat].[vw_lookup_NetRate_PhysicalDamage_ISOAuto]
AS
SELECT  
	SUBSTRING(NR.FileContent,1,4)	AS [Company Number],
	SUBSTRING(NR.FileContent,5,1)	AS [Transaction Type Code],
	SUBSTRING(NR.FileContent,6,2)	AS [Accounting Date],
	SUBSTRING(NR.FileContent,8,3)	AS [Inception Date],
	SUBSTRING(NR.FileContent,11,3)	AS [Transaction Effective Date],
	SUBSTRING(NR.FileContent,14,3)	AS [Transaction Expiration Date],
	SUBSTRING(NR.FileContent,17,2)	AS [State Code],
	SUBSTRING(NR.FileContent,19,3)	AS [Territory Code],
	SUBSTRING(NR.FileContent,22,2)	AS [Type of Policy Code],
	SUBSTRING(NR.FileContent,24,3)	AS [Annual Statement Line of Business Code],
	SUBSTRING(NR.FileContent,27,3)	AS [Commercial Statistical Plan (CSP) Subline Code],
	SUBSTRING(NR.FileContent,30,6)	AS [Classification Code],
	SUBSTRING(NR.FileContent,36,1)	AS [Reserved For Future Use 1],
	SUBSTRING(NR.FileContent,37,3)	AS [OTC Coverage Code],
	SUBSTRING(NR.FileContent,40,3)	AS [Coll Coverage Code],
	SUBSTRING(NR.FileContent,43,1)	AS [Reserved For Future Use 2],
	SUBSTRING(NR.FileContent,44,1)	AS [State Exception Code],
	SUBSTRING(NR.FileContent,45,1)	AS [Anti-Theft Code],
	SUBSTRING(NR.FileContent,46,1)	AS [Age Code/ Building and Open Lots],
	SUBSTRING(NR.FileContent,47,1)	AS [Value Per Rating Unit/ Stated Amount Indicator],
	SUBSTRING(NR.FileContent,48,1)	AS [Reserved For Future Use 3],
	SUBSTRING(NR.FileContent,49,3)	AS [Zone/Ride Sharing Arrangements Indicator],
	SUBSTRING(NR.FileContent,52,3)	AS [Price Bracket (Original Cost New/Stated Amount)],
	SUBSTRING(NR.FileContent,55,2)	AS [Number of Powered Vehicles on the Policy],
	SUBSTRING(NR.FileContent,57,3)	AS [Reserved For Future Use 4],
	SUBSTRING(NR.FileContent,59,1)	AS [Rating Identification Code],
	SUBSTRING(NR.FileContent,60,1)	AS [Reserved For ISO Use 5],
	SUBSTRING(NR.FileContent,61,5)	AS [Deductible Amount (TX) / Zip Code (All Other)],
	SUBSTRING(NR.FileContent,66,5)	AS [Reserved For Future Use 6],
	SUBSTRING(NR.FileContent,72,2)	AS [Transaction Effective Day],
	SUBSTRING(NR.FileContent,74,2)	AS [Transaction Expiration Day],
	SUBSTRING(NR.FileContent,76,1)	AS [MGA Indicator],
	SUBSTRING(NR.FileContent,77,1)	AS [Terrorism Coverage Code],
	SUBSTRING(NR.FileContent,78,3)	AS [Schedule Rating Modification],
	SUBSTRING(NR.FileContent,81,7)	AS [Exposure],
	SUBSTRING(NR.FileContent,88,3)	AS [Rating Modification Factor],
	SUBSTRING(NR.FileContent,91,3)	AS [Rate Departure Factor/Company Loss Cost Multiplier],
	SUBSTRING(NR.FileContent,94,2)	AS [Transaction ID],
	SUBSTRING(NR.FileContent,96,8)	AS [Other Than Collision Premium],
	SUBSTRING(NR.FileContent,104,8) AS [Collision Premium Amount],
	SUBSTRING(NR.FileContent,112,3) AS [NAICS Code],
	SUBSTRING(NR.FileContent,115,3) AS [SIC Code],
	SUBSTRING(NR.FileContent,118,13) AS [Premium Record Identification],
	SUBSTRING(NR.FileContent,131,20) AS [Positions For Company Use],
	CONVERT(INT, EDW_PREPROD.[dbo].[udfConvertSignedNumeric](SUBSTRING(NR.FileContent, 96,8))) AS OTCPrem_UnSigned,
    CONVERT(INT, EDW_PREPROD.[dbo].[udfConvertSignedNumeric](SUBSTRING(NR.FileContent, 104,8))) AS CollPrem_UnSigned,
	CONVERT(INT, EDW_PREPROD.[dbo].[udfConvertSignedNumeric](SUBSTRING(NR.FileContent, 96,8)))+
    CONVERT(INT, EDW_PREPROD.[dbo].[udfConvertSignedNumeric](SUBSTRING(NR.FileContent, 104,8))) TotCovPremium,
	NR.AccountingPeriod,
	NR.ID,
	NR.FileContent,
	SUBSTRING(NR.FileContent,1,4)+SUBSTRING(NR.FileContent,17,2)+SUBSTRING(NR.FileContent,118,13) AS CompSTPolicy,
	SUBSTRING(NR.FileContent,118,13)+SUBSTRING(NR.FileContent,17,2) AS PolicyST,
	CONVERT(VARCHAR(20), Rfeed.VIN) AS VIN
FROM AW_SRC.stat.Lookup_NetRate_Submission_ISOAuto NR
LEFT JOIN 
		(SELECT DISTINCT
		 CONVERT(VARCHAR, PolicyNumber, 20) [PolicyNumber],
		 RIGHT(CONVERT(VARCHAR, RiskID, 100),2) AS[RiskNumber],
		 ISNULL(CONVERT(VARCHAR(20), VIN), '??') AS VIN
		FROM    EDW_PREPROD.aorta.UsRiskAuto rsk
		 WHERE VIN NOT IN ( 'TBD', 'N/A')
				AND rsk.GaragedSubdivision <> 'MA'
		) RFeed ON RFeed.PolicyNumber = SUBSTRING(NR.FileContent,118,13) COLLATE SQL_Latin1_General_CP1_CI_AI
				AND RFeed.RiskNumber = CONVERT(VARCHAR(2),SUBSTRING(SUBSTRING(NR.FileContent,131,20), 5,2)) COLLATE SQL_Latin1_General_CP1_CI_AS  
WHERE SUBSTRING(FileContent,24,3) = '212'


