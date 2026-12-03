
CREATE VIEW openbox_insight.[stage_claim_status]
AS
    /**********************************************************************************
	**		Name:	dbo.claim_statuses
	**		Desc:	A view to union all source system's claim_status data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's claim_status data
	**      05/23/2012      Jeff Devine     Switched external key to varchar to work with other systems
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(claim_status_mapping_key, row_number() OVER ( ORDER BY row_key )) AS claim_status_mapping_key ,
            external_key ,
            status_code ,
            status_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(
                HashBytes('SHA1', status_name)), 3, 32) AS hash_value
    FROM    ( 
        SELECT    
            ps.claim_status_mapping_key ,
            esm.lEntityStateMemberKey AS external_key ,
            esm.lEntityStateMemberKey AS row_key ,
            CONVERT(VARCHAR(10),esm.lEntityStateMemberKey) AS status_code ,
            esm.sEntitySTateMember AS status_name ,
            s.source_key
    FROM      
        AW_SRC.openbox_insight.EntitystateMembers esm
    INNER JOIN 
        AW_SRC.openbox_insight.Entity e 
            ON e.lEntityStateKey = esm.lEntitySTateKey
    CROSS JOIN 
        INSIGHT.dbo.sources s
    LEFT JOIN 
        INSIGHT.mapping.claim_statuses ps 
            ON esm.lEntityStateMemberKey = ps.external_key 
            AND ps.source_key = s.source_key
    WHERE     
        e.lEntityKey = 445
        AND s.source_name = 'OPENBOX'
    ) source_data    
    


