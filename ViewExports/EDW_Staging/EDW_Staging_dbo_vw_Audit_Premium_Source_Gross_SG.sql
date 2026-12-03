
CREATE VIEW [dbo].vw_Audit_Premium_Source_Gross_SG
AS
    WITH    CLM_STATUS
              AS ( SELECT   claim ,
                            clstat ,
                            entdat ,
                            entid ,
                            enttim ,
                            stcaus ,
                            stdat ,
                            policy ,
                            rencnt ,
                            c_entdat
                   FROM     ( SELECT    cl.claim ,
                                        cl.clstat ,
                                        cl.entdat ,
                                        cl.entid ,
                                        cl.enttim ,
                                        cl.stcaus ,
                                        cl.stdat ,
                                        c.policy ,
                                        c.rencnt ,
                                        c.entdat AS c_entdat ,
                                        CAST(CONVERT(VARCHAR(10), stdat, 120)
                                        + ' ' + CAST(cl.enttim AS VARCHAR(20)) AS DATETIME) AS timedate ,
                                        RANK() OVER ( PARTITION BY cl.claim ORDER BY CAST(CONVERT(VARCHAR(10), stdat, 120)
                                                      + ' '
                                                      + CAST(cl.enttim AS VARCHAR(20)) AS DATETIME) DESC ) AS RNK
                              FROM      AW_SRC.premium_singapore.Clm102 cl
                                        INNER JOIN AW_SRC.premium_singapore.clm100 c ON c.claim = cl.claim
                            ) A
                   WHERE    A.RNK = 1
                            AND ( A.clstat IN ( 'O', 'R' )
                                  OR A.c_entdat >= '2015-04-01'
                                )
                 ),
            PostAcquisition_Policies_SG
              AS ( SELECT   DISTINCT
                            p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) AS Policycode
                   FROM     AW_SRC.premium_singapore.uwm100 p
                            LEFT JOIN CLM_STATUS C ON p.policy = C.policy
                                                      AND p.rencnt = C.rencnt
                   WHERE    p.branch = 'SB'
                            AND ( p.releas = 1
                                  OR ( p.releas = 0
                                       AND p.endcnt = 0
                                     )
                                )
                            AND --post acquisition--
                            ( EDW_Staging.dbo.IsNullOrBlank(p.comdat, p.trndat) >= '2015-04-01'
                              OR p.trndat >= '2015-04-01'
                              OR p.expdat >= '2015-04-01'
                              OR C.policy IS NOT NULL
                            )
                 ),
            AW_SRC_Data
              AS ( SELECT   SUM(CASE WHEN p.dir_ri = 1
                                     THEN p.prem_t + p.com2_t
                                     ELSE p.prem_t
                                END) AS Premium_Orig ,
                            SUM(CASE WHEN p.dir_ri = 1 THEN p.com3_t + com4_t
                                     ELSE p.com2_t + p.com3_t + com4_t
                                END) AS Commission_Orig ,
                            SUM(p.com1_t) AS Brokerage_Orig ,
                            SUM(( CASE WHEN p.dir_ri = 1
                                       THEN p.prem_t + p.com2_t
                                       ELSE p.prem_t
                                  END )
                                * ( CASE WHEN p.curbil IN ( 'SGD', 'USD' )
                                         THEN 1
                                         ELSE p.curate
                                    END )
                                * ( CASE WHEN p.curbil = 'USD' THEN 1
                                         ELSE cy.ExchangeRate
                                    END )) AS Premium_USD ,
                            SUM(( CASE WHEN p.dir_ri = 1
                                       THEN p.com3_t + com4_t
                                       ELSE p.com2_t + p.com3_t + com4_t
                                  END )
                                * ( CASE WHEN p.curbil IN ( 'SGD', 'USD' )
                                         THEN 1
                                         ELSE p.curate
                                    END )
                                * ( CASE WHEN p.curbil = 'USD' THEN 1
                                         ELSE cy.ExchangeRate
                                    END )) AS Commission_USD ,
                            SUM(( p.com1_t )
                                * ( CASE WHEN p.curbil IN ( 'SGD', 'USD' )
                                         THEN 1
                                         ELSE p.curate
                                    END )
                                * ( CASE WHEN p.curbil = 'USD' THEN 1
                                         ELSE cy.ExchangeRate
                                    END )) AS Brokerage_USD ,
                            5 AS source_key
                   FROM     AW_SRC.premium_singapore.uwm100 p
                            LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy ON REPLACE(LEFT(ISNULL(p.trndat,
                                                              p.entdat), 7),
                                                              '-', '/') = cy.JoinMonth
                                                              AND cy.CurrencyCode = 'SGD'
                   WHERE    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) IN (
                            SELECT  Policycode
                            FROM    PostAcquisition_Policies_SG )
                            AND ISNULL(p.deleted_flag, 0) != 1
							AND p.releas = 1
                 )
    SELECT  a.source_key ,
            a.Premium_Orig ,
            a.Premium_USD ,
            a.Commission_Orig ,
            a.Commission_USD ,
            a.Brokerage_Orig ,
            a.Brokerage_USD
    FROM    AW_SRC_Data a;
