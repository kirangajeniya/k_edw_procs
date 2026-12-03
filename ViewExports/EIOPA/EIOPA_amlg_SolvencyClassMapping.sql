
CREATE VIEW [amlg].[SolvencyClassMapping]
AS

SELECT [solvency_II_regulatory_key]
      ,[US_Stat]
      ,[BMA]
      ,[FINMA_Code]
      ,[FINMA_Description]
      ,[CBI]
      ,[EIOPA_(AWAC_Europe_-_Solvency_II_Classes_of_Busness_Code)]
      ,[EIOPA_(AWAC_Europe_-_Solvency_II_Classes_of_Busness_Description]
      ,[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)]
      ,[Lloyd's_Singapore_-_Onshore_Insurance_Fund]
      ,[Lloyd's_Singapore_-_Offshore_Insurance_Fund]
      ,[Singapore_MAS_-_Onshore_Insurance_Fund]
      ,[Singapore_MAS_-_Offshore_Insurance_Fund]
      ,[Hong_Kong_OCI]
      ,[Labuan_FSA_(Malaysian)]
      ,[Labuan_FSA_(Non-Malaysian]
	  ,ISNULL(sc.[SolvencyClassKey], CASE WHEN s2.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)] IS NULL THEN -1 ELSE 0 END) [SolvencyClassKey]
FROM [EDW_PREPROD].[dbo].[solvency_II_regulatory_lookup] s2
LEFT JOIN [EIOPA].[amlg].[dimSolvencyClass] sc ON CONVERT(VARCHAR(255), s2.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)]) COLLATE DATABASE_DEFAULT = sc.[SolvencyClass] AND sc.[IsCurrent] = 1
WHERE	EXISTS (
	SELECT fin.[solvency_II_regulatory_key] FROM [amlg].[Financials] fin WHERE fin.[solvency_II_regulatory_key] = s2.[solvency_II_regulatory_key]
	UNION
	SELECT tp.[solvency_II_regulatory_key] FROM [amlg].[snapTechnicalProvisions] tp WHERE tp.[solvency_II_regulatory_key] = s2.[solvency_II_regulatory_key]
			)

