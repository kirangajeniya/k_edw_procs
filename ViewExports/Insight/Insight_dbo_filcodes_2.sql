CREATE VIEW dbo.filcodes_2
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.filcode_2_mapping_key
		, map.filcode_2_name source_filcode_2_name
	  FROM mdm.filcodes_2 mdm
	  INNER JOIN mapping.filcodes_2 map
			ON mdm.filcode_2_key = map.filcode_2_key

