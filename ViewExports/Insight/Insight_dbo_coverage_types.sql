CREATE VIEW dbo.coverage_types
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.coverage_type_mapping_key
		, map.coverage_type_name source_coverage_type_name
	  FROM mdm.coverage_types mdm
	  INNER JOIN mapping.coverage_types map
			ON mdm.coverage_type_key = map.coverage_type_key

