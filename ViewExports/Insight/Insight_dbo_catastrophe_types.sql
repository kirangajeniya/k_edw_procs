CREATE VIEW dbo.catastrophe_types
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.catastrophe_type_mapping_key
		, map.catastrophe_type_name source_catastrophe_type_name
	  FROM mdm.catastrophe_types mdm
	  INNER JOIN mapping.catastrophe_types map
			ON mdm.catastrophe_type_key = map.catastrophe_type_key

