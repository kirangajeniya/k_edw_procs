
CREATE VIEW [dbo].[NAIC]
  AS
    /**********************************************************************************
	*
	*		Name:	dbo.NAIC
	*		Desc:	A view to UNION ALL source system's NAIC data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		08/12/2011		Neil Reilly		A view to UNION ALL source system's NAIC data
	*		05/24/2012		Jeff Devine		Added TIRS
	*		09/08/2012		Simon Assender	Added Genius
	*		
	**********************************************************************************/

	SELECT  
		NAIC_mapping_key ,
        external_key ,
        NAIC_code ,
        NAIC_name ,
        source_key ,
        hash_value 
	FROM 
		AW_STG.openbox_insight.stage_naic (NOLOCK)
	
	UNION ALL
	
	SELECT  
		NAIC_mapping_key ,
        external_key ,
        NAIC_code ,
        NAIC_name ,
        source_key ,
        hash_value 
	FROM 
		AW_STG.tirs_insight.stage_naic (NOLOCK)
    
	UNION ALL
	
	SELECT  
		NAIC_mapping_key ,
        external_key ,
        NAIC_code ,
        NAIC_name ,
        source_key ,
        hash_value 
	FROM 
		AW_STG.[genius_insight].stage_naic (NOLOCK)


