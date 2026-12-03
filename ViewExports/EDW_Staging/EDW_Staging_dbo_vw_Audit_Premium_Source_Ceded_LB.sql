
CREATE VIEW [dbo].vw_Audit_Premium_Source_Ceded_LB
AS
    WITH    AW_SRC_Data
              AS ( SELECT   SUM(pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) AS CededPremium_Orig ,
                            SUM(CASE WHEN c.curbil = 'USD'
                                     THEN ( pdco_t + pdfa_t + pdst_t + pdty_t
                                            + pdqs_t )
                                     WHEN c.curbil = p.curbil
                                          AND c.curbil != 'USD'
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
                                     WHEN c.curbil = p.curbil
                                          AND c.curbil != 'USD'
                                     THEN ( cofa_t + cost_t + coco_t + coqs_t
                                            + coty_t )
                                          * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,
                                                              8))
                                     ELSE ( cofa_t + cost_t + coco_t + coqs_t
                                            + coty_t )
                                          * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,
                                                              8))
                                END) AS CededCommission_USD ,
                            6 AS source_key
                   FROM     AW_SRC.premium_labuan.uwm100 p
                            INNER JOIN ( SELECT DISTINCT
                                                policy ,
                                                rencnt ,
                                                endcnt ,
                                                deleted_flag ,
                                                curbil
                                         FROM   AW_SRC.premium_labuan.uwm200
                                       ) c ON c.policy = p.policy
                                              AND c.rencnt = p.rencnt
                                              AND c.endcnt = p.endcnt
                            LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy ON cy.CurrencyCode = 'USD'
                                                              AND REPLACE(LEFT(CAST(p.trndat AS VARCHAR(10)),
                                                              7), '-', '/') = cy.JoinMonth COLLATE DATABASE_DEFAULT
                   WHERE    p.branch = 'LB'
                            AND ISNULL(p.deleted_flag, 0) != 1
                            AND ISNULL(c.deleted_flag, 0) != 1
                            AND p.releas = 1
                 )

    SELECT  a.source_key ,
            a.CededPremium_Orig ,
            a.CededPremium_USD ,
            a.CededCommission_Orig ,
            a.CededCommission_USD 
    FROM    AW_SRC_Data a

