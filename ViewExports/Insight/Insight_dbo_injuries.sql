CREATE VIEW dbo.injuries
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.injury_mapping_key
		, map.injury_name source_injury_name
	  FROM mdm.injuries mdm
	  INNER JOIN mapping.injuries map
			ON mdm.injury_key = map.injury_key

