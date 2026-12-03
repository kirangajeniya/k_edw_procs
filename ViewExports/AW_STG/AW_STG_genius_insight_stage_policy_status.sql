
CREATE VIEW [genius_insight].[stage_policy_status]
AS
    /**********************************************************************************
	**		Name:	dbo.section_status
	**		Desc:	A view for Genius source system's policy_status data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/23/2012		Simon Assender	A view for Genius source system's policy_status data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(policy_status_mapping_key, row_number() OVER ( ORDER BY row_key )) AS policy_status_mapping_key ,
            external_key ,
            status_code,
            status_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1', (status_code + status_name))), 3, 32) AS hash_value
    FROM    ( SELECT    DISTINCT ps.policy_status_mapping_key ,
                        NULL AS external_key ,
                        NULL AS row_key ,
                        CAST(ZHRT.RTSSCD AS VARCHAR(10)) AS status_code ,
                        CAST(ZHRT.RTSSDS  AS VARCHAR(100)) AS status_name,
                        s.source_key
              FROM      AW_SRC.[genius_insight].ZHRTDF00_MasterStatus ZHRT
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.policy_statuses ps ON ZHRT.RTSSCD = ps.status_code AND ps.source_key = s.source_key
              WHERE     s.source_name = 'GENIUS'
            ) source_data 
    


