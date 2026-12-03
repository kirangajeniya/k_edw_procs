CREATE VIEW dbo.PUCs
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.PUC_mapping_key
		, map.PUC_name source_PUC_name
	  FROM mdm.PUCs mdm
	  INNER JOIN mapping.PUCs map
			ON mdm.PUC_key = map.PUC_key

