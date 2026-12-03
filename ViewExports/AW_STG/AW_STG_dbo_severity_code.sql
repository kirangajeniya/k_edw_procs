
CREATE VIEW [dbo].[severity_code]
  AS
    /**********************************************************************************
	**		Name:	dbo.severity_code
	**		Desc:	A view to UNION ALL source system's party_role data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		14/01/2012		Simon Assender	A view to UNION ALL source system's severity_code data
	**
	**		
	**********************************************************************************/

SELECT severity_code_mapping_key ,
       external_key ,
       severity_code ,
       severity_code_name , 
       source_key ,
       hash_value ,
       'OPENBOX' AS source_system
    FROM    openbox_insight.stage_severity_code (NOLOCK)

