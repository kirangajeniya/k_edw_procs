
CREATE VIEW [dbo].[coverage_type]
  AS
    /**********************************************************************************
	**		Name:	dbo.coverage_type
	**		Desc:	A view to UNION ALL source system's line of business data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's line of business data
	**		09/08/2012		Simon Assender		Added Genius
	**		
	**********************************************************************************/

SELECT  coverage_type_mapping_key ,
            external_key ,
            coverage_type_code ,
            coverage_type_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_coverage_type (NOLOCK)
    
UNION ALL 

SELECT  coverage_type_mapping_key ,
            external_key ,
            coverage_type_code ,
            coverage_type_name ,
            source_key ,
            hash_value
    FROM    [genius_insight].stage_coverage_type (NOLOCK)    
    



