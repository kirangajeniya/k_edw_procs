
CREATE VIEW [amlg].[Country] 
AS

SELECT	[CountryKey],
		[Country],
		[IsIsoStandard],
		[IsoAlpha2Code],
		[IsoAlpha3Code],
		[IsoNumeric],
		[IsoEnglishShort],
		[IsoFrenchShort],
		[IsLloydsMaterial],
		[LloydsCountryCode],
		[IsEuropeanEconomicArea],
		[IsAWTargeted],
		[SolvencyRegionKey],
		[LloydsSolvencyCountry] =	CONVERT(VARCHAR(255), 
										CASE 
										WHEN [IsLloydsMaterial] = 1 OR [CountryKey] < 1
										THEN [Country]
										ELSE	
											CASE
											WHEN [IsEuropeanEconomicArea] = 1
											THEN 'Other EEA'
											ELSE 'Other Non-EEA'
											END
										END)
FROM [amlg].[dimCountry]




