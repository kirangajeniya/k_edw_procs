
CREATE VIEW   [dbo].[vw_Audit_Premium_Source_Ceded_Claims_Payments_HK]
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



SELECT     
     
									ISNULL(SUM(ramt) ,0) AS CededPaidClaim_Orig,
									SUM(ramtl * ISNULL(ex.ExchangeRate, 0.00)) AS CededPaidClaim_USD
FROM
 AW_SRC.premium_hongkong.clm100 c
                        JOIN AW_SRC.premium_hongkong.Clm120 ON c.claim = AW_SRC.premium_hongkong.Clm120.claim
                        JOIN  Claim_Entry ON c.claim = Claim_Entry.claim
					    JOIN AW_SRC.premium_hongkong.Clm301 cl3 ON AW_SRC.premium_hongkong.Clm120.claim = cl3.claim
                                                              AND AW_SRC.premium_hongkong.Clm120.clmant = cl3.clmant
                                                              AND AW_SRC.premium_hongkong.Clm120.clitem = cl3.clitem
					    LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
				        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'HKD'                      
WHERE
 (cl3.trndat >= '2015-04-01 00:00:00.000'   ) OR (Claim_Entry.clstat IN ('O' ,'R')) 


