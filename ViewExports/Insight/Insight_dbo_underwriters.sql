CREATE VIEW dbo.underwriters
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.underwriter_mapping_key
		, map.underwriter_name source_underwriter_name
	  FROM mdm.underwriters mdm
	  INNER JOIN mapping.underwriters map
			ON mdm.underwriter_key = map.underwriter_key

