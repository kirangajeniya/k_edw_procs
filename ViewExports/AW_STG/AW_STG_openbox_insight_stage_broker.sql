
CREATE VIEW [openbox_insight].[stage_broker]
AS
    /**********************************************************************************
	**		Name:	openbox_insight.stage_broker
	**		Desc:	A view to union all source system's broker data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's broker data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(broker_mapping_key, row_number() OVER ( ORDER BY row_key )) AS broker_mapping_key ,
            external_key ,
            source_key ,
            broker_reference ,
            broker_code ,
            broker_name ,
            to_be_known_as ,
            DnB_number ,
            address_key ,
            AM_best_rating ,
            annual_revenue ,
            CIF_number ,
            fortune_500 ,
            capital ,
            NIF_number ,
            NAIC_code ,


            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( ISNULL(CAST(broker_reference AS VARCHAR(100)),
                                                              'NULL')
                                                              + ISNULL(CAST(broker_name AS VARCHAR(100)),
                                                              'NULL')
                                                              + ISNULL(CAST(to_be_known_as AS VARCHAR(100)),
                                                              'NULL')
                                                              + ISNULL(CAST(broker_code AS VARCHAR(100)),
                                                              'NULL')
                                                              + ISNULL(CAST(broker_name AS VARCHAR(100)),
                                                              'NULL')
                                                              + ISNULL(CAST(DnB_number AS VARCHAR(10)),
                                                              'NULL')
                                                              + ISNULL(CAST(address_key AS VARCHAR(10)),
                                                              'NULL')
                                                              + ISNULL(CAST(AM_best_rating AS VARCHAR(10)),
                                                              'NULL')
                                                              + ISNULL(CAST(annual_revenue AS VARCHAR(10)),
                                                              'NULL')
                                                              + ISNULL(CAST(CIF_number AS VARCHAR(10)),
                                                              'NULL')
                                                              --+ ISNULL(CAST(fortune_500 AS VARCHAR(10)),
                                                              --'NULL')
                                                              + ISNULL(CAST(capital AS VARCHAR(10)),
                                                              'NULL')
                                                              + ISNULL(CAST(NIF_number AS VARCHAR(10)),
                                                              'NULL')
                                                              + ISNULL(CAST(NAIC_code AS VARCHAR(10)),
                                                              'NULL') ))), 3,
                      32) AS hash_value
    FROM    ( SELECT    DISTINCT 
						c.lContactKey AS external_key ,
                        d.broker_mapping_key AS broker_mapping_key ,
                        c.lContactKey AS row_key ,
                        s.source_key ,
                        c.sContactReference AS broker_reference ,
                        c.sCompanyName AS broker_name ,
                        c.sToBeKnownAs AS to_be_known_as ,
                        --c.sBrokerPseudonym AS broker_name ,
                        c.lBrokerGroupKey AS broker_group_key ,
                        c.sBrokerCode AS broker_code , --broker_display_code ,
                        --c.lTypeOfReportingLayerKey ,
                        c.sRegion ,
                        --c.lTypeOfNAICCodeKey ,
                        c.sDunnandBradstreetNumber AS DnB_number ,
                        c.sAMBestRating AS AM_best_rating ,
                        c.sAnnualRevenue AS annual_revenue ,
                        c.sCIFNumber AS CIF_number ,
                        c.sFortune500 AS fortune_500 ,
                        c.sMarketCapital AS capital ,
                        c.sNIFNumber AS NIF_number ,
                        lBillingAddressKey AS address_key ,
                        pr.party_role_name ,
                        --n.sCode ,
                        n.sNAICCode AS NAIC_code--,
                        --n.lSubsectorKey ,
                        --n.lIndustryGroupKey ,
                        --n.lIndustryKey ,
                        --n.lUSIndustryKey
              FROM      AW_SRC.openbox_insight.contact c
                        INNER JOIN AW_SRC.openbox_insight.ContactRole cr ON c.lContactKey = cr.lContactKey
                        INNER JOIN INSIGHT.mapping.party_roles pr ON cr.lTypeOfRoleKey = pr.external_key
                        LEFT JOIN AW_SRC.openbox_insight.TypeOfNAICCode n ON c.lTypeOfNAICCodeKey = n.lTypeOfNAICCodeKey
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.brokers d ON c.lContactKey = d.external_key
                                                              AND d.source_key = s.source_key
              WHERE     pr.party_role_name IN ( 'MASTER BROKER', 'BROKER' )
                        AND s.source_name = 'OPENBOX'
            ) source_data  
    

