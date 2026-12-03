
CREATE VIEW [dbo].[line_of_business]
  AS
    /**********************************************************************************
	**		Name:	dbo.line_of_business
	**		Desc:	A view to UNION ALL source system's line of business data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's line of business data
	**      07/20/2012      Jeff Devine     Added TIRS
	**		10/08/2012		Simon Assender	Added Genius
	**		
	**********************************************************************************/

    SELECT  line_of_business_mapping_key ,
            external_key ,
            line_of_business_code ,
            line_of_business_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_line_of_business (NOLOCK)
    
    UNION ALL
    
    SELECT  line_of_business_mapping_key ,
            external_key ,
            line_of_business_code ,
            line_of_business_name ,
            source_key ,
            hash_value
    FROM    tirs_insight.stage_line_of_business (NOLOCK)
   
    UNION ALL
    
    SELECT  line_of_business_mapping_key ,
            external_key ,
            line_of_business_code ,
            line_of_business_name ,
            source_key ,
            hash_value
    FROM    [genius_insight].stage_line_of_business (NOLOCK)
  
    


