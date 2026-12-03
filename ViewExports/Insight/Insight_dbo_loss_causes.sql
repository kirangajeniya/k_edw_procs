CREATE VIEW dbo.loss_causes
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.loss_cause_mapping_key
		, map.loss_cause_name source_loss_cause_name
	  FROM mdm.loss_causes mdm
	  INNER JOIN mapping.loss_causes map
			ON mdm.loss_cause_key = map.loss_cause_key

