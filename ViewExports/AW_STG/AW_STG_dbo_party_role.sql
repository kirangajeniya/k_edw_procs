
CREATE VIEW [dbo].[party_role]
  AS
    /**********************************************************************************
	**		Name:	dbo.party_role
	**		Desc:	A view to UNION ALL source system's party_role data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's party_role data
	**
	**		
	**********************************************************************************/

SELECT  party_role_key ,
            external_key ,
            party_role_code ,
            party_role_name ,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_party_role (NOLOCK)
    


