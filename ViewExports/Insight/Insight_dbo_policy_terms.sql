CREATE VIEW dbo.policy_terms
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.policy_term_mapping_key
		, map.policy_term_name source_policy_term_name
	  FROM mdm.policy_terms mdm
	  INNER JOIN mapping.policy_terms map
			ON mdm.policy_term_key = map.policy_term_key

