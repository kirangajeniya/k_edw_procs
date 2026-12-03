
CREATE VIEW [openbox_insight].[stage_payee]
AS
    SELECT  ISNULL(payee_mapping_key, row_number() OVER ( ORDER BY row_key )) AS payee_mapping_key ,
            external_key ,
            source_key ,
            payee_reference ,
            payee_code ,
            payee_name ,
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
                                                             ( ISNULL(CAST(payee_reference AS VARCHAR(100)),
                                                              'NULL')
                                                              + ISNULL(CAST(payee_name AS VARCHAR(100)),
                                                              'NULL')
                                                              + ISNULL(CAST(to_be_known_as AS VARCHAR(100)),
                                                              'NULL')
                                                              + ISNULL(CAST(payee_code AS VARCHAR(100)),
                                                              'NULL')
                                                              + ISNULL(CAST(payee_name AS VARCHAR(100)),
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
                        d.payee_mapping_key AS payee_mapping_key ,
                        c.lContactKey AS row_key ,
                        s.source_key ,
                        c.sContactReference AS payee_reference ,
                        c.sCompanyName AS payee_name ,
                        c.sToBeKnownAs AS to_be_known_as ,
                        --c.spayeePseudonym AS payee_name ,
                        c.lBrokerGroupKey AS payee_group_key ,
                        c.sBrokerCode AS payee_code , --payee_display_code ,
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
                        LEFT JOIN INSIGHT.mapping.payees d ON c.lContactKey = d.external_key
                                                              AND d.source_key = s.source_key
              WHERE     pr.party_role_name IN ( 'MASTER broker', 'Broker' )
                        AND s.source_name = 'OPENBOX'
            ) source_data  
    

