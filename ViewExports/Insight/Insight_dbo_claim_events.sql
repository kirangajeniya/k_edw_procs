CREATE VIEW dbo.claim_events
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.claim_event_mapping_key
		, map.event_description source_event_description
	  FROM mdm.claim_events mdm
	  INNER JOIN mapping.claim_events map
			ON mdm.claim_event_key = map.claim_event_key

