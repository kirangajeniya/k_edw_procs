
CREATE VIEW dbo.VW_MDM_SOURCE_TO_ISO_COUNTRY
AS 
	SELECT  l.Code COLLATE Latin1_General_CI_AI AS SOURCE_COUNTRY ,
			c.Name COLLATE Latin1_General_CI_AI AS MAPPED_COUNTRY ,
			c.[ISO Standard_Name] AS IS_MAPPED_COUNTRY_ISO_STANDARD ,
			c.[ISO Alpha-2 Code] AS ISO_ALPHA_2_CODE ,
			c.[ISO Alpha-3 Code] AS ISO_ALPHA_3_CODE ,
			c.[ISO Numeric] AS ISO_NUMERIC_CODE ,
			c.[ISO English Short Name] AS ISO_ENGLISH_SHORT_NAME ,
			c.[Lloyds Materiality_Name] AS IS_LLOYDS_MATERIAL ,
			c.[Lloyds Country Code] AS LLOYDS_COUNTRY_CODE ,
			c.[European Economic Area Member_Name] AS IS_EUROPEAN_ECONOMIC_AREA ,
			c.[AW Targeted_Name] AS IS_AW_TARGETED ,
			c.[AW White List_Name] AS ON_AW_WHITE_LIST
	FROM    MDS.mdm.Location l
			INNER JOIN MDS.mdm.Country c ON l.Country_Code = c.Code
	WHERE   l.ValidationStatus = 'Validation Succeeded'
			AND c.ValidationStatus = 'Validation Succeeded'
