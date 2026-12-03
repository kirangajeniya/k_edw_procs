CREATE VIEW dbo.policy_types
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.policy_type_mapping_key
		, map.policy_type_name source_policy_type_name
	  FROM mdm.policy_types mdm
	  INNER JOIN mapping.policy_types map
			ON mdm.policy_type_key = map.policy_type_key

