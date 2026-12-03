CREATE VIEW dbo.branches
	WITH SCHEMABINDING
AS

	SELECT mdm.branch_key
		, CASE WHEN mdm.branch_key < 1 THEN map.branch_code ELSE mdm.branch_code END branch_code
		, CASE WHEN mdm.branch_key < 1 THEN map.branch_name ELSE mdm.branch_name END branch_name
		, mdm.branch_group_key
		, mdm.distribution_channel
		, mdm.insert_datetime
		, mdm.modify_datetime
		, mdm.inserted_by
		, map.branch_mapping_key
		, map.branch_code source_branch_code
		, map.branch_name source_branch_name
	  FROM mdm.branches mdm
	  INNER JOIN mapping.branches map
			ON mdm.branch_key = map.branch_key

