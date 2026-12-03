
CREATE VIEW openbox_insight.[stage_reserve_qualifier]

AS

select ISNULL(reserve_qualifier_mapping_key, row_number() OVER ( ORDER BY row_key )) AS reserve_qualifier_mapping_key ,
            CAST(external_key AS SMALLINT) AS external_key,
            CAST(reserve_qualifier_code AS VARCHAR(3)) AS reserve_qualifier_code,
            CAST(reserve_qualifier_name AS VARCHAR(200)) AS reserve_qualifier_name, 
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             (	CAST(reserve_qualifier_code AS VARCHAR(3)) +
																CAST(reserve_qualifier_name AS VARCHAR(200))
															  )
															 )
													)	
													,3, 32) AS hash_value
from
(
SELECT 
	rq.lTypeOfReserveQualifierKey AS external_key ,
	rqm.reserve_qualifier_mapping_key AS reserve_qualifier_mapping_key ,
	rq.lTypeOfReserveQualifierKey AS row_key ,
	rq.sCode AS reserve_qualifier_code , 
	rq.sReserveQualifier AS reserve_qualifier_name , 
	s.source_key 
	
FROM 
AW_SRC.openbox_insight.TypeOfReserveQualifier rq

CROSS JOIN INSIGHT.dbo.sources s

LEFT JOIN INSIGHT.mapping.reserve_qualifiers rqm 
	ON rq.lTypeOfReserveQualifierKey = rqm.external_key
	AND rqm.source_key = s.source_key
	
WHERE s.source_name = 'openbox'

) source_data

