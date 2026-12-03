
CREATE VIEW [dbo].[reserve_qualifier]
  AS
    /**********************************************************************************
	**		Name:	dbo.reserve_qualifier
	**		Desc:	A view to UNION ALL source system's party_role data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		14/01/2012		Simon Assender	A view to UNION ALL source system's reserve_qualifier data
	**
	**		
	**********************************************************************************/

SELECT reserve_qualifier_mapping_key ,
       external_key ,
       reserve_qualifier_code ,
       reserve_qualifier_name , 
       source_key ,
       hash_value ,
       'OPENBOX' AS source_system
    FROM    openbox_insight.stage_reserve_qualifier (NOLOCK)

