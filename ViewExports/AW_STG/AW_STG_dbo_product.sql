
CREATE VIEW [dbo].[product]
  AS
    /**********************************************************************************
	**		Name:	dbo.product
	**		Desc:	A view to UNION ALL source system's product data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's product data
	**		15/08/2012		Simon Assedner	Added Genius view
	**		
	**********************************************************************************/

SELECT  product_mapping_key ,
            external_key ,
            product_code ,
            product_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_product (NOLOCK)
    
UNION ALL

SELECT  product_mapping_key ,
            external_key ,
            product_code ,
            product_name ,
            source_key ,
            hash_value
    FROM    [genius_insight].stage_product (NOLOCK)
    


