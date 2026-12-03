
CREATE VIEW [dbo].[loss_type]
  AS
    /**********************************************************************************
	**		Name:	dbo.loss_type
	**		Desc:	A view to UNION ALL source system's line of business data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's line of business data
	**		17/08/2012		Simon Assender	Added genius
	**		
	**********************************************************************************/

SELECT  loss_type_mapping_key ,
            external_key ,
            loss_type_code ,
            loss_type_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_loss_type (NOLOCK)
 
 UNION ALL
 
 SELECT  loss_type_mapping_key ,
            external_key ,
            loss_type_code ,
            loss_type_name ,
            source_key ,
            hash_value
    FROM    [genius_insight].stage_loss_type (NOLOCK)
     


