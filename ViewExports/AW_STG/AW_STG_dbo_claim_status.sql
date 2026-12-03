
CREATE VIEW [dbo].[claim_status]
  AS
    /**********************************************************************************
	**		Name:	dbo.claim_status
	**		Desc:	A view to UNION ALL source system's claim_status data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's claim_status data
	**      05/23/2012      Jeff Devine     Added TIRS
	**      06/06/2012      Jeff Devine     Added Genius
	**
	**		
	**********************************************************************************/

    SELECT  
        claim_status_mapping_key ,
        external_key ,
        status_code ,
        status_name ,
        source_key ,
        hash_value
    FROM    
        openbox_insight.stage_claim_status (NOLOCK)
        
    UNION ALL
    
    SELECT  
        claim_status_mapping_key ,
        external_key ,
        status_code ,
        status_name ,
        source_key ,
        hash_value
    FROM    
        tirs_insight.stage_claim_status (NOLOCK)
    
    UNION ALL
    
    SELECT  
        claim_status_mapping_key ,
        external_key ,
        status_code ,
        status_name ,
        source_key ,
        hash_value
    FROM    
        [genius_insight].stage_claim_status (NOLOCK)
    


