-----------------------------------------------------------------------------------------------------------

CREATE VIEW  dbo.vw_Audit_Premium_Source_Gross_Claim_Reserves_SG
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
        WHERE   A.RNK = 1)
,

Claim_Reserves AS
(
 SELECT    claim ,
                            clitem ,
                            clmant ,
                            cpc_cd ,
                            entdat ,
                            entid ,
                            enttim ,
                            SUM(res) AS RES ,
                            SUM(res_r) AS RES_R ,
                            trndat ,
                            relid ,
                            reldat ,
                            reltim
                  FROM      AW_SRC.premium_singapore.Clm131
                  GROUP BY  claim ,
                            clitem ,
                            clmant ,
                            cpc_cd ,
                            entdat ,
                            entid ,
                            enttim ,
                            trndat ,
                            relid ,
                            reldat ,
                            reltim
),

Premium_Reserve_Amounts
AS
(

SELECT   
	SUM(cr.res_r) AS Premium_Reserves_OrigCurr,
	SUM(cr.RES * ISNULL(ex.ExchangeRate, 0.00)) AS Premium_Reserves_USD 
FROM
	aw_src.premium_singapore.clm100 c 
	JOIN AW_SRC.premium_singapore.uwm100 p ON c.policy = p.policy AND c.rencnt = p.rencnt AND c.endcnt = p.endcnt 
	JOIN aw_src.premium_singapore.Clm120 cl ON c.claim = cl.claim
	LEFT JOIN AW_SRC.premium_singapore.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND cl.itemno = risk.itemno
	JOIN Claim_Entry ON c.claim = Claim_Entry.claim
	JOIN claim_reserves cr ON cl.claim = cr.claim
        AND cl.clmant = cr.clmant
        AND cl.clitem = cr.clitem    
	LEFT JOIN ETL.dbo.day d ON cr.trndat = d.sql_date
	LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
		AND ex.CurrencyCode = 'SGD'
	WHERE
	1=1
	 AND c.branch = 'SB' AND ISNULL(risk.deleted_flag, 0) != 1 and cr.trndat IS NOT NULL AND (cr.trndat >= '2015-04-01 00:00:00.000' OR (Claim_Entry.clstat IN ('O' ,'R'))) 


UNION 

SELECT                                        
	ISNULL(SUM(-1*netr_d) ,0) AS Premium_Reserves_OrigCurr,
	SUM(-1*netl_d * ISNULL(ex.ExchangeRate, 0.00)) AS Premium_Reserves_USD 
FROM
 AW_SRC.premium_singapore.clm100 c
JOIN AW_SRC.premium_singapore.uwm100 p ON c.policy = p.policy AND c.rencnt = p.rencnt AND c.endcnt = p.endcnt 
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
	c.branch = 'SB' AND ISNULL(risk.deleted_flag, 0) != 1 AND cl3.releas <> 0 
	AND  ((cl3.trndat >= '2015-04-01 00:00:00.000'  
	AND cl3.net_d <> 0.00 ) 
	OR (Claim_Entry.clstat IN ('O' ,'R')) )


)
SELECT
	SUM(Premium_Reserves_OrigCurr) AS GrossReserve_Orig,
	SUM(Premium_Reserves_USD) AS GrossReserve_USD
FROM
	Premium_Reserve_Amounts p 
