
CREATE VIEW [dbo].[catastrophe_type]
  AS
    
    /**********************************************************************************
	*
	*		Name:	dbo.catastrophe_type
	*		Desc:	A view to UNION ALL source system's line of business data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		08/12/2011		Neil Reilly		A view to UNION ALL source system's line of business data
	*       05/23/2012      Jeff Devine     Adding in TIRS Catastrophes
	*		16/08/2012		Simon Assender	Corrected view names
	*		
	**********************************************************************************/

    SELECT  
        catastrophe_type_mapping_key ,
        external_key ,
        catastrophe_type_code ,
        catastrophe_type_name ,
        source_key ,
        hash_value
    FROM
        openbox_insight.stage_catastrophe_type (NOLOCK)
  
    UNION ALL
  
    SELECT  
        catastrophe_type_mapping_key ,
        external_key ,
        catastrophe_type_code ,
        catastrophe_type_name ,
        source_key ,
        hash_value
    FROM
        tirs_insight.stage_catastrophe_type (NOLOCK)

    UNION ALL
  
    SELECT  
        catastrophe_type_mapping_key ,
        external_key ,
        catastrophe_type_code ,
        catastrophe_type_name ,
        source_key ,
        hash_value
    FROM
        [genius_insight].stage_catastrophe_type (NOLOCK)
    


