
CREATE VIEW openbox_insight.[stage_policy_type]
AS
    /**********************************************************************************
	**		Name:	dbo.policy_type
	**		Desc:	A view to union all source system's policy_type data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's policy_type data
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
    FROM    ( SELECT    tt.policy_type_mapping_key ,
                        lClientMOPKey AS external_key ,
                        lClientMOPKey AS row_key ,
                        CAST(sCode AS VARCHAR(10)) AS policy_type_code ,
                        CAST(sClientMOP AS VARCHAR(100)) AS policy_type_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.ClientMOP
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.policy_types tt ON policy_type_code = tt.policy_type_code
                                                              AND tt.source_key = s.source_key
              WHERE     s.source_name = 'OPENBOX'
            ) source_data  
    
    


