
CREATE VIEW openbox_insight.[stage_section_status]
AS
    /**********************************************************************************
	**		Name:	dbo.section_status
	**		Desc:	A view to union all source system's section_status data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's section_status data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(section_status_mapping_key, row_number() OVER ( ORDER BY row_key )) AS section_status_mapping_key ,
            external_key ,
            section_status_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1', section_status_name)), 3, 32) AS hash_value
    FROM    ( SELECT    ps.section_status_mapping_key ,
                        esm.lEntityStateMemberKey AS external_key ,
                        esm.lEntityStateMemberKey AS row_key ,
                        esm.sEntitySTateMember AS section_status_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.EntitystateMembers esm
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.section_statuses ps ON esm.lEntityStateMemberKey = ps.external_key AND ps.source_key = s.source_key
              WHERE     esm.lentitystatekey = 2032
                        AND s.source_name = 'OPENBOX'
            ) source_data 
    


