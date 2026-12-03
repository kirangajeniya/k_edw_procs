
CREATE VIEW [dbo].[PUC]
  AS
    /**********************************************************************************
	**		Name:	dbo.PUC
	**		Desc:	A view to UNION ALL source system's PUC data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's PUC data
	**		08/15/2012		Simon Assender	Added Genius
	**		
	**********************************************************************************/

SELECT  PUC_mapping_key ,
            external_key ,
            PUC_code ,
            PUC_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_PUC (NOLOCK)
    
     UNION ALL 
 
 SELECT  PUC_mapping_key ,
            external_key ,
            PUC_code ,
            PUC_name ,
            source_key ,
            hash_value
    FROM    [genius_insight].stage_PUC (NOLOCK)   
    


