

CREATE VIEW [dbo].[vw_DIS_SG_008]
AS
    SELECT 

/*
Agent Code	Agent Name	Policy	Prvpol	Insured 	Pol Type	Country Desc	Class	Commencement Date  	Expiry Date	Status	Specialty Business	New/Renewal	Reverse Flow / Non R/F 	GWP	Direct/RI Code	NWP	Trndat	Acc Handler

*/          LTRIM(RTRIM(zuma.MABRNC)) COLLATE Latin1_General_CI_AI AgentCode ,
            LTRIM(RTRIM(znna_broker.NANANM)) AgentName ,
            LTRIM(RTRIM(zuma.MAPORF)) COLLATE Latin1_General_CI_AI Policy ,
            CASE WHEN zuma.MAMAI1 = '1'
                 THEN CASE WHEN zuma.MAMA3V = 'Y'
                           THEN LEFT(zuma.MAPORF, CHARINDEX('/', zuma.MAPORF))
                                + REPLICATE('0',
                                            3
                                            - LEN(CONVERT(VARCHAR(3), CONVERT(INT, RIGHT(RTRIM(zuma.MAPORF),
                                                              3)) - 1)))
                                + CONVERT(VARCHAR(3), CONVERT(INT, RIGHT(RTRIM(zuma.MAPORF),
                                                              3)) - 1)
                           ELSE ''
                      END
                 ELSE ''
            END Prvpol ,
            LTRIM(RTRIM(znna_insured.NANANM)) Insured ,
            ISNULL(c2.C2C2DS, c1.C1C1DS) PolType ,
            ISNULL(aa.AAAADS, insuredcountry.AAAADS) Country ,
            c1.C1C1DS Class ,
            CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(zuma.MAICDT)) InceptionDate ,
            CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(zuma.MAEKDT)) ExpiryDate ,
            zuma.MASSCD Status ,
            zhrt.RTSSDS StatusDesc ,
            'Y' SpecialtyBusiness ,
            CASE WHEN zuma.MAMA3V = 'Y' THEN 'Renewal'
                 ELSE 'New'
            END NewRenewal ,
            'Non-RF' ReverseFlow ,
            CASE WHEN zuma.MAMA1V = 'D' THEN 'Yes'
                 ELSE 'No'
            END DirectAssumed ,
            CASE WHEN zuma.MAMAI1 = '1' THEN 'Policy'
                 ELSE 'Quote'
            END PolicyRecordType ,
            ISNULL(trx.GNS_Premium, 0) GWP ,
            ISNULL(trx.GNS_net, 0) NWP ,
            ISNULL(trx.Transdate,
                   CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(MADTLU))) Transdate ,
            ISNULL(trx.Entrydate,
                   CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(MADTLU))) Entrydate ,
            ISNULL(zasr.SRUSER, '-9999') AS AccHandler_Code ,
            ISNULL(zasr.SRNAME, 'Uncoded') AS AccHandler ,
		--trx.GeniusCurrency,
            ISNULL(moc.ORIG_CURR_CD, 'N/A') OriginalCurrencyCode ,
            ISNULL(CONVERT(VARCHAR(4), 2000
                   + CONVERT(INT, SUBSTRING(trx.AccountingPeriod, 2, 2)))
                   + '/' + RIGHT(trx.AccountingPeriod, 2), 'N/A') AccountingPeriod ,
            lgc.ExchangeRate ExchangeRateToUSD ,
            CASE WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'SGD' THEN 1
                 WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'USD'
                 THEN 1 / lgc_sgd.ExchangeRate
                 WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'N/A' THEN 0
                 ELSE ( lgc.ExchangeRate ) * ( 1 / lgc_sgd.ExchangeRate )
            END ExchangeRateToSGD ,
            CASE WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'SGD'
                 THEN ISNULL(trx.GNS_Premium, 0)
                 WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'USD'
                 THEN ISNULL(trx.GNS_Premium, 0) * ( 1 / lgc_sgd.ExchangeRate )
                 WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'N/A' THEN 0
                 ELSE ISNULL(trx.GNS_Premium, 0) * ( lgc.ExchangeRate ) * ( 1
                                                              / lgc_sgd.ExchangeRate )
            END GWP_ConvertedtoSGD ,
            CASE WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'SGD'
                 THEN ISNULL(trx.GNS_net, 0)
                 WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'USD'
                 THEN ISNULL(trx.GNS_net, 0) * ( 1 / lgc_sgd.ExchangeRate )
                 WHEN ISNULL(moc.ORIG_CURR_CD, 'N/A') = 'N/A' THEN 0
                 ELSE ISNULL(trx.GNS_net, 0) * ( lgc.ExchangeRate ) * ( 1
                                                              / lgc_sgd.ExchangeRate )
            END NWP_ConvertedtoSGD ,
            zasr_uw.DPDPDS UWName ,
            ISNULL(znna_bco.NANANM, 'Uncoded') AS BrokerContact ,
            CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(zuma.MAMAWD)) WrittenDate ,
            datefs.date_first_seen AS datefirstseen
            --cprm.CEDEDPREMIUM CededPremium
    FROM    SRC_GENIUS_DB.rt.ZUMADF00_Master zuma
            LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings bbn ON bbn.Branch = MAMABN
            LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZUSFDF00_SectionDetail zusf ON zuma.MAMANU = zusf.SFMANU
                                                              AND zuma.MAMASE = zusf.SFMASE
                                                              AND SFSFMT <> 'POL'
            LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZNNADF00_Name znna_broker ON znna_broker.NANACD = zuma.MABRNC
            LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZNNADF00_Name znna_insured ON znna_insured.NANACD = zuma.MAPNSN
            LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZNNZDF00_NametoAddress znnz ON znnz.NZNACD = znna_insured.NANACD
            LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZNAQDF00_AddressHeader znaq ON znaq.AQADCD = znnz.NZADCD
            LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZHRTDF00_MasterStatus zhrt ON zhrt.RTSSCD = zuma.MASSCD
            LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZHAADF00_Area aa ON aa.AAAACD = zusf.SFA2CD
            LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZHAADF00_Area insuredcountry ON insuredcountry.AAAACD = znaq.AQA2CD
            LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZHC1DF00_Class1 c1 ON c1.C1C1CD = zusf.SFC1CD
            LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZHC2DF00_Class2 c2 ON c2.C2C2CD = zusf.SFC2CD
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZASRDF00_User zasr ON zasr.SRUSER = zuma.MAMALU
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHDPDF00_Department zasr_uw ON zasr_uw.DPDPCD = zuma.MADPCD
            LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZUNIDF00_NameInvolvement zuni_bco ON zuni_bco.NIMANU = zuma.MAMANU
                                                              AND zuni_bco.NIMASE = MAMASE
                                                              AND zuni_bco.NINUCD = 'BCO'
            LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZNNADF00_Name znna_bco ON znna_bco.NANACD = zuni_bco.NINACD
            LEFT OUTER JOIN ( 
		--------------------------	
                              SELECT DISTINCT
                                        MAPORF ,
                                        MAMABN ,
                                        E0MABN ,
                                        --ZSE2.E2RKRS ,
                                        ZSE0.E0MANU + ZSE0.E0MASE PolicyCode ,
                                        E0OGCU COLLATE Latin1_General_CI_AI GeniusCurrency ,
                                        CONVERT(VARCHAR(5), LTRIM(RTRIM(E0FCRP))) AccountingPeriod ,
                                        CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E0FGTD)) Transdate ,
                                        CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E0DJD1)) Entrydate ,
                                        SUM(E3E3A1) TransactionAmount ,
                                        GNS_Premium = SUM(CASE
                                                              WHEN E3E4CD = 0
                                                              AND ICRUREP.IAPRFG = 'Y'
                                                              THEN E3E3A1
                                                              ELSE 0
                                                          END) ,
                                        GNS_Acq = SUM(CASE WHEN E3E4CD = 0
                                                              AND IAAMCD IN (
                                                              'BRK', 'NCB',
                                                              'PRG', 'MGT',
                                                              'COM', 'LIO',
                                                              'LIN' )
                                                           THEN E3E3A1
                                                           ELSE 0
                                                      END) ,
                                        GNS_net = SUM(CASE WHEN E3E4CD = 0
                                                              AND ICRUREP.IAPRFG = 'Y'
                                                           THEN E3E3A1
                                                           ELSE 0
                                                      END)
                                        + SUM(CASE WHEN E3E4CD = 0
                                                        AND IAAMCD IN ( 'BRK',
                                                              'NCB', 'PRG',
                                                              'MGT', 'COM',
                                                              'LIO', 'LIN' )
                                                   THEN E3E3A1
                                                   ELSE 0
                                              END)
                              FROM      SRC_GENIUS_DB.rt.ZSE1DF00_StatisticsHeaderAC ZSE1
                                        INNER JOIN SRC_GENIUS_DB.rt.ZSE0DF00_StatisticsHeader ZSE0
                                        INNER JOIN SRC_GENIUS_DB.rt.ZSE2DF00_StatisticsSection ZSE2 ON ZSE0.E0E0CD = ZSE2.E2E0CD ON ZSE1.E1E0CD = ZSE0.E0E0CD
                                        RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP
                                        RIGHT OUTER JOIN SRC_GENIUS_DB.rt.ZSE3DF00_StatisticsAmount ZSE3 ON ICRUREP.IAAMCD = ZSE3.E3AMCD ON ZSE2.E2E2CD = ZSE3.E3E2CD
                                                              AND ZSE2.E2E0CD = ZSE3.E3E0CD
                                        --LEFT OUTER JOIN SRC_GENIUS_DB.rt.ZSE4DF00_StatisticsRI ZSE4 ON ZSE3.E3E4CD = ZSE4.E4E4CD
                                        --                      AND ZSE3.E3E2CD = ZSE4.E4E2CD
                                        --                      AND ZSE3.E3E0CD = ZSE4.E4E0CD
                                        INNER JOIN SRC_GENIUS_DB.rt.ZUMADF00_Master ON E0MANU = MAMANU
                                                              AND ZSE0.E0MASE = MAMASE
                              WHERE     ZSE3.E3E3F1 <> N'2'
                                        AND E0MABN = 'singast'
                              GROUP BY  MAPORF ,
                                        MAMABN ,
                                        E0MABN ,
                                        --ZSE2.E2RKRS ,
                                        ZSE0.E0MANU + ZSE0.E0MASE ,
                                        E0OGCU COLLATE Latin1_General_CI_AI ,
                                        CONVERT(VARCHAR(5), LTRIM(RTRIM(E0FCRP))) ,
                                        CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E0FGTD)) ,
                                        CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E0DJD1))
				---------------------------------------------------------------
                            ) trx ON trx.PolicyCode = zuma.MAMANU
                                     + zuma.MAMASE
                                     --AND trx.E2RKRS = zusf.SFRKRS
            LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY moc ON moc.OLD_ORIG_CURR_CD = trx.GeniusCurrency
            LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES lgc ON lgc.ISOCode = moc.ORIG_CURR_CD
                                                              AND lgc.JoinMonth = CONVERT(VARCHAR(4), 2000
                                                              + CONVERT(INT, SUBSTRING(trx.AccountingPeriod,
                                                              2, 2))) + '/'
                                                              + RIGHT(trx.AccountingPeriod,
                                                              2)
            LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES lgc_sgd ON lgc_sgd.ISOCode = 'SGD'
                                                              AND lgc_sgd.JoinMonth = CONVERT(VARCHAR(4), 2000
                                                              + CONVERT(INT, SUBSTRING(trx.AccountingPeriod,
                                                              2, 2))) + '/'
                                                              + RIGHT(trx.AccountingPeriod,
                                                              2)
            LEFT OUTER JOIN ( SELECT    LTRIM(RTRIM(m.MAPORF)) AS PolicyNumber ,
                                        MIN(CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(el.ELDTSE))) AS date_first_seen
                              FROM      SRC_GENIUS_DB.dbo.ZUELDF00_EndorsementLog el
                                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master m ON el.ELMANU = m.MAMANU
                                                              AND el.ELMASE = m.MAMASE
                              WHERE     LTRIM(RTRIM(el.ELEDNO)) = '000'
                                        AND CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(el.ELDTSE)) <> '01/01/1900'
                              GROUP BY  LTRIM(RTRIM(m.MAPORF))
                            ) datefs ON LTRIM(RTRIM(zuma.MAPORF)) = datefs.PolicyNumber
    WHERE   zuma.MAMABN = 'singast';




