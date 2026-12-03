
CREATE  VIEW openbox_insight.[stage_assured]
AS
    /**********************************************************************************
	**		Name:	openbox_insight.stage_assured
	**		Desc:	A view to union all source system's assured data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's assured data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(assured_mapping_key, row_number() OVER ( ORDER BY row_key )) AS assured_mapping_key ,
            external_key ,
            source_key ,
            legal_name ,
            assured_code ,
            assured_name ,
            assured_reference ,
            to_be_known_as ,
            DnB_number ,
            address_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( assured_reference
                                                              + assured_name
                                                              + to_be_known_as
                                                              + assured_code
                                                              + assured_name
                                                              + ISNULL(CAST(DnB_number AS VARCHAR(10)),
                                                              'NULL')
                                                              + ISNULL(CAST(address_key AS VARCHAR(10)),
                                                              'NULL') ))), 3,
                      32) AS hash_value
    FROM    ( SELECT    c.lContactKey AS external_key ,
                        d.assured_mapping_key AS assured_mapping_key ,
                        c.lContactKey AS row_key ,
                        'find this' AS legal_name ,
                        s.source_key ,
                        c.sContactReference AS assured_reference ,
                        c.sCompanyName AS assured_name ,
                        c.sToBeKnownAs AS to_be_known_as ,
                        CAST(c.lContactKey AS varchar(10)) AS assured_code ,
                        c.sRegion ,
                        c.sDunnandBradstreetNumber AS DnB_number ,
                        lBillingAddressKey AS address_key
              FROM      AW_SRC.openbox_insight.contact c
                        INNER JOIN AW_SRC.openbox_insight.ContactRole cr ON c.lContactKey = cr.lContactKey
                        INNER JOIN INSIGHT.mapping.party_roles pr ON cr.lTypeOfRoleKey = pr.external_key
                        LEFT JOIN AW_SRC.openbox_insight.TypeOfNAICCode n ON c.lTypeOfNAICCodeKey = n.lTypeOfNAICCodeKey
                        CROSS JOIN (SELECT top 1 source_key FROM INSIGHT.dbo.sources WHERE source_name = 'OPENBOX') AS s
                        LEFT JOIN INSIGHT.mapping.assureds d ON c.lContactKey = d.external_key
                                                              AND d.source_key = s.source_key
              WHERE     pr.party_role_name IN ( 'ASSURED / REINSURED' )
                        
            ) source_data  
    


