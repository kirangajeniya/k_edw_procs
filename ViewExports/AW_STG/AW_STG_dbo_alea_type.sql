
CREATE VIEW [dbo].[alea_type]
  AS
    /**********************************************************************************
    *
	*		Name:	dbo.alea_type
	*		Desc:	A view to UNION ALL source system's alea_type data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*       05/25/2012      Jeff Devine     Inital Version
	*
	*		
	**********************************************************************************/

    SELECT  
        alea_type_mapping_key ,
        external_key ,
        alea_type_code ,
        alea_type_name ,
        source_key ,
        hash_value
    FROM    
        tirs_insight.stage_alea_type (NOLOCK)
    


