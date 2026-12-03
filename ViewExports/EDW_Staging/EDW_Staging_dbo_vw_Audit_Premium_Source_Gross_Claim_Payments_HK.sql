
CREATE VIEW [dbo].vw_Audit_Premium_Source_Gross_Claim_Payments_HK
AS
    WITH    Premium_Gross_Payments
              AS ( SELECT  
                            SUM(net_d) AS Gross_Payments_Premium
                   FROM     AW_SRC.premium_hongkong.clm100 c
                            JOIN AW_SRC.premium_hongkong.clm120 cr ON c.claim = cr.claim
                            JOIN AW_SRC.premium_hongkong.clm130 cl3 ON cr.claim = cl3.claim
                                                              AND cr.clmant = cl3.clmant
                                                              AND cr.clitem = cl3.clitem
                   WHERE    c.policy NOT IN (
                            SELECT  policy
                            FROM    AW_SRC.premium_hongkong.excluded_policies )
                 )
    SELECT  
            Gross_Payments_Premium AS GrossPaidClaim_Orig 
    FROM    Premium_Gross_Payments p

