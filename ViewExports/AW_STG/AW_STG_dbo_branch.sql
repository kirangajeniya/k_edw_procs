
CREATE VIEW [dbo].[branch] AS

    /**********************************************************************************
	**		Name:	dbo.branch
	**		Desc:	A view to UNION ALL source system's branch data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's branch data
	**      07/12/2012      Jeff Devine     Added TIRS & Genius
	**		16/08/2012		Simon Assender	Corrected view names
	**		
	**********************************************************************************/

    SELECT  
        branch_mapping_key ,
        external_key ,
        branch_code ,
        branch_name ,
        source_key ,
        hash_value
    FROM    
        openbox_insight.stage_branch (NOLOCK)
    
    UNION ALL
    
    SELECT  
        branch_mapping_key ,
        external_key ,
        branch_code ,
        branch_name ,
        source_key ,
        hash_value
    FROM    
        tirs_insight.stage_branch (NOLOCK)
        
    UNION ALL
    
    SELECT  
        branch_mapping_key ,
        external_key ,
        branch_code ,
        branch_name ,
        source_key ,
        hash_value
    FROM    
        [genius_insight].stage_branch (NOLOCK)
    


