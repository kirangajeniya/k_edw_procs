
CREATE VIEW Stat.vw_lookup_NetRate_NoFault_ISOAuto
AS

SELECT  
	SUBSTRING(NR.FileContent,1,4)  AS [Company Code],
	SUBSTRING(NR.FileContent,5,1)  AS [Transaction Type Code],
	SUBSTRING(NR.FileContent,6,2)  AS [Accounting Date],
	SUBSTRING(NR.FileContent,8,3)  AS [Inception Date],
	SUBSTRING(NR.FileContent,11,3) AS [Transaction Effective Date],
	SUBSTRING(NR.FileContent,14,3) AS [Transaction Expiration Date],
	SUBSTRING(NR.FileContent,17,2) AS [State Code],
	SUBSTRING(NR.FileContent,19,3) AS [Territory Code],
	SUBSTRING(NR.FileContent,22,2) AS [Type of Policy Code],
	SUBSTRING(NR.FileContent,24,3) AS [ASLOB],
	SUBSTRING(NR.FileContent,27,3) AS [Subline Code],
	SUBSTRING(NR.FileContent,30,6) AS [Classification Code],
	SUBSTRING(NR.FileContent,36,1) AS [Reserved For Future Use],
	SUBSTRING(NR.FileContent,37,2) AS [PIP Limit Code],
	SUBSTRING(NR.FileContent,39,1) AS [PIP Deductible Code],
	SUBSTRING(NR.FileContent,40,3) AS [Reserved For Future Use 1],
	SUBSTRING(NR.FileContent,43,1) AS [PIP Rating Basis Code],
	SUBSTRING(NR.FileContent,44,1) AS [State Exception Code],
	SUBSTRING(NR.FileContent,45,3) AS [Driver Record Surcharge/OCN/Stated Amount],
	SUBSTRING(NR.FileContent,48,1) AS [Mechanical Lift Ind./Age/Stated Amount ID],
	SUBSTRING(NR.FileContent,49,3) AS [Zone Rating Code],
	SUBSTRING(NR.FileContent,52,2) AS [Number of Powered Vehicles on the Policy],
	SUBSTRING(NR.FileContent,54,5) AS [Reserved For Future Use 2],
	SUBSTRING(NR.FileContent,59,1) AS [Rating Identification Code],
	SUBSTRING(NR.FileContent,60,1) AS [Reserved For ISO Use],
	SUBSTRING(NR.FileContent,61,5) AS [Deductible Amount/Zip Code],
	SUBSTRING(NR.FileContent,66,6) AS [No-Fault Limit ],
	SUBSTRING(NR.FileContent,72,2) AS [Transaction Effective Day],
	SUBSTRING(NR.FileContent,74,2) AS [Transaction Expiration Day],
	SUBSTRING(NR.FileContent,76,1) AS [MGA Indicator],
	SUBSTRING(NR.FileContent,77,1) AS [Terrorism Coverage Code],
	SUBSTRING(NR.FileContent,78,3) AS [Schedule Rating Modification],
	SUBSTRING(NR.FileContent,81,7) AS [Exposure],
	SUBSTRING(NR.FileContent,88,3) AS [Rating Modification Factor],
	SUBSTRING(NR.FileContent,91,3) AS [Loss Cost Multiplier],
	SUBSTRING(NR.FileContent,94,2) AS [Transaction ID],
	SUBSTRING(NR.FileContent, 96,8) AS [Premium Amount],
	CONVERT(INT, EDW_PREPROD.[dbo].[udfConvertSignedNumeric](SUBSTRING(NR.FileContent, 96,8))) AS Premium,
	SUBSTRING(NR.FileContent, 104,8) AS [Reserved For Future Use 3],
	substring(NR.FileContent, 104,8) AS [Premium Amount2],	
	(Convert(int,EDW_PREPROD.[dbo].[udfConvertSignedNumeric](substring(NR.FileContent, 104,8)))) Premium2,
	SUBSTRING(NR.FileContent,112,6)  AS [SIC],
	SUBSTRING(NR.FileContent,118,13) AS [Premium Record Identification],
	SUBSTRING(NR.FileContent,131,20) AS [Company Use],
	
	
	SUBSTRING(NR.FileContent,1,4)+SUBSTRING(NR.FileContent,17,2)+SUBSTRING(NR.FileContent,118,13) AS CompSTPolicy,
	SUBSTRING(NR.FileContent,118,13)+SUBSTRING(NR.FileContent,17,2) AS PolicyST,
	--SUBSTRING(NR.FileContent,17,2)+SUBSTRING(NR.FileContent,118,13) AS STATEPOLICY,
	NR.ID,
	AccountingPeriod,
	NR.FileContent,
	CONVERT(VARCHAR(20), Rfeed.VIN) AS VIN
FROM AW_SRC.stat.Lookup_NetRate_Submission_ISOAuto NR
left join 
		(SELECT distinct
		 CONVERT(VARCHAR, PolicyNumber, 20) [PolicyNumber],
		 RIGHT(CONVERT(VARCHAR, RiskID, 100),2) AS[RiskNumber],
		 ISNULL(CONVERT(VARCHAR(20), VIN), '??') AS VIN
		FROM    EDW_PREPROD.aorta.UsRiskAuto rsk
		 WHERE VIN NOT IN ( 'TBD', 'N/A')
				AND rsk.GaragedSubdivision <> 'MA'
		) RFeed ON RFeed.PolicyNumber = substring(NR.FileContent,118,13) collate SQL_Latin1_General_CP1_CI_AI
				AND RFeed.RiskNumber = CONVERT(VARCHAR(2),SUBSTRING(substring(NR.FileContent,131,20), 5,2)) COLLATE SQL_Latin1_General_CP1_CI_AS 
WHERE SUBSTRING(NR.FileContent,24,3) = '193'




