
CREATE VIEW openbox_insight.[stage_claimant]
AS
    /**********************************************************************************
    *
	*		Name:	openbox_insight.stage_claimant
	*		Desc:	A view of all Lloyds' claimant info
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		08/12/2011		Neil Reilly		A view to union all source system's claimant data
	*		05/24/2012		Jeff Devine		Refactor
	*
	*		
	**********************************************************************************/
    
    SELECT  
		ISNULL(claimant_mapping_key, row_number() OVER ( ORDER BY row_key )) AS claimant_mapping_key ,
        external_key ,
        source_key ,
		legal_name ,
		claimant_code ,
		claimant_name ,
		NAIC_mapping_key ,
		SUBSTRING(master.dbo.fn_varbintohexstr(
			HashBytes('SHA1',( claimant_code + claimant_name + legal_name ))), 3, 32) AS hash_value
    FROM ( 
		SELECT
			ca.claimant_mapping_key,
			c.lContactKey as external_key,
			c.lContactKey as row_key,
			s.source_key ,
			CAST(c.lContactKey AS varchar(10)) AS claimant_code ,
			c.sCompanyName as claimant_name,
			c.sToBeKnownAs as legal_name,
			na.NAIC_mapping_key
		FROM      
			AW_SRC.openbox_insight.contact c
		CROSS JOIN 
			INSIGHT.dbo.sources s
		INNER JOIN 
			AW_SRC.openbox_insight.ContactRole cr 
				ON c.lContactKey = cr.lContactKey
		INNER JOIN 
			INSIGHT.mapping.party_roles pr 
				ON cr.lTypeOfRoleKey = pr.external_key
		LEFT JOIN
			INSIGHT.mapping.NAICs na
				ON na.NAIC_code = c.sNAICCode
				AND na.source_key = s.source_key
		LEFT JOIN
			INSIGHT.mapping.claimants ca
				ON ca.external_key = c.lContactKey
				AND ca.source_key = s.source_key
		WHERE     
			pr.party_role_name IN ( 'ASSURED / REINSURED' )
			AND s.source_name = 'OPENBOX'
	) source_data  



