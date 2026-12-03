CREATE VIEW dbo.risk_codes
-- WITH SCHEMABINDING
AS

	SELECT mdm.*
		, map.risk_code_mapping_key
		, map.risk_code_name source_risk_code_name
	  FROM mdm.risk_codes mdm
	  INNER JOIN mapping.risk_codes map
			ON mdm.risk_code_key = map.risk_code_key

