
CREATE VIEW Stat.vw_lookup_NetRate_Liability_ISOAuto
AS

SELECT  

	substring(NR.FileContent,1,4)  AS [Company Code],
	substring(NR.FileContent,5,1)  as [Transaction Type Code],
    substring(NR.FileContent,6,2)  AS  [Accounting Date], 
	substring(NR.FileContent,8,3)  as [Inception Date],
	substring(NR.FileContent,11,3) as [Transaction Effective Date],
	substring(NR.FileContent,14,3) as [Transaction Expiration Date],
	substring(NR.FileContent,17,2) AS [State Code],
	substring(NR.FileContent,19,3) as [Territory Code],
	substring(NR.FileContent,22,2) as [Type of Policy Code],
	substring(NR.FileContent,24,3) AS ASLOB,
	substring(NR.FileContent,27,3) AS [Subline Code],
	substring(NR.FileContent,30,6) as [Classification Code],
	substring(NR.FileContent,36,1) as [Limits Identifier],
	substring(NR.FileContent,37,4) as [Limits Codes],
	substring(NR.FileContent,41,1) as [Reserved For Future Use 1],
	substring(NR.FileContent,42,2) as [Liability Deductible Code],
	substring(NR.FileContent,44,1) as [State Exception Code],
	substring(NR.FileContent,45,3) as [Price Bracket],
	substring(NR.FileContent,48,1) as [Age Code],
	substring(NR.FileContent,49,3) as [Zone Rating Code],
	substring(NR.FileContent,52,6) as [Per Occurrence Limit],
	substring(NR.FileContent,58,1) as [Reserved For Future Use 2],
	substring(NR.FileContent,59,1) as [Rating Identification Code],
	substring(NR.FileContent,60,1) as [Reserved For ISO Use],
	substring(NR.FileContent,61,5) as [Deductible Amount/Zip Code],
	substring(NR.FileContent,66,6) as [Per Claimant Limit],
	substring(NR.FileContent,72,2) as [Transaction Effective Day],
	substring(NR.FileContent,74,2) as [Transaction Expiration Day],
	substring(NR.FileContent,76,1) as [MGA Indicator],
	substring(NR.FileContent,77,1) AS [Terrorism Coverage Code],
	substring(NR.FileContent,78,3) as [Schedule Rating Modification],
	substring(NR.FileContent,81,7) as [Exposure],
	substring(NR.FileContent,88,3) as [Rating Modification Factor],
	substring(NR.FileContent,91,3) as [Loss Cost Multiplier],
	substring(NR.FileContent,94,2) as [Transaction ID],
	substring(NR.FileContent, 96,8) AS BodilyInjuryPremium,
	(Convert(int, EDW_PREPROD.[dbo].[udfConvertSignedNumeric](substring(NR.FileContent, 96,8)))) FormattedBodilyInjuryPremium,
	substring(NR.FileContent, 104,8) AS PropertyDamagePremium,
	(Convert(int,EDW_PREPROD.[dbo].[udfConvertSignedNumeric](substring(NR.FileContent, 104,8)))) FormattedPropertyDamagePremium,
	substring(NR.FileContent,112,6)  as [NAIC/SIC code],
	substring(NR.FileContent,118,13) as [Premium Record Identification],
	substring(NR.FileContent,131,20) AS [Company Use],
	--CONVERT(VARCHAR(2),Convert(INT,SUBSTRING(substring(NR.FileContent,131,20), 5,2))) AS NRRiskID,
	CONVERT(varchar(20),RFeed.VIN) AS VIN,
	--RFeed.[PolicyNumber],
	--[RiskNumber],
	SUBSTRING(NR.FileContent,1,4)+SUBSTRING(FileContent,17,2)+SUBSTRING(FileContent,118,13) AS CompSTPolicy,
	NR.FileContent AS NRConcat

FROM AW_SRC.stat.Lookup_NetRate_Submission_ISOAuto NR
left join 
		(SELECT distinct
		 CONVERT(VARCHAR, PolicyNumber, 20) [PolicyNumber],
		 RIGHT(CONVERT(VARCHAR, RiskID, 100),2) AS[RiskNumber],
		 Convert(varchar(20),ISNULL(VIN, '??')) AS VIN
		FROM    EDW_PREPROD.aorta.UsRiskAuto rsk
		 WHERE VIN NOT IN  ('TBD', 'N/A')
				AND rsk.GaragedSubdivision <> 'MA'
		) RFeed ON RFeed.PolicyNumber = substring(NR.FileContent,118,13) collate SQL_Latin1_General_CP1_CI_AI
				AND RFeed.RiskNumber = CONVERT(VARCHAR(2),SUBSTRING(substring(NR.FileContent,131,20), 5,2)) COLLATE SQL_Latin1_General_CP1_CI_AS
where substring(NR.FileContent,17,2) NOT IN ('20')
and substring(NR.FileContent,24,3) = '194'
