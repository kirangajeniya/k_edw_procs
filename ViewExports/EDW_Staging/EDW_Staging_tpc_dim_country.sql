


CREATE VIEW [tpc].[dim_country]
	AS 


SELECT [country_key]
      ,[country_name]
      ,[country_code]
      ,[iso_standard]
      ,[iso_alpha_2_code]
      ,[iso_alpha_3_code]
      ,[iso_numeric]
      ,[iso_english_short_name]
      ,[iso_french_short_name]
      ,[lloyds_materiality]
      ,[lloyds_country_code]
      ,[european_economic_area_member]
	  ,	CASE [lloyds_materiality] 
		WHEN 1 
		THEN [country_name]
		ELSE
			CASE [european_economic_area_member]
			WHEN 1
			THEN 'Other EEA'
			ELSE 'Other Non-EEA'
			END
		END AS [lloyds_material_country]
	  ,	CASE [lloyds_materiality] 
		WHEN 1 
		THEN [iso_alpha_2_code]
		ELSE
			CASE [european_economic_area_member]
			WHEN 1
			THEN 'X3'
			ELSE 'X4'
			END
		END AS [lloyds_material_country_code]
  FROM [tpc].[country] cty
WHERE EXISTS (
	SELECT DISTINCT solvency_country_key FROM tpc.policy pol WHERE pol.solvency_country_key = cty.country_key
	UNION
	SELECT DISTINCT solvency_country_key FROM tpc.technical_provisions tp WHERE tp.solvency_country_key = cty.country_key
	)

