
CREATE VIEW   dbo.vw_Audit_Premium_Source_Gross_Claim_Payments_SG
	 AS   
	    WITH Claim_entry AS 
		(
	   
	    SELECT  claim ,
                clstat ,
                entdat ,
                entid ,
                enttim ,
                stcaus ,
                stdat
    
        FROM    ( SELECT    claim ,
                            clstat ,
                            entdat ,
                            entid ,
                            enttim ,
                            stcaus ,
                            stdat ,
                            CAST(CONVERT(VARCHAR(10), stdat, 120) + ' '
                            + CAST(enttim AS VARCHAR(20)) AS DATETIME) AS timedate ,
                            RANK() OVER ( PARTITION BY claim ORDER BY CAST(CONVERT(VARCHAR(10), stdat, 120)
                                          + ' ' + CAST(enttim AS VARCHAR(20)) AS DATETIME) DESC ) AS RNK
                  FROM      AW_SRC.premium_singapore.Clm102
                ) A
        WHERE   A.RNK = 1),

Premium_Payments
AS
(
SELECT                                        
	ISNULL(SUM(net_d) ,0) AS Payments_Premium_OrigCurr,
	SUM(netl_d * ISNULL(ex.ExchangeRate, 0.00)) AS Payments_Premium_USD
FROM
 AW_SRC.premium_singapore.clm100 c
JOIN  AW_SRC.premium_singapore.uwm100 p ON c.policy = p.policy AND c.rencnt = p.rencnt AND c.endcnt = p.endcnt 
JOIN AW_SRC.premium_singapore.Clm120 ON c.claim = AW_SRC.premium_singapore.Clm120.claim
LEFT JOIN AW_SRC.premium_singapore.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND AW_SRC.premium_singapore.Clm120.itemno = risk.itemno
JOIN  Claim_Entry ON c.claim = Claim_Entry.claim
JOIN AW_SRC.premium_singapore.Clm130 cl3 ON AW_SRC.premium_singapore.Clm120.claim = cl3.claim
                                        AND AW_SRC.premium_singapore.Clm120.clmant = cl3.clmant
                                        AND AW_SRC.premium_singapore.Clm120.clitem = cl3.clitem
LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                        AND ex.CurrencyCode = 'SGD'
                      
WHERE
	c.branch = 'SB' and cl3.releas <> 0  AND ISNULL(risk.deleted_flag, 0) != 1 AND cl3.net_d <> 0.00 
	AND (cl3.trndat >= '2015-04-01 00:00:00.000'  
	OR Claim_Entry.clstat IN ('O' ,'R')) 

)
SELECT
Payments_Premium_OrigCurr AS GrossPaidClaim_Orig ,
Payments_Premium_USD AS GrossPaidClaim_USD
FROM
Premium_Payments p 
