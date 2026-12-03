CREATE VIEW dbo.severity_codes
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.severity_code_mapping_key
		, map.severity_code_name source_severity_code_name
	  FROM mdm.severity_codes mdm
	  INNER JOIN mapping.severity_codes map
			ON mdm.severity_code_key = map.severity_code_key

