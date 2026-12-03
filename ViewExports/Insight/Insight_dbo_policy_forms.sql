CREATE VIEW dbo.policy_forms
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.policy_form_mapping_key
		, map.policy_form_name source_policy_form_name
	  FROM mdm.policy_forms mdm
	  INNER JOIN mapping.policy_forms map
			ON mdm.policy_form_key = map.policy_form_key

