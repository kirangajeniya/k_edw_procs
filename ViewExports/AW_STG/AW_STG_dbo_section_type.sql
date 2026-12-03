
CREATE VIEW [dbo].[section_type]
  AS
    /**********************************************************************************
	**		Name:	dbo.section_type
	**		Desc:	A view to UNION ALL source system's section types
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		30/08/2011		Simon Assender	A view to UNION ALL source system's section type
	**
	**		
	**********************************************************************************/

SELECT  section_type_mapping_key ,
            external_key ,
            section_type_code ,
            section_type_name ,
            source_key ,
            hash_value
    FROM    [genius_insight].stage_section_type (NOLOCK)
    


