

CREATE VIEW [dbo].[vw_Audit_Premium_To_EDW_Reserve_Amounts_LB] 
AS

WITH 
Premium_Reserve_Amounts
AS
(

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
                                    END AS Claim_transaction_reference  , SUM(res) AS Premium_Reserves_USD ,
									SUM(res_r) AS Premium_Reserves_OrigCurr, cr.trndat
FROM
aw_src.premium_labuan.clm100 c 
JOIN aw_src.premium_labuan.Clm120 cl ON c.claim = cl.claim
JOIN AW_SRC.premium_labuan.clm131  cr ON cl.claim = cr.claim
                                                              AND cl.clmant = cr.clmant
                                                              AND cl.clitem = cr.clitem    
WHERE
1=1
 AND cr.trndat IS NOT NULL 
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
SUM(CAST(MVMT_AMT AS NUMERIC(17,2))) AS Reserves_PreProd_OrigCurr,
SUM(CAST(MVMT_AMT_USD AS NUMERIC(17,2))) AS  Reserves_PreProd_USD,
TRANSACTION_date
FROM
EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs  
JOIN 
 edw_preprod.dbo.map_clm_edw cl ON rs.clm_sect_oid = cl.be_id
 JOIN edw_preprod.dbo.vw_map_policy_claim mp ON cl.mstr_plcy_parent = mp.be_id 
WHERE OS_STATUS_OID = '7203533' AND RI_ATTACHMENT_SEQUENCE_OI = '508699' AND source_key  = 6
 --AND transaction_date >= '2015-05-01 00:00:00.000'  
GROUP BY
transaction_reference,
TRANSACTION_date
)
SELECT
p.claim_transaction_reference  , 
Premium_Reserves_OrigCurr AS Premium_Reserves_Origcurr,
Premium_Reserves_USD AS Premium_Reserves_USD,
Reserves_PreProd_OrigCurr AS Reserves_PreProd_OrigCurr,
Reserves_PreProd_USD AS Reserves_PreProd_USD,
Premium_Reserves_USD - Reserves_PreProd_USD  AS Variance_USD,
p.trndat AS Source_Trndat,
e.transaction_date AS Preprod_Trndat
FROM
Premium_Reserve_Amounts p 
LEFT JOIN Prepod_Reserves e ON p.claim_transaction_reference = e.transaction_reference COLLATE Latin1_General_CI_AI


