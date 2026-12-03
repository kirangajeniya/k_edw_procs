CREATE VIEW dbo.policy_statuses
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.policy_status_mapping_key
		, map.status_name source_status_name
	  FROM mdm.policy_statuses mdm
	  INNER JOIN mapping.policy_statuses map
			ON mdm.policy_status_key = map.policy_status_key

