CREATE VIEW dbo.reserve_qualifiers
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.reserve_qualifier_mapping_key
		, map.reserve_qualifier_name source_reserve_qualifier_name
	  FROM mdm.reserve_qualifiers mdm
	  INNER JOIN mapping.reserve_qualifiers map
			ON mdm.reserve_qualifier_key = map.reserve_qualifier_key

