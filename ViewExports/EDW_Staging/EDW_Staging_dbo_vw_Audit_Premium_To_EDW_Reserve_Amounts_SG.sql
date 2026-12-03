

CREATE VIEW [dbo].[vw_Audit_Premium_To_EDW_Reserve_Amounts_SG] 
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
SELECT   CASE WHEN cr.trndat IS NULL THEN '-9999'
                                         ELSE LTRIM(RTRIM(cr.claim)) + '-'
                                              + 'R' + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant)))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem)))
                                              + '-' + LTRIM(RTRIM(cr.cpc_cd))
                                              + '-' + LTRIM(RTRIM(c.branch))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112)))
                                              + '-'
                                              + LTRIM(RTRIM(REPLACE(cr.reltim,
                                                              ':', ''))) + '-'
                                              + LTRIM(RTRIM(REPLACE(cr.enttim,
                                                              ':', '')))
                                      END AS Claim_transaction_reference  ,SUM(cr.res_r) AS Premium_Reserves_OrigCurr,
									  SUM(cr.RES * ISNULL(ex.ExchangeRate, 0.00))AS Premium_Reserves_USD ,cr.trndat
FROM
aw_src.premium_singapore.clm100 c 
JOIN aw_src.premium_singapore.Clm120 cl ON c.claim = cl.claim
JOIN Claim_Entry ON c.claim = Claim_Entry.claim
JOIN claim_reserves cr ON cl.claim = cr.claim
                                                              AND cl.clmant = cr.clmant
                                                              AND cl.clitem = cr.clitem    
 LEFT JOIN ETL.dbo.day d ON cr.trndat = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'SGD'
WHERE
1=1
 AND c.branch = 'SB' AND cr.trndat IS NOT NULL AND cr.trndat >= '2015-04-01 00:00:00.000' OR (Claim_Entry.clstat IN ('O' ,'R')) 
GROUP BY 
cr.claim,
cr.clmant,
cr.clitem,
cr.cpc_cd,
c.branch,
cr.trndat,
cr.enttim,
cr.reltim,
cr.trndat


),
Prepod_Reserves
AS
(
SELECT
transaction_reference, 
SUM(CAST(MVMT_AMT AS NUMERIC(17,2))) AS   Reserves_PreProd_OrigCurr,
SUM(CAST(MVMT_AMT_USD AS NUMERIC(17,2))) AS Reserves_PreProd_USD,
TRANSACTION_date
FROM
EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs  
JOIN 
 edw_preprod.dbo.map_clm_edw cl ON rs.clm_sect_oid = cl.be_id
 JOIN edw_preprod.dbo.vw_map_policy_claim mp ON cl.mstr_plcy_parent = mp.be_id
WHERE OS_STATUS_OID = '7203533' AND RI_ATTACHMENT_SEQUENCE_OI = '508699' AND source_key = 5 
--- AND transaction_date >= '2015-04-01 00:00:00.000' 
GROUP BY
transaction_reference,
TRANSACTION_date
)
SELECT
p.claim_transaction_reference  , 
 Premium_Reserves_OrigCurr AS  Premium_Reserves_OrigCurr,
 Premium_Reserves_USD AS Premium_Reserves_USD,
 Reserves_PreProd_OrigCurr AS Reserves_PreProd_OrigCurr,
 Reserves_PreProd_USD AS Reserves_PreProd_USD,
 Premium_Reserves_USD -  Reserves_PreProd_USD  AS Variance_USD,
p.trndat AS Source_Trndat,
e.transaction_date AS Preprod_Trndat
FROM
Premium_Reserve_Amounts p 
LEFT JOIN Prepod_Reserves e ON p.claim_transaction_reference = e.transaction_reference COLLATE Latin1_General_CI_AI
