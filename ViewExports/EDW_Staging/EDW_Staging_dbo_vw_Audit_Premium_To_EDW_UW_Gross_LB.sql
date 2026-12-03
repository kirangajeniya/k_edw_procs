
CREATE VIEW [dbo].vw_Audit_Premium_To_EDW_UW_Gross_LB
AS
    WITH    AW_SRC_Data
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
                                  END ) * ( CASE WHEN p.curbil = 'USD' THEN 1
                                                 ELSE p.curate
                                            END )
                                * ( CASE WHEN p.curbil = 'USD' THEN 1
                                         ELSE cy.ExchangeRate
                                    END )) AS Premium_USD ,
                            SUM(( CASE WHEN p.dir_ri = 1
                                       THEN p.com3_t + p.com4_t
                                       ELSE p.com2_t + p.com3_t + p.com4_t
                                  END ) * ( CASE WHEN p.curbil = 'USD' THEN 1
                                                 ELSE p.curate
                                            END )
                                * ( CASE WHEN p.curbil = 'USD' THEN 1
                                         ELSE cy.ExchangeRate
                                    END )) AS Commission_USD ,
                            SUM(( p.com1_t )
                                * ( CASE WHEN p.curbil = 'USD' THEN 1
                                         ELSE p.curate
                                    END )
                                * ( CASE WHEN p.curbil = 'USD' THEN 1
                                         ELSE cy.ExchangeRate
                                    END )) AS Brokerage_USD ,
                            6 AS source_key
                   FROM     AW_SRC.premium_labuan.uwm100 p
                            LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy ON REPLACE(LEFT(ISNULL(p.trndat,
                                                              p.entdat), 7),
                                                              '-', '/') = cy.JoinMonth
                                                              AND cy.CurrencyCode = 'USD'
                   WHERE    p.branch = 'LB'
                            AND ISNULL(p.deleted_flag, 0) != 1
                            AND p.releas = 1
                 ),
            EDW_PREPROD_Data
              AS ( SELECT   RSDU.source_key ,
                            SUM(RSDU.PREMIUM) AS Premium_Orig ,
                            SUM(RSDU.PREMIUMUSD) AS Premium_USD ,
                            SUM(RSDU.COMMISION) AS Commission_Orig ,
                            SUM(RSDU.COMMISSIONUSD) AS Commission_USD ,
                            SUM(RSDU.BROKERAGE) AS Brokerage_Orig ,
                            SUM(RSDU.BROKERAGEUSD) AS Brokerage_USD
                   FROM     EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RSDU WITH ( NOLOCK )
				   INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON RSDU.DIRECT_MSTR_PLCY_OID=MPD.BE_ID AND RSDU.source_key=MPD.source_key
                   WHERE    RSDU.source_key = 6
                   GROUP BY RSDU.source_key
                 )
    SELECT  a.source_key ,
            a.Premium_Orig ,
            a.Premium_USD ,
            a.Commission_Orig ,
            a.Commission_USD ,
            a.Brokerage_Orig ,
            a.Brokerage_USD ,
            e.Premium_Orig AS Premium_Orig_EDW ,
            e.Premium_USD AS Premium_USD_EDW ,
            e.Commission_Orig AS Commission_Orig_EDW ,
            e.Commission_USD AS Commission_USD_EDW ,
            e.Brokerage_Orig AS Brokerage_Orig_EDW ,
            e.Brokerage_USD AS Brokerage_USD_EDW ,
            a.Premium_Orig - e.Premium_Orig AS diff_Premium_Orig ,
            a.Premium_USD - e.Premium_USD AS diff_Premium_USD ,
            a.Commission_Orig - e.Commission_Orig AS diff_Commission_Orig ,
            a.Commission_USD - e.Commission_USD AS diff_Commission_USD ,
            a.Brokerage_Orig - e.Brokerage_Orig AS diff_Brokerage_Orig ,
            a.Brokerage_USD - e.Brokerage_USD AS diff_Brokerage_USD
    FROM    AW_SRC_Data a
            LEFT JOIN EDW_PREPROD_Data e ON a.source_key = e.source_key;
