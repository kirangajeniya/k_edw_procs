
CREATE VIEW [dbo].[policy_term]
  AS
    /**********************************************************************************
	**		Name:	dbo.policy_term
	**		Desc:	A view to UNION ALL source system's line of business data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's line of business data
	**
	**		
	**********************************************************************************/

SELECT  policy_term_mapping_key ,
            external_key ,
            policy_term_code ,
            policy_term_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_policy_term (NOLOCK)
    


