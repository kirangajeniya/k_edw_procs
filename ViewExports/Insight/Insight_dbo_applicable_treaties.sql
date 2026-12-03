CREATE VIEW dbo.applicable_treaties
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.applicable_treaty_mapping_key
		, map.treaty source_treaty
	  FROM mdm.applicable_treaties mdm
	  INNER JOIN mapping.applicable_treaties map
			ON mdm.applicable_treaty_key = map.applicable_treaty_key

