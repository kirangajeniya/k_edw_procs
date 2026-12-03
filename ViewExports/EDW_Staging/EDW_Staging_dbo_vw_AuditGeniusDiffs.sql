

CREATE VIEW [dbo].[vw_AuditGeniusDiffs] AS 

	    WITH    edw
              AS ( SELECT   EdwPremium = SUM(PREMIUMUSD) ,
                            EdwCededPremium = SUM(CEDEDPREMIUMUSD) ,
                            EdwBrokerage = SUM(BROKERAGEUSD) ,
                            EdwCededBrokerage = SUM(CEDED_BROKERAGE_USD) ,
                            EdwCommission = SUM(COMMISSIONUSD) ,
                            EdwCededCommission = SUM(CEDING_COMMISSION_USD) ,
                            PLCY_CD AS PolicyCode ,
                            MP.PLCY_NBR AS PolicyNumber ,
                            MP.BRANCH_CD
                   FROM     EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS
                            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON RS.DIRECT_MSTR_PLCY_OID = MP.BE_ID
                            INNER JOIN EDW_PREPROD.dbo.MAP_TIME mta ON mta.BE_ID = RS.ENTRY_DATE_DAY__OID
                   WHERE    LEFT(DIRECT_MSTR_PLCY_OID, 1) NOT IN ( 'D', 'L' )
                   GROUP BY PLCY_CD ,
                            MP.PLCY_NBR ,
                            MP.BRANCH_CD
                   HAVING   SUM(PREMIUMUSD) <> 0
                 ),
            gns
              AS (
                                             
        SELECT  GnsPremium = ISNULL(SUM(CASE WHEN E3E4CD = 0
                                                    AND (ICRUREP.IAPRFG = 'Y' OR ICRUREP.IAAMCD IN ('FSL','TRR'))
                                               THEN E3E3A2
                                               ELSE 0
                                          END), 0) ,
                                                                                       
                            GnsCededPremium = SUM(CASE WHEN E3E4CD <> 0
                                                            AND ICRUREP.IAPRFG = 'Y'
                                                       THEN E3E3A2
                                                       ELSE 0
                                                  END) ,
                            GnsBrokerage = SUM(CASE WHEN E3E4CD = 0
                                                         AND IAAMCD IN ( 'BRK',
                                                              'NCB', 'PRG',
                                                              'MGT' )
                                                    THEN E3E3A2
                                                    ELSE 0
                                               END) ,
                            GnsCededBrokerage = SUM(CASE WHEN E3E4CD <> 0
                                                              AND IAAMCD IN (
                                                              'BRK', 'NCB',
                                                              'PRG', 'MGT' )
                                                         THEN E3E3A2
                                                         ELSE 0
                                                    END) ,
                            GnsCommission = SUM(CASE WHEN E3E4CD = 0
                                                          AND IAAMCD IN (
                                                          'COM', 'LIO', 'LIN' )
                                                     THEN E3E3A2
                                                     ELSE 0
                                                END) ,
                            GnsCededCommission = SUM(CASE WHEN E3E4CD <> 0
                                                              AND IAAMCD = 'CED'
                                                          THEN E3E3A2
                                                          ELSE 0
                                                     END) ,
                            E0MANU + E0MASE COLLATE Latin1_General_CI_AI AS PolicyCode ,
                            MAPORF AS PolicyNumber ,
                            zuma.MAMABN AS Branch
                   FROM     SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1
                            INNER JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0
                            INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ZSE2 ON ZSE0.E0E0CD = ZSE2.E2E0CD ON ZSE1.E1E0CD = ZSE0.E0E0CD
                            RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP
                            RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 ON ICRUREP.IAAMCD = ZSE3.E3AMCD ON ZSE2.E2E2CD = ZSE3.E3E2CD
                                                              AND ZSE2.E2E0CD = ZSE3.E3E0CD
                            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4 ON ZSE3.E3E4CD = ZSE4.E4E4CD
                                                              AND ZSE3.E3E2CD = ZSE4.E4E2CD
                                                              AND ZSE3.E3E0CD = ZSE4.E4E0CD
                            INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON E0MANU = zuma.MAMANU
                                                              AND ZSE0.E0MASE = MAMASE
                   WHERE    ZSE3.E3E3F1 <> N'2'
                   GROUP BY E0MANU + E0MASE COLLATE Latin1_General_CI_AI ,
                            MAPORF ,
                            zuma.MAMABN
                   HAVING ISNULL(SUM(CASE WHEN E3E4CD = 0
                                                    AND (ICRUREP.IAPRFG = 'Y' OR ICRUREP.IAAMCD IN ('FSL','TRR'))
                                               THEN E3E3A2
                                               ELSE 0
                                          END), 0) <> 0
                 )
        SELECT  gns.PolicyNumber GeniusPolicyNumber ,
                gns.PolicyCode GeniusPolicyCode ,
                gns.Branch GeniusBranch ,
                edw.PolicyNumber ,
                edw.PolicyCode ,
                edw.BRANCH_CD EDWBranch ,
                gns.GnsPremium AS GnsPremium ,
                edw.EdwPremium AS EdwPremium ,
                CASE WHEN edw.EdwPremium IS NULL THEN 0
                     ELSE edw.EdwPremium
                END - gns.GnsPremium AS DiffPremium

			--, gns.GnsCededPremium
			--, edw.EdwCededPremium
			--, gns.GnsCededPremium - edw.EdwCededPremium AS DiffCededPremium
                ,
                gns.GnsBrokerage ,
                edw.EdwBrokerage ,
                CASE WHEN edw.EdwBrokerage IS NULL THEN 0
                     ELSE edw.EdwBrokerage
                END - gns.GnsBrokerage AS DiffBrokerage

			--, gns.GnsCededBrokerage
			--, edw.EdwCededBrokerage
			--, gns.GnsCededBrokerage - edw.EdwCededBrokerage AS DiffCededBrokerage
                ,
                gns.GnsCommission ,
                edw.EdwCommission ,
                CASE WHEN edw.EdwCommission IS NULL THEN 0
                     ELSE edw.EdwCommission
                END - gns.GnsCommission AS DiffCommission
        FROM    edw
                RIGHT OUTER JOIN gns ON gns.PolicyCode = edw.PolicyCode
        WHERE   ( gns.GnsPremium <> edw.EdwPremium )
                OR ( gns.GnsBrokerage <> edw.EdwBrokerage )
                OR ( gns.GnsCommission <> edw.EdwCommission )
                OR ( gns.PolicyCode IS NULL )
                OR ( edw.PolicyCode IS NULL )

