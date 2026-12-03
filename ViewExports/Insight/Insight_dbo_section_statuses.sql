CREATE VIEW dbo.section_statuses
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.section_status_mapping_key
		, map.section_status_name source_section_status_name
	  FROM mdm.section_statuses mdm
	  INNER JOIN mapping.section_statuses map
			ON mdm.section_status_key = map.section_status_key

