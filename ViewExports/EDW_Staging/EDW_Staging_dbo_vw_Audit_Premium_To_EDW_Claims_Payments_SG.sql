
CREATE VIEW   [dbo].[vw_Audit_Premium_To_EDW_Claims_Payments_SG]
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
      LTRIM(RTRIM(cl3.claim)) + '-' + 'P' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                                    + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.trnty1)) + '-'
                                    + LTRIM(RTRIM(cl3.branch)) + '-'
                                    + LTRIM(RTRIM(cl3.docno))  AS claim_transaction_reference,
									ISNULL(SUM(net_d) ,0) AS Payments_Premium_OrigCurr,
									SUM(netl_d * ISNULL(ex.ExchangeRate, 0.00)) AS Payments_Premium_USD, cl3.trndat 
FROM
 AW_SRC.premium_singapore.clm100 c
                        JOIN AW_SRC.premium_singapore.Clm120 ON c.claim = AW_SRC.premium_singapore.Clm120.claim
                        JOIN  Claim_Entry ON c.claim = Claim_Entry.claim
					    JOIN AW_SRC.premium_singapore.Clm130 cl3 ON AW_SRC.premium_singapore.Clm120.claim = cl3.claim
                                                              AND AW_SRC.premium_singapore.Clm120.clmant = cl3.clmant
                                                              AND AW_SRC.premium_singapore.Clm120.clitem = cl3.clitem
					    LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
				        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'SGD'
                      
WHERE
c.branch = 'SB' AND  (cl3.trndat >= '2015-04-01 00:00:00.000'  AND cl3.net_d <> 0.00 ) OR (Claim_Entry.clstat IN ('O' ,'R')) 
GROUP BY 
cl3.claim,
cl3.clmant,
cl3.clitem,
cl3.cpc_cd,
cl3.trnty1,
cl3.branch,
cl3.docno,
cl3.trndat                       
),
Prepod_Payments
AS
(
SELECT
transaction_reference, 
SUM(CAST(TRN_AMT AS NUMERIC(17,2))) AS  Payment_Amounts_PreProd_OrigCurr,
SUM(CAST(TRAN_AMT_USD AS NUMERIC(17,2))) AS  Payment_Amounts_PreProd_USD,
transaction_date
FROM
EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs 
JOIN 
 edw_preprod.dbo.map_clm_edw cl ON rs.clm_sect_oid = cl.be_id
 JOIN edw_preprod.dbo.vw_map_policy_claim mp ON cl.mstr_plcy_parent = mp.be_id WHERE 
 OS_STATUS_OID = '7203529'  AND RI_ATTACHMENT_SEQUENCE_OI = '508699'AND source_key = 5 
 ---AND transaction_date >= '2015-04-01 00:00:00.000' 
GROUP BY
transaction_reference,
transaction_date
)
SELECT
p.claim_transaction_reference  , 
Payments_Premium_OrigCurr AS Payments_Premium_OrigCurr ,
Payments_Premium_USD AS Payments_Premium_USD,
Payment_Amounts_PreProd_USD AS Payment_Amounts_PreProd_USD,
Payment_Amounts_PreProd_OrigCurr AS Payment_Amounts_PreProd_OrigCurr,
Payments_Premium_USD - Payment_Amounts_PreProd_USD  AS Variance_USD ,
p.trndat AS Source_Trndat,
e.transaction_date AS Preprod_Trndat
FROM
Premium_Payments p 
LEFT JOIN Prepod_Payments e ON p.claim_transaction_reference = e.transaction_reference COLLATE Latin1_General_CI_AI







