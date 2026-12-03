
CREATE VIEW dbo.vw_Audit_Premium_Source_Gross_LB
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
                 )
    SELECT  a.source_key ,
            a.Premium_Orig ,
            a.Premium_USD ,
            a.Commission_Orig ,
            a.Commission_USD ,
            a.Brokerage_Orig ,
            a.Brokerage_USD 
    FROM    AW_SRC_Data a

