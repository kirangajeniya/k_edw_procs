
CREATE VIEW [dbo].[party]
  AS
    /**********************************************************************************
	**		Name:	dbo.party
	**		Desc:	A view to UNION ALL source system's party data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's party data
	**
	**		
	**********************************************************************************/

SELECT  party_key ,
            external_key ,
            party_reference,
            party_code,
            party_name,
            party_to_be_known_as, 
            broker_code,
            broker_name,
            DnB,
            party_role_key,
            main_party_role_key,
            address_key,
            source_key ,
            hash_value
    FROM    openbox_insight.stage_party (NOLOCK)
    


