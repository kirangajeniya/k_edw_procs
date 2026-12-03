
CREATE VIEW [dbo].[department]
  AS
    /**********************************************************************************
	**		Name:	dbo.department
	**		Desc:	A view to UNION ALL source system's line of business data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's line of business data
	**		09/08/2012		Simon Assender		Added Genius
	**		
	**********************************************************************************/

SELECT  department_mapping_key ,
            external_key ,
            department_code ,
            department_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_department (NOLOCK)
    
 UNION ALL 
 
 SELECT  department_mapping_key ,
            external_key ,
            department_code ,
            department_name ,
            source_key ,
            hash_value
    FROM    [genius_insight].stage_department (NOLOCK)

UNION ALL 

SELECT  department_mapping_key ,
            external_key ,
            department_code ,
            department_name ,
            source_key ,
            hash_value
    FROM    tirs_insight.stage_department (NOLOCK)



