
CREATE VIEW [dbo].[revenue_type]
  AS
    /**********************************************************************************
	**		Name:	dbo.revenue_type
	**		Desc:	A view to UNION ALL source system's revenue_type data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's revenue_type data
	**
	**		
	**********************************************************************************/

SELECT  revenue_type_mapping_key ,
            external_key ,
            revenue_type_code ,
            revenue_type_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_revenue_type (NOLOCK)

UNION ALL

SELECT  revenue_type_mapping_key ,
            external_key ,
            revenue_type_code ,
            revenue_type_name ,
            source_key ,
            hash_value
    FROM    [genius_insight].stage_revenue_type (NOLOCK)
    


