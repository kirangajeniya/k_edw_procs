
CREATE VIEW [dbo].[loss_cause]
  AS
    /**********************************************************************************
    *
	*		Name:	dbo.nature
	*		Desc:	A view to UNION ALL source system's loss cause data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*       05/25/2012      Jeff Devine     Inital Version
	*		06/15/2012		Jeff Devine		Renamed to align for all systems and added Genius
	*
	*		
	**********************************************************************************/

	SELECT  
        loss_cause_mapping_key ,
        external_key ,
        loss_cause_code ,
        loss_cause_name ,
        source_key ,
        hash_value
    FROM    
        [genius_insight].stage_loss_cause (NOLOCK)
    
	UNION ALL

    SELECT  
        loss_cause_mapping_key ,
        external_key ,
        loss_cause_code ,
        loss_cause_name ,
        source_key ,
        hash_value
    FROM    
        tirs_insight.stage_loss_cause (NOLOCK)
    


