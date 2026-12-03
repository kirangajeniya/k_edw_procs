
CREATE VIEW [genius_insight].[stage_policy_type]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].policy_type
	**		Desc:	A view to union all source system's policy_type data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		28/08/2012		Simon Assender	A view for Genius source system's policy_type data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(policy_type_mapping_key,
                   row_number() OVER ( ORDER BY row_key )) AS policy_type_mapping_key ,
            external_key ,
            policy_type_code ,
            policy_type_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( policy_type_code
                                                              + policy_type_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT   DISTINCT tt.policy_type_mapping_key ,
                        NULL AS external_key ,
                        NULL AS row_key ,
                        CAST(MJMJCD AS VARCHAR(10)) AS policy_type_code ,
                        CAST(MJMJDS AS VARCHAR(100)) AS policy_type_name ,
                        s.source_key
              FROM      AW_SRC.[genius_insight].ZHMJDF00_MasterMajorType
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.policy_types tt ON MJMJCD = tt.policy_type_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'GENIUS'
            ) source_data  
    
    


