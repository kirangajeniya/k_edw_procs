
CREATE VIEW lp7.os_awh_aorta_premium
AS

SELECT	MasterPolicyRef, 
		DeclarationRef, 
		OriginalInsuredDomicile,
		OriginalRiskCountry,
		RiskCode,
		InsuredDomicile,
		InsuredDomicileISO2,
		InsuredDomicileEEA =	CASE 
								WHEN OriginalInsuredDomicile = 'EU' THEN 1 
								WHEN InsuredDomicile = 'United Kingdom' THEN 2 
								ELSE InsuredDomicileEEA 
								END,
		RiskCountry =			CASE 
								WHEN OriginalRiskCountry = SUBSTRING(InsuredDomicile, 1 ,2)	THEN InsuredDomicile
								ELSE RiskCountry
								END,
		RiskCountryISO2 =		CASE 
								WHEN OriginalRiskCountry = SUBSTRING(InsuredDomicile, 1 ,2)	THEN InsuredDomicileISO2
								ELSE RiskCountryISO2
								END,
		RiskCountryEEA =		CASE 
								WHEN OriginalRiskCountry = 'EU' THEN 1 
								WHEN InsuredDomicile = 'United Kingdom' AND OriginalRiskCountry = 'UN' THEN 2
								WHEN RiskCountry = 'United Kingdom' THEN 2
								WHEN OriginalRiskCountry = SUBSTRING(InsuredDomicile, 1 ,2)	THEN InsuredDomicileEEA
								ELSE RiskCountryEEA 
								END,
		[AWACPremiumGrossOriginalCurrency]
FROM (
	SELECT	MasterPolicyRef, 
			DeclarationRef, 
			InsuredDomicile OriginalInsuredDomicile,
			RiskCountry OriginalRiskCountry,
			RiskCode,
			COALESCE(dlocc.[Name], dc.[Name], diso2.[Name], diso.[Name]) COLLATE DATABASE_DEFAULT InsuredDomicile,
			COALESCE(dlocc.[ISO Alpha-2 Code], dc.[ISO Alpha-2 Code], diso2.[ISO Alpha-2 Code], diso.[ISO Alpha-2 Code]) COLLATE DATABASE_DEFAULT InsuredDomicileISO2,
			CASE 
			WHEN COALESCE(dlocc.[Name], dc.[Name], diso2.[Name], diso.[Name]) COLLATE DATABASE_DEFAULT = 'United Kingdom' THEN 2
			ELSE COALESCE(dlocc.[European Economic Area Member_ID], dc.[European Economic Area Member_ID], diso2.[European Economic Area Member_ID], diso.[European Economic Area Member_ID]) 
			END InsuredDomicileEEA,
			COALESCE(	rlocc.[Name] COLLATE DATABASE_DEFAULT,
						rc.[Name] COLLATE DATABASE_DEFAULT, 
						riso2.[Name] COLLATE DATABASE_DEFAULT, riso.[Name] COLLATE DATABASE_DEFAULT) RiskCountry,
			COALESCE(	rlocc.[ISO Alpha-2 Code] COLLATE DATABASE_DEFAULT, 
						rc.[ISO Alpha-2 Code] COLLATE DATABASE_DEFAULT, 
						riso2.[ISO Alpha-2 Code] COLLATE DATABASE_DEFAULT, riso.[Name] COLLATE DATABASE_DEFAULT) RiskCountryISO2,
			COALESCE(	rlocc.[European Economic Area Member_ID], 
						rc.[European Economic Area Member_ID], 
						riso2.[European Economic Area Member_ID], 
						riso.[European Economic Area Member_ID]) RiskCountryEEA,
			[AWACPremiumGrossOriginalCurrency]
	FROM
	(
	--SELECT MasterPolicyRef,  InsuredDomicile FROM      [EDW_PREPROD].[aorta].InternationalPolicyPremium risk --empty
	SELECT MasterPolicyRef, DeclarationRef, InsuredDomicile, InsuredDomicile RiskCountry, SectionClassRiskCode RiskCode, [AWACPremiumGrossOriginalCurrency]	FROM [EDW_PREPROD].[aorta].[InternationalRiskAviation] risk
	UNION ALL
	SELECT MasterPolicyRef, DeclarationRef, InsuredDomicile, InsuredDomicile RiskCountry, SectionClassRiskCode RiskCode, [AWACPremiumGrossOriginalCurrency]	FROM [EDW_PREPROD].[aorta].[InternationalRiskCasualty] risk
	UNION ALL
	SELECT MasterPolicyRef, DeclarationRef, InsuredDomicile, InsuredDomicile RiskCountry, SectionClassRiskCode RiskCode, [AWACPremiumGrossOriginalCurrency]	FROM [EDW_PREPROD].[aorta].[InternationalRiskDirectorsAndOfficers] risk
	UNION ALL
	SELECT MasterPolicyRef, DeclarationRef, InsuredDomicile, InsuredDomicile RiskCountry, SectionClassRiskCode RiskCode, [AWACPremiumGrossOriginalCurrency]	FROM [EDW_PREPROD].[aorta].[InternationalRiskErrorsAndOmissions] risk
	UNION ALL
	SELECT MasterPolicyRef, DeclarationRef, InsuredDomicile, RiskCountry, SectionClassRiskCode RiskCode, [AWACPremiumGrossOriginalCurrency]					FROM [EDW_PREPROD].[aorta].[InternationalRiskMarine] risk
	UNION ALL
	SELECT MasterPolicyRef, DeclarationRef, InsuredDomicile, RiskCountry, SectionClassRiskCode RiskCode, [AWACPremiumGrossOriginalCurrency]					FROM [EDW_PREPROD].[aorta].[InternationalRiskProperty] risk 
	UNION ALL
	--SELECT MasterPolicyRef, LocationCountry FROM      [EDW_PREPROD].[aorta].InternationalRiskSmallMediumEnterprises risk --Empty
	--UNION ALL
	SELECT	MasterPolicyRef, DeclarationReference, InsuredCountry, RiskCountry, RiskCode, [AWACPremiumGrossOriginalCurrency]				FROM [EDW_PREPROD].[aorta].[InternationalRiskGeneric]
	) prem
	/*
	LEFT JOIN MDS.mdm.Location dloc ON dloc.Code COLLATE DATABASE_DEFAULT = prem.InsuredDomicile
	LEFT JOIN MDS.mdm.Country dc	ON dc.ID = dloc.Country_ID 
									OR dc.[ISO Alpha-2 Code] COLLATE DATABASE_DEFAULT = prem.InsuredDomicile
									OR dc.[ISO English Short Name] COLLATE DATABASE_DEFAULT = prem.InsuredDomicile
									OR dc.[Name] COLLATE DATABASE_DEFAULT = prem.InsuredDomicile
	LEFT JOIN MDS.mdm.Location rloc ON rloc.Code COLLATE DATABASE_DEFAULT = prem.RiskCountry
	LEFT JOIN MDS.mdm.Country rc	ON rc.ID = rloc.Country_ID
									OR rc.[ISO Alpha-2 Code] COLLATE DATABASE_DEFAULT = prem.RiskCountry
									OR rc.[ISO English Short Name] COLLATE DATABASE_DEFAULT = prem.RiskCountry
									OR rc.[Name] COLLATE DATABASE_DEFAULT = prem.RiskCountry
	*/
	LEFT JOIN MDS.mdm.Location dloc ON dloc.Code COLLATE DATABASE_DEFAULT = prem.InsuredDomicile
	LEFT JOIN MDS.mdm.Country dlocc ON dlocc.ID = dloc.Country_ID
	LEFT JOIN MDS.mdm.Country dc	ON dc.[Name] COLLATE DATABASE_DEFAULT = prem.InsuredDomicile
	LEFT JOIN MDS.mdm.Country diso2	ON diso2.[ISO Alpha-2 Code] COLLATE DATABASE_DEFAULT = prem.InsuredDomicile
	LEFT JOIN MDS.mdm.Country diso	ON diso.[ISO English Short Name] COLLATE DATABASE_DEFAULT = prem.InsuredDomicile
	LEFT JOIN MDS.mdm.Location rloc ON rloc.Code COLLATE DATABASE_DEFAULT = prem.RiskCountry
	LEFT JOIN MDS.mdm.Country rlocc ON rlocc.ID = rloc.Country_ID
	--LEFT JOIN MDS.mdm.Country rdloc ON rdloc.[Name] = SUBSTRING(COALESCE(dlocc.[Name], dc.[Name], diso.[Name]), 1 ,2)
	LEFT JOIN MDS.mdm.Country rc	ON rc.[Name] COLLATE DATABASE_DEFAULT = prem.RiskCountry
	LEFT JOIN MDS.mdm.Country riso2	ON riso2.[ISO Alpha-2 Code] COLLATE DATABASE_DEFAULT = prem.RiskCountry
	LEFT JOIN MDS.mdm.Country riso	ON riso.[ISO English Short Name] COLLATE DATABASE_DEFAULT = prem.RiskCountry
) mdslkp
