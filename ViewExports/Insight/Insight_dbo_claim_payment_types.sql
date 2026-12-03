CREATE VIEW dbo.claim_payment_types
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.claim_payment_type_mapping_key
		, map.claim_payment_type_name source_claim_payment_type_name
	  FROM mdm.claim_payment_types mdm
	  INNER JOIN mapping.claim_payment_types map
			ON mdm.claim_payment_type_key = map.claim_payment_type_key

