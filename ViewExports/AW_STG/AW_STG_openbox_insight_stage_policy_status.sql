
CREATE VIEW openbox_insight.[stage_policy_status]
AS
    /**********************************************************************************
	**		Name:	dbo.policy_status
	**		Desc:	A view to union all source system's policy_status data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's policy_status data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(policy_status_mapping_key, ROW_NUMBER() OVER ( ORDER BY row_key )) AS policy_status_mapping_key ,
            external_key ,
            status_code ,
            status_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                             ( status_code
                                                              + status_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    ps.policy_status_mapping_key ,
                        esm.lEntityStateMemberKey AS external_key ,
                        esm.lEntityStateMemberKey AS row_key ,
                        CAST(esm.lEntityStateMemberKey AS VARCHAR(10)) AS status_code ,
                        CAST(esm.sEntitySTateMember AS VARCHAR(100)) AS status_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.EntitystateMembers esm
                        INNER JOIN AW_SRC.openbox_insight.Entity e ON e.lEntityStateKey = esm.lEntitySTateKey
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.policy_statuses ps ON esm.lEntityStateMemberKey = ps.external_key
                                                              AND ps.source_key = s.source_key
              WHERE     E.lentityKey = 611
                        AND s.source_name = 'OPENBOX'
            ) source_data 
    


