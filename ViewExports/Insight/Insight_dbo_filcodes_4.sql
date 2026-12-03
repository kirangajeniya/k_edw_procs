CREATE VIEW dbo.filcodes_4
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.filcode_4_mapping_key
		, map.filcode_4_name source_filcode_4_name
	  FROM mdm.filcodes_4 mdm
	  INNER JOIN mapping.filcodes_4 map
			ON mdm.filcode_4_key = map.filcode_4_key

