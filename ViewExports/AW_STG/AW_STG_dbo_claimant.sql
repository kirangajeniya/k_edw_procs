
CREATE VIEW [dbo].[claimant]
 AS
    /**********************************************************************************
    *
	*		Name:	dbo.claimant
	*		Desc:	A view to UNION ALL source system's claimant data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		08/12/2011		Neil Reilly		A view to UNION ALL source system's claimant data
	*       05/23/2012      Jeff Devine     Added tirs claimants
	*		06/06/2012		Jeff Devine		Added genius claimants
	*
	*		
	**********************************************************************************/

    SELECT   
        claimant_mapping_key ,
        external_key ,
        source_key ,
        legal_name ,
        claimant_code ,
        claimant_name ,
        NAIC_mapping_key ,
        hash_value ,
        'openbox' AS source_system
    FROM
        AW_STG.openbox_insight.stage_claimant  (NOLOCK)
    
    UNION ALL
    
    SELECT   
        claimant_mapping_key ,
        external_key ,
        source_key ,
        legal_name ,
        claimant_code ,
        claimant_name ,
        NAIC_mapping_key ,
        hash_value ,
        'tirs' AS source_system
    FROM
        AW_STG.tirs_insight.stage_claimant  (NOLOCK)
        
    UNION ALL
    
     SELECT   
        claimant_mapping_key ,
        external_key ,
        source_key ,
        legal_name ,
        claimant_code ,
        claimant_name ,
        NAIC_mapping_key ,
        hash_value ,
        'genius' AS source_system
    FROM
        AW_STG.[genius_insight].stage_claimant  (NOLOCK)



