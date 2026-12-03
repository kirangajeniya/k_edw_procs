CREATE VIEW dbo.NAICs
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.NAIC_mapping_key
		, map.NAIC_name source_NAIC_name
	  FROM mdm.NAICs mdm
	  INNER JOIN mapping.NAICs map
			ON mdm.NAIC_key = map.NAIC_key

