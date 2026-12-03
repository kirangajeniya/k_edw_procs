
CREATE VIEW [dbo].[section_status]
  AS
    /**********************************************************************************
	**		Name:	dbo.section_status
	**		Desc:	A view to UNION ALL source system's section_status data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's section_status data
	**		08/16/2012		Simon Assender	Added genius
	**		
	**********************************************************************************/

SELECT  section_status_mapping_key ,
            external_key ,
            section_status_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_section_status (NOLOCK)

UNION ALL 

SELECT  section_status_mapping_key ,
            external_key ,
            section_status_name ,
            source_key ,
            hash_value
    FROM    [genius_insight].stage_section_status (NOLOCK)
    


