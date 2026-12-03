
CREATE VIEW [openbox_insight].[stage_party]
AS
    /**********************************************************************************
	**		Name:	openbox.stage_parties
	**		Desc:	A view to union all source system's party data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's party data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(party_key, row_number() OVER ( ORDER BY row_key )) AS party_key ,
        external_key ,
        source_key ,
        party_reference ,
        party_name ,
        broker_code AS party_code, 
        party_to_be_known_as,
        broker_code ,
        broker_name ,
        DnB ,
        party_role_key ,
        main_party_role_key ,
        address_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                         ( party_reference
                                                           + party_name
                                                           + party_to_be_known_as
                                                           + broker_code
                                                           + broker_name + DnB ))),
                  3, 32) AS hash_value
FROM    ( SELECT    c.lContactKey AS external_key ,
                    c.lContactKey AS party_key ,
                    c.lContactKey AS row_key ,
                    s.source_key ,
                    c.sContactReference AS party_reference ,
                    c.sCompanyName AS party_name ,
                    c.sToBeKnownAs AS party_to_be_known_as ,
                    c.sBrokerCode AS broker_code ,
                    c.sBrokerPseudonym AS broker_name ,
        --c.lBrokerGroupKey ,
        --c.sBrokerCodeDisplay ,

        --c.lTypeOfReportingLayerKey ,
        --c.sRegion ,

        --c.lTypeOfNAICCodeKey ,
                    c.sDunnandBradstreetNumber AS DnB ,
                    pr.party_role_key ,
                    mpr.party_role_key AS main_party_role_key ,
                    lBillingAddressKey AS address_key
          FROM      AW_SRC.openbox_insight.contact c
                    INNER JOIN AW_SRC.openbox_insight.ContactRole cr ON c.lContactKey = cr.lContactKey
                    INNER JOIN INSIGHT.mapping.party_roles pr ON cr.lTypeOfRoleKey = pr.external_key
                    INNER JOIN INSIGHT.mapping.party_roles mpr ON c.lTypeofMainRoleKey = mpr.external_key
                    CROSS JOIN INSIGHT..sources s
                    LEFT JOIN INSIGHT.mapping.parties tt ON c.lContactKey = tt.external_key
                                                           AND tt.source_key = s.source_key
          WHERE     s.source_name = 'OPENBOX'
        ) source_data  
    


