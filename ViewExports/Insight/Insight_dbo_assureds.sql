CREATE VIEW dbo.assureds
	WITH SCHEMABINDING
AS


	SELECT mdm.assured_key
		, mdm.legal_name
		, CASE WHEN mdm.assured_key < 1 THEN map.assured_code ELSE mdm.assured_code END assured_code
		, CASE WHEN mdm.assured_key < 1 THEN map.assured_name ELSE mdm.assured_name END assured_name
		, mdm.assured_reference
		, mdm.to_be_known_as
		, mdm.DnB_number
		, mdm.address_key
		, mdm.insert_datetime
		, mdm.modify_datetime
		, mdm.inserted_by
		, map.assured_mapping_key
		, map.assured_code source_assured_code
		, map.assured_name source_assured_name
	  FROM mdm.assureds mdm
	  INNER JOIN mapping.assureds map
			ON mdm.assured_key = map.assured_key

