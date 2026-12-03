

CREATE VIEW [dbo].[vw_Audit_Premium_Source_Ceded_Reserve_Amounts_SG] 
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

	Premium_CededReserve_Amounts 
AS
(
SELECT  SUM(cr.RES_R * rs.ri_per * 0.01) AS CededReserve_Orig,
	   SUM( cr.RES * rs.ri_per * ISNULL(ex.ExchangeRate, 0.00) * 0.01 ) AS CededReserve_USD 
FROM
aw_src.premium_singapore.clm100 c 
JOIN  AW_SRC.premium_singapore.uwm100 p ON c.policy = p.policy AND c.rencnt = p.rencnt AND c.endcnt = p.endcnt 
JOIN aw_src.premium_singapore.Clm120 cl ON c.claim = cl.claim
   LEFT JOIN AW_SRC.premium_singapore.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND cl.itemno = risk.itemno
 LEFT JOIN AW_SRC.premium_singapore.uwm200 ri1 ON c.policy = ri1.policy
JOIN Claim_Entry ON c.claim = Claim_Entry.claim
JOIN aw_src.premium_singapore.Clm131 cr ON cl.claim = cr.claim
                                                              AND cl.clmant = cr.clmant
                                                              AND cl.clitem = cr.clitem  
JOIN AW_SRC.premium_singapore.RI_res rs ON c.claim = rs.claim  
 LEFT JOIN ETL.dbo.day d ON cr.trndat = d.sql_date
  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'SGD'
WHERE
 c.branch = 'SB'
                                    AND cr.trndat IS NOT NULL
                                    AND ISNULL(risk.deleted_flag, 0) != 1
                                    AND ISNULL(ri1.deleted_flag, 0) != 1
									AND (cr.trndat >= '2015-04-01' OR  Claim_Entry.clstat IN ('O' ,'R'))

 UNION 

 SELECT     
     
									ISNULL(SUM(-1*ramtr) ,0) AS  CededReserve_Orig,
									SUM(-1*ramtl * ISNULL(ex.ExchangeRate, 0.00)) AS  CededReserve_USD 
FROM 
  AW_SRC.premium_singapore.clm100 c
                                    JOIN AW_SRC.premium_singapore.Clm120 ci ON c.claim = ci.claim
                                    LEFT JOIN AW_SRC.premium_singapore.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND ci.itemno = risk.itemno
                                    LEFT JOIN AW_SRC.premium_singapore.uwm200 ri1 ON c.policy = ri1.policy
                                    LEFT JOIN  Claim_Entry ON c.claim = Claim_Entry.claim
		

                                    JOIN AW_SRC.premium_singapore.clm301 cl3 ON ci.claim = cl3.claim
                                                              AND ci.clmant = cl3.clmant
                                                              AND ci.clitem = cl3.clitem
					    LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
				        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'SGD'                      
WHERE
c.branch = 'SB'
                                    AND ISNULL(risk.deleted_flag, 0) != 1
                                    AND ISNULL(ri1.deleted_flag, 0) != 1
									AND (cl3.trndat >= '2015-04-01' OR  Claim_Entry.clstat IN ('O' ,'R'))

)


SELECT
	SUM(CededReserve_Orig) AS CededReserve_Orig,
	SUM(CededReserve_USD) AS CededReserve_USD
FROM
	Premium_CededReserve_Amounts  p 




