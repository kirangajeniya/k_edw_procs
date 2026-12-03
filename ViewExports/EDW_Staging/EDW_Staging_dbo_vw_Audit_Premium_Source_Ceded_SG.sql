
CREATE VIEW [dbo].vw_Audit_Premium_Source_Ceded_SG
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
              AS ( SELECT   SUM(pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) AS CededPremium_Orig ,
                            SUM(CASE WHEN c.curbil = 'USD'
                                     THEN ( pdco_t + pdfa_t + pdst_t + pdty_t
                                            + pdqs_t )
                                     WHEN c.curbil = 'SGD'
                                     THEN ( pdco_t + pdfa_t + pdst_t + pdty_t
                                            + pdqs_t ) * 1 * cy.ExchangeRate
                                     WHEN c.curbil = p.curbil
                                          AND c.curbil != 'SGD'
                                     THEN ( pdco_t + pdfa_t + pdst_t + pdty_t
                                            + pdqs_t )
                                          * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,
                                                              8))
                                     ELSE ( pdco_t + pdfa_t + pdst_t + pdty_t
                                            + pdqs_t )
                                          * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,
                                                              8))
                                END) AS CededPremium_USD ,
                            SUM(cofa_t + cost_t + coco_t + coqs_t + coty_t) AS CededCommission_Orig ,
                            SUM(CASE WHEN c.curbil = 'USD'
                                     THEN ( cofa_t + cost_t + coco_t + coqs_t
                                            + coty_t )
                                     WHEN c.curbil = 'SGD'
                                     THEN ( cofa_t + cost_t + coco_t + coqs_t
                                            + coty_t ) * 1 * cy.ExchangeRate
                                     WHEN c.curbil = p.curbil
                                          AND c.curbil != 'SGD'
                                     THEN ( cofa_t + cost_t + coco_t + coqs_t
                                            + coty_t )
                                          * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,
                                                              8))
                                     ELSE ( cofa_t + cost_t + coco_t + coqs_t
                                            + coty_t )
                                          * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,
                                                              8))
                                END) AS CededCommission_USD ,
                            5 AS source_key
                   FROM     AW_SRC.premium_singapore.uwm100 p
							INNER JOIN ( SELECT DISTINCT
                                                policy ,
                                                rencnt ,
                                                endcnt ,
                                                deleted_flag ,
                                                curbil
                                         FROM   AW_SRC.premium_singapore.uwm200
                                       ) c ON c.policy = p.policy
                                              AND c.rencnt = p.rencnt
                                              AND c.endcnt = p.endcnt
											  AND c.curbil = p.curbil
                            LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy ON cy.CurrencyCode = 'SGD'
                                                              AND REPLACE(LEFT(CAST(p.trndat AS VARCHAR(10)),
                                                              7), '-', '/') = cy.JoinMonth COLLATE DATABASE_DEFAULT
                   WHERE    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) IN (
                            SELECT  Policycode
                            FROM    PostAcquisition_Policies_SG )
                            AND ISNULL(p.deleted_flag, 0) != 1
                            AND ISNULL(c.deleted_flag, 0) != 1
							AND p.releas=1
                 )
    SELECT  a.source_key ,
            a.CededPremium_Orig ,
            a.CededPremium_USD ,
            a.CededCommission_Orig ,
            a.CededCommission_USD 
    FROM    AW_SRC_Data a


