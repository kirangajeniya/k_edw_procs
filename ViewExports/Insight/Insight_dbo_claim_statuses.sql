CREATE VIEW dbo.claim_statuses
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.claim_status_mapping_key
		, map.status_name source_status_name
	  FROM mdm.claim_statuses mdm
	  INNER JOIN mapping.claim_statuses map
			ON mdm.claim_status_key = map.claim_status_key

