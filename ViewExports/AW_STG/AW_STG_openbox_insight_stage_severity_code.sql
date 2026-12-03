
CREATE VIEW openbox_insight.[stage_severity_code]

AS

select ISNULL(severity_code_mapping_key, row_number() OVER ( ORDER BY row_key )) AS severity_code_mapping_key ,
            CAST(external_key AS SMALLINT) AS external_key,
            CAST(severity_code AS VARCHAR(3)) AS severity_code,
            CAST(severity_code_name AS VARCHAR(200)) AS severity_code_name, 
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             (	CAST(severity_code AS VARCHAR(3)) +
																CAST(severity_code_name AS VARCHAR(200))
															  )
															 )
													)	
													,3, 32) AS hash_value
from
(
SELECT 
	rq.lTypeOfServerityCodeKey AS external_key ,
	rqm.severity_code_mapping_key AS severity_code_mapping_key ,
	rq.lTypeOfServerityCodeKey AS row_key ,
	rq.sCode AS severity_code , 
	rq.sServerityCode AS severity_code_name , 
	s.source_key 
	
FROM 
AW_SRC.openbox_insight.TypeOfServerityCode rq

CROSS JOIN INSIGHT.dbo.sources s

LEFT JOIN INSIGHT.mapping.severity_codes rqm 
	ON rq.lTypeOfServerityCodeKey = rqm.external_key
	AND rqm.source_key = s.source_key
	
WHERE s.source_name = 'openbox'

) source_data

