CREATE VIEW dbo.loss_types
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.loss_type_mapping_key
		, map.loss_type_name source_loss_type_name
	  FROM mdm.loss_types mdm
	  INNER JOIN mapping.loss_types map
			ON mdm.loss_type_key = map.loss_type_key

