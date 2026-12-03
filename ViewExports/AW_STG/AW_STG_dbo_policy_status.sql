
CREATE VIEW [dbo].[policy_status]
  AS
    /**********************************************************************************
	**		Name:	dbo.policy_status
	**		Desc:	A view to UNION ALL source system's policy_status data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's policy_status data
	**
	**		
	**********************************************************************************/

SELECT  policy_status_mapping_key ,
            external_key ,
            status_code,
            status_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_policy_status (NOLOCK)

UNION ALL

SELECT  policy_status_mapping_key ,
            external_key ,
            status_code,
            status_name ,
            source_key ,
            hash_value
    FROM    [genius_insight].stage_policy_status (NOLOCK)
 
UNION ALL

SELECT  policy_status_mapping_key ,
            external_key ,
            status_code,
            status_name ,
            source_key ,
            hash_value
    FROM    tirs_insight.stage_policy_status (NOLOCK)   




