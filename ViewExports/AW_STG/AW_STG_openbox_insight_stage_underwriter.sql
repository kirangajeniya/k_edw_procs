
CREATE VIEW openbox_insight.stage_underwriter
AS
    /**********************************************************************************
	**		Name:	openbox_insight.stage_underwriter
	**		Desc:	A view to union all source system's underwriter data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's underwriter data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(underwriter_mapping_key, row_number() OVER ( ORDER BY row_key )) AS underwriter_mapping_key ,
                external_key ,
                source_key ,
                underwriter_name ,
                underwriter_first_name ,
                underwriter_last_name ,
                to_be_known_as ,
                underwriter_code ,
                address_key ,
                SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                              ( underwriter_name
                                                              + ISNULL(underwriter_first_name,'NULL')
                                                              + ISNULL(underwriter_last_name,'NULL')
                                                              + to_be_known_as
                                                              + ISNULL(underwriter_code,'NULL') ))),
                          3, 32) AS hash_value
        FROM    ( SELECT    c.lContactKey AS external_key ,
                            d.underwriter_mapping_key AS underwriter_mapping_key ,
                            c.lContactKey AS row_key ,
                            s.source_key ,
                            c.sContactReference AS underwriter_name ,
                            c.sForename AS underwriter_first_name ,
                            c.sSurname AS underwriter_last_name ,
                            c.sToBeKnownAs AS to_be_known_as ,
                            c.sBrokerCode AS underwriter_code ,
                            lBillingAddressKey AS address_key
                  FROM      AW_SRC.openbox_insight.contact c
                            INNER JOIN AW_SRC.openbox_insight.ContactRole cr ON c.lContactKey = cr.lContactKey
                            INNER JOIN INSIGHT.mapping.party_roles pr ON cr.lTypeOfRoleKey = pr.external_key
                            INNER JOIN INSIGHT.mapping.party_roles mpr ON c.lTypeofMainRoleKey = mpr.external_key
                            CROSS JOIN INSIGHT..sources s
                            LEFT JOIN INSIGHT.mapping.underwriters d ON c.lContactKey = d.external_key
                                                              AND d.source_key = s.source_key
                  WHERE     s.source_name = 'OPENBOX'
                            AND pr.party_role_name = 'UNDERWRITER'
							AND c.sBrokerCode IS NOT NULL 
                ) source_data  
    


