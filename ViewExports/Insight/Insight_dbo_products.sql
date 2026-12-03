CREATE VIEW dbo.products
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.product_mapping_key
		, map.product_name source_product_name
	  FROM mdm.products mdm
	  INNER JOIN mapping.products map
			ON mdm.product_key = map.product_key

