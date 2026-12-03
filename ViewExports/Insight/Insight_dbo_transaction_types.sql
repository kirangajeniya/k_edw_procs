CREATE VIEW dbo.transaction_types
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.transaction_type_mapping_key
		, map.transaction_type_name source_transaction_type_name
	  FROM mdm.transaction_types mdm
	  INNER JOIN mapping.transaction_types map
			ON mdm.transaction_type_key = map.transaction_type_key

