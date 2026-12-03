CREATE VIEW dbo.iso_currencies
	WITH SCHEMABINDING
AS

	SELECT mdm.iso_currency_key
		, CASE WHEN mdm.iso_currency_key < 1 THEN map.currency_code ELSE mdm.iso_currency_code END iso_currency_code
		, CASE WHEN mdm.iso_currency_key < 1 THEN map.currency_name ELSE mdm.iso_currency_name END iso_currency_name
		, mdm.numeric_currency_code
		, mdm.insert_datetime
		, mdm.inserted_by
		, map.currency_mapping_key
		, map.currency_code source_currency_code
		, map.currency_name source_currency_name
	  FROM mdm.iso_currencies mdm
	  INNER JOIN mapping.currencies map
			ON mdm.iso_currency_key = map.iso_currency_key

