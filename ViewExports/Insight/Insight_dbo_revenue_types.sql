CREATE VIEW dbo.revenue_types
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.revenue_type_mapping_key
		, map.revenue_type_name source_revenue_type_name
	  FROM mdm.revenue_types mdm
	  INNER JOIN mapping.revenue_types map
			ON mdm.revenue_type_key = map.revenue_type_key

