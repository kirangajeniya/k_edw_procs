

CREATE VIEW [dbo].[vw_Audit_Premium_Source_Ceded_Reserve_Amounts_HK] 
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
                            RANK() OVER ( PARTITION BY claim ORDER BY CONVERT(VARCHAR(10), stdat, 120)
                                          + ' ' + CONVERT(VARCHAR(300), enttim) DESC ) AS RNK
                  FROM      AW_SRC.premium_hongkong.clm102
                ) A
        WHERE   A.RNK = 1)

SELECT  SUM(cr.RES_R * rs.ri_per * 0.01) AS CededReserve_Orig,
	   SUM( cr.RES * rs.ri_per * ISNULL(ex.ExchangeRate, 0.00) * 0.01 ) AS CededReserve_USD
FROM
aw_src.premium_hongkong.clm100 c 
JOIN aw_src.premium_hongkong.Clm120 cl ON c.claim = cl.claim
JOIN Claim_Entry ON c.claim = Claim_Entry.claim
JOIN aw_src.premium_hongkong.Clm131 cr ON cl.claim = cr.claim
                                                              AND cl.clmant = cr.clmant
                                                              AND cl.clitem = cr.clitem  
JOIN AW_SRC.premium_hongkong.RI_res rs ON c.claim = rs.claim  
 LEFT JOIN ETL.dbo.day d ON cr.trndat = d.sql_date
  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'HKD'
WHERE
1=1
AND cr.trndat IS NOT NULL AND cr.trndat >= '2015-04-01 00:00:00.000' OR (Claim_Entry.clstat IN ('O' ,'R')) 
  


