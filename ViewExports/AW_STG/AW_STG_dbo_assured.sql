
CREATE VIEW [dbo].[assured]
  AS
    /**********************************************************************************
	**		Name:	dbo.assured
	**		Desc:	A view to UNION ALL source system's assured data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's assured data
	**      06/12/2012      Jeff Devine     Added Genius
	**		06/13/2012		Jeff Devine		Added TIRS
	**		16/08/2012		Simon Assender	Corrected view names
	**	
	**********************************************************************************/

    SELECT  
        assured_mapping_key ,
        external_key ,
        source_key ,
        legal_name ,
        assured_code ,
        assured_name ,
        assured_reference ,
        to_be_known_as ,
        DnB_number ,
        address_key ,
        hash_value,
        source_system = 'openbox'
    FROM    
        AW_STG.openbox_insight.stage_assured  (NOLOCK)
        
    UNION ALL

    SELECT  
        assured_mapping_key ,
        external_key ,
        source_key ,
        legal_name ,
        assured_code ,
        assured_name ,
        assured_reference ,
        to_be_known_as ,
        DnB_number ,
        address_key ,
        hash_value,
        source_system = 'genius'
    FROM    
        AW_STG.[genius_insight].stage_assured  (NOLOCK)
    
	UNION ALL
	
	SELECT  
        assured_mapping_key ,
        external_key ,
        source_key ,
        legal_name ,
        assured_code ,
        assured_name ,
        assured_reference ,
        to_be_known_as ,
        DnB_number ,
        address_key ,
        hash_value,
        source_system = 'tirs'
    FROM    
        AW_STG.tirs_insight.stage_assured  (NOLOCK)
    



