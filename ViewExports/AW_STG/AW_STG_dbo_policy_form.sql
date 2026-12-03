
CREATE VIEW [dbo].[policy_form]
  AS
    /**********************************************************************************
	**		Name:	dbo.policy_form
	**		Desc:	A view to UNION ALL source system's line of business data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's line of business data
	**
	**		
	**********************************************************************************/

SELECT  policy_form_mapping_key ,
            external_key ,
            policy_form_code ,
            policy_form_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_policy_form (NOLOCK)
    


