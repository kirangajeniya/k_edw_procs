CREATE VIEW dbo.lines_of_business
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.line_of_business_mapping_key
		, map.line_of_business_name source_line_of_business_name
	  FROM mdm.lines_of_business mdm
	  INNER JOIN mapping.line_of_business map
			ON mdm.line_of_business_key = map.line_of_business_key

