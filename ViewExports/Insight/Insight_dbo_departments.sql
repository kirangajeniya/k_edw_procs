CREATE VIEW dbo.departments
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.department_mapping_key
		, map.department_name source_department_name
	  FROM mdm.departments mdm
	  INNER JOIN mapping.departments map
			ON mdm.department_key = map.department_key

