
CREATE VIEW [dbo].[applicable_treaty] AS

    /**********************************************************************************
	**		Name:	dbo.applicabletreaty
	**		Desc:	A view to UNION ALL source system's applicabletreaty data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		
	**		
	**********************************************************************************/

    SELECT  
		applicable_treaty_key,
		treaty_code,
		treaty,
		treaty_search,
		department_mapping_key,
		product_mapping_key,
		source_key,
		hash_value
    FROM    
        openbox_insight.stage_applicable_treaty (NOLOCK)



