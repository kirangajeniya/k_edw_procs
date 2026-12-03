

CREATE VIEW [dbo].[vw_Audit_Premium_To_PREPROD_Reserve_Amounts]
AS
WITH 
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
                                    END AS Claim_transaction_reference  , ISNULL(SUM(res_r),0) AS Premium_Reserves 
FROM
aw_src.premium_singapore.clm100 c 
JOIN aw_src.premium_singapore.Clm120 cl ON c.claim = cl.claim
JOIN AW_SRC.premium_singapore.clm131 cr ON cl.claim = cr.claim
                                                              AND cl.clmant = cr.clmant
                                                              AND cl.clitem = cr.clitem    
WHERE
1=1
 AND c.branch = 'SB' AND cr.trndat IS NOT null
 GROUP BY 
cr.claim,
cr.clmant,
cr.clitem,
cr.cpc_cd,
c.branch,
cr.trndat,
cr.enttim,
cr.reltim

UNION 
SELECT  CASE WHEN cr.trndat IS NULL THEN '-9999'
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
                                    END AS Claim_transaction_reference  , ISNULL(SUM(res_r),0) AS Premium_Reserves 
FROM
aw_src.premium_labuan.clm100 c 
JOIN aw_src.premium_labuan.Clm120 cl ON c.claim = cl.claim
JOIN AW_SRC.premium_labuan.clm131  cr ON cl.claim = cr.claim
                                                              AND cl.clmant = cr.clmant
                                                              AND cl.clitem = cr.clitem    
WHERE
1=1
 AND cr.trndat IS NOT null
 GROUP BY 
cr.claim,
cr.clmant,
cr.clitem,
cr.cpc_cd,
c.branch,
cr.trndat,
cr.enttim,
cr.reltim

),
Prepod_Gross_Reserves
AS
(
SELECT
transaction_reference, 
SUM(CAST(MVMT_AMT AS NUMERIC(17,2))) AS  Gross_Reserves_PreProd
FROM
EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs  
WHERE OS_STATUS_OID = '7203533' AND RI_ATTACHMENT_SEQUENCE_OI = '508699' AND source_key IN (5, 6) 
GROUP BY
transaction_reference
)
SELECT
p.claim_transaction_reference  , 
Premium_Reserves AS Premium_Reserves,
Gross_Reserves_PreProd AS Gross_Reserves_PreProd,
Premium_Reserves - Gross_Reserves_PreProd  AS Amt_Diff_Source_PreProd
FROM
Premium_Reserve_Amounts p 
LEFT JOIN Prepod_Gross_Reserves e ON p.claim_transaction_reference = e.transaction_reference COLLATE Latin1_General_CI_AI
                                                            

