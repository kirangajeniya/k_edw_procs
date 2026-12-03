
CREATE VIEW [genius_insight].[stage_section_status]
AS
    /**********************************************************************************
	**		Name:	dbo.section_status
	**		Desc:	A view for Genius source system's section_status data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/16/2012		Simon Assender	A view for Genius source system's section_status data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(section_status_mapping_key, row_number() OVER ( ORDER BY row_key )) AS section_status_mapping_key ,
            external_key ,
            section_status_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1', section_status_name)), 3, 32) AS hash_value
    FROM    ( SELECT    DISTINCT ps.section_status_mapping_key ,
                        NULL AS external_key,
                        NULL AS row_key,
                        CASE ZUSK.SKSKMS WHEN 0 THEN 'Previous' WHEN 1 THEN 'Current' WHEN 2 THEN 'Cancelled' END AS section_status_name ,
                        s.source_key
              FROM      AW_SRC.[genius_insight].ZUSKDF00_Section ZUSK
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.section_statuses ps 
                        ON 
                        (CASE ZUSK.SKSKMS WHEN 0 THEN 'Previous' WHEN 1 THEN 'Current' WHEN 2 THEN 'Cancelled' END)
                         = ps.section_status_name 
                         AND ps.source_key = s.source_key
              WHERE     s.source_name = 'GENIUS'
            ) source_data 
    


