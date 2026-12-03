
CREATE VIEW [dbo].[policy_type]
  AS
    /**********************************************************************************
	**		Name:	dbo.policy_type
	**		Desc:	A view to UNION ALL source system's line of business data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's line of business data
	**
	**		
	**********************************************************************************/

SELECT  policy_type_mapping_key ,
            external_key ,
            policy_type_code ,
            policy_type_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_policy_type (NOLOCK)
    
    UNION ALL
    
SELECT  policy_type_mapping_key ,
            external_key ,
            policy_type_code ,
            policy_type_name ,
            source_key ,
            hash_value
    FROM    [genius_insight].stage_policy_type (NOLOCK)    
    


