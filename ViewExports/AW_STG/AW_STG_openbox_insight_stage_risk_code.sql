
CREATE VIEW openbox_insight.[stage_risk_code]

AS

select ISNULL(risk_code_mapping_key, row_number() OVER ( ORDER BY row_key )) AS risk_code_mapping_key ,
            CAST(external_key AS SMALLINT) AS external_key,
            CAST(risk_code AS VARCHAR(3)) AS risk_code,
            CAST(risk_code_name AS VARCHAR(200)) AS risk_code_name, 
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             (	CAST(risk_code AS VARCHAR(3)) +
																CAST(risk_code_name AS VARCHAR(200))
															  )
															 )
													)	
													,3, 32) AS hash_value
from
(
SELECT 
	rc.lTypeOfRiskCodeKey AS external_key ,
	rcm.risk_code_mapping_key AS risk_code_mapping_key ,
	rc.lTypeOfRiskCodeKey AS row_key ,
	rc.sCode AS risk_code , 
	rc.sRiskClass AS risk_code_name , 
	s.source_key 
	
FROM 
AW_SRC.openbox_insight.TypeOfRiskCode rc

CROSS JOIN INSIGHT.dbo.sources s

LEFT JOIN INSIGHT.mapping.risk_codes rcm 
	ON rc.lTypeOfRiskCodeKey = rcm.external_key
	AND rcm.source_key = s.source_key
	
WHERE s.source_name = 'openbox'

) source_data

