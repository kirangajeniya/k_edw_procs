
CREATE VIEW [dbo].[vw_Audit_Premium_To_EDW_UW_Ceded_SG]
AS
    WITH    PostAcquisition_Policies_SG
              AS ( SELECT   policy
                   FROM     AW_SRC.premium_singapore.uwm100 p
                   WHERE    p.branch = 'SB'
                            AND p.releas = 1
                            AND --post acquisition--
                            ( EDW_Staging.dbo.IsNullOrBlank(p.comdat,p.trndat) >= '2015-04-01'
                              OR p.trndat >= '2015-04-01'
                              OR p.expdat >= '2015-04-01'
                              OR EXISTS ( SELECT    1
                                          FROM      AW_SRC.premium_singapore.clm100 c
                                          WHERE     c.entdat >= '2015-04-01'
                                                    AND p.policy = c.policy
                                                    AND c.rencnt = p.rencnt )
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
                            INNER JOIN AW_SRC.premium_singapore.uwm200 c ON c.policy = p.policy
                                                              AND c.rencnt = p.rencnt
                                                              AND c.endcnt = p.endcnt
                            LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy ON cy.CurrencyCode = 'SGD'
                                                              AND REPLACE(LEFT(CAST(p.trndat AS VARCHAR(10)),
                                                              7), '-', '/') = cy.JoinMonth COLLATE DATABASE_DEFAULT
                   WHERE    p.policy IN (
                            SELECT  policy
                            FROM    PostAcquisition_Policies_SG )
                            AND ISNULL(p.deleted_flag, 0) != 1
                            AND ISNULL(c.deleted_flag, 0) != 1
                 ),
            EDW_Preprod_Data
              AS ( SELECT   rs.source_key ,
                            SUM(rs.CEDEDPREMIUM) AS CededPremium_Orig ,
                            SUM(rs.CEDEDPREMIUMUSD) AS CededPremium_USD ,
                            SUM(rs.CEDING_COMMISSION) AS CededCommission_Orig ,
                            SUM(rs.CEDING_COMMISSION_USD) AS CededCommission_USD
                   FROM     EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
				   INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI_POL ON rs.CEDED_MSTR_PLCY_OID=RI_POL.BE_ID AND rs.source_key=RI_POL.source_key
                   WHERE    rs.source_key = 5
                   GROUP BY rs.source_key
                 )
    SELECT  a.source_key ,
            a.CededPremium_Orig ,
            a.CededPremium_USD ,
            a.CededCommission_Orig ,
            a.CededCommission_USD ,
            e.CededPremium_Orig AS CededPremium_Orig_EDW ,
            e.CededPremium_USD AS CededPremium_USD_EDW ,
            e.CededCommission_Orig AS CededCommission_Orig_EDW ,
            e.CededCommission_USD AS CededCommission_USD_EDW ,
            a.CededPremium_Orig - e.CededPremium_Orig AS diff_CededPremium_Orig ,
            a.CededPremium_USD - e.CededPremium_USD AS diff_CededPremium_USD ,
            a.CededCommission_Orig - e.CededCommission_Orig AS diff_CededCommission_Orig ,
            a.CededCommission_USD - e.CededCommission_USD AS diff_CededCommission_USD
    FROM    AW_SRC_Data a
            LEFT JOIN EDW_Preprod_Data e ON a.source_key = e.source_key;


