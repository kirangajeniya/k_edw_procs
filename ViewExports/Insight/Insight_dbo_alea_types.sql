CREATE VIEW dbo.alea_types
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.alea_type_mapping_key
		, map.alea_type_name source_alea_type_name
	  FROM mdm.alea_types mdm
	  INNER JOIN mapping.alea_types map
			ON mdm.alea_type_key = map.alea_type_key

