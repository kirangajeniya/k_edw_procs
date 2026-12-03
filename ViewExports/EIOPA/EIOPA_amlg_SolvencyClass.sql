
CREATE VIEW [amlg].[SolvencyClass] 
AS

SELECT	sc.[SolvencyClassKey],
		sc.[SolvencyClassCode],
		sc.[SolvencyClass],
		sc.[LloydsSolvencyClass],
		RTRIM(SUBSTRING(sc.[LloydsSolvencyClass], 1, CHARINDEX(' ', sc.[LloydsSolvencyClass],1))) [LloydsMethodOfPlacement],
		CASE 
		WHEN SUBSTRING(sc.[SolvencyClassCode], 1, 2) = 'D_' THEN 'Direct'
		WHEN SUBSTRING(sc.[SolvencyClassCode], 1, 2) = 'P_' THEN 'RI'
		WHEN SUBSTRING(sc.[SolvencyClassCode], 1, 3) = 'NP_' THEN 'RI'
		ELSE sc.[LloydsSolvencyClass]
		END	[DirectRI]
FROM	[amlg].[dimSolvencyClass] sc
/*
WHERE sc.[SolvencyClassKey] < 1
OR EXISTS (	
			SELECT  DISTINCT SolvencyClassKey FROM [amlg].[fctUnderwriting] fct WHERE fct.SolvencyClassKey = sc.SolvencyClassKey
			UNION
			SELECT  DISTINCT SolvencyClassKey FROM [amlg].[fctEarnings] fct WHERE fct.SolvencyClassKey = sc.SolvencyClassKey
			UNION
			SELECT  DISTINCT SolvencyClassKey FROM [amlg].[fctIBNR] fct WHERE fct.SolvencyClassKey = sc.SolvencyClassKey
			UNION
			SELECT  DISTINCT SolvencyClassKey FROM [amlg].[fctClaim] fct WHERE fct.SolvencyClassKey = sc.SolvencyClassKey
			UNION
			SELECT  DISTINCT SolvencyClassKey FROM [amlg].[snapRiskMargin] rm WHERE rm.SolvencyClassKey = sc.SolvencyClassKey
			UNION
			SELECT  DISTINCT SolvencyClassKey FROM [amlg].[snapEventNotInData] enid WHERE enid.SolvencyClassKey = sc.SolvencyClassKey
			UNION
			SELECT  DISTINCT SolvencyClassKey FROM [amlg].[snapClaimDiscountFactor] cdf WHERE cdf.SolvencyClassKey = sc.SolvencyClassKey
			UNION
			SELECT  DISTINCT SolvencyClassKey FROM [amlg].[snapTechnicalProvisions] tp WHERE tp.SolvencyClassKey = sc.SolvencyClassKey
		)
		*/
