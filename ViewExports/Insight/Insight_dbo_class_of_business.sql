CREATE VIEW dbo.class_of_business
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.class_of_business_mapping_key
		, map.class_of_business_name source_class_of_business_name
	  FROM mdm.class_of_business mdm
	  INNER JOIN mapping.class_of_business map
			ON mdm.class_of_business_key = map.class_of_business_key

