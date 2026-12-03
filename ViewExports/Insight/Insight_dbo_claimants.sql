CREATE VIEW dbo.claimants
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.claimant_mapping_key
		, map.claimant_name source_claimant_name
	  FROM mdm.claimants mdm
	  INNER JOIN mapping.claimants map
			ON mdm.claimant_key = map.claimant_key

