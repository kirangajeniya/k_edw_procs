
CREATE VIEW [dbo].[claim_handler]
AS

    /**********************************************************************************
    *
	*		Name:	dbo.claim_handler
	*		Desc:	A view to UNION ALL source system's claim handler/examiner data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		05/30/2012		Jeff Devine     Initial version
	*		06/06/2012		Jeff Devine		Added Genius
	*
	*		
	**********************************************************************************/
 
    SELECT      
        claim_handler_mapping_key,
        external_key,
        source_key,
        claim_handler_code,
        full_name,
        first_name,
        last_name,
        title,
        email,
        hash_value ,
		1 AS map_on
    FROM
        AW_STG.openbox_insight.stage_claim_handler  (NOLOCK)
        
    UNION ALL
    
    SELECT      
        claim_handler_mapping_key,
        external_key,
        source_key,
        claim_handler_code,
        full_name,
        first_name,
        last_name,
        title,
        email,
        hash_value  ,
		1 AS map_on
    FROM
        AW_STG.tirs_insight.stage_claim_handler  (NOLOCK)

	UNION ALL
    
    SELECT      
        claim_handler_mapping_key,
        external_key,
        source_key,
        claim_handler_code,
        full_name,
        first_name,
        last_name,
        title,
        email,
        hash_value  ,
		2 AS map_on
    FROM
        AW_STG.[genius_insight].stage_claim_handler  (NOLOCK)



