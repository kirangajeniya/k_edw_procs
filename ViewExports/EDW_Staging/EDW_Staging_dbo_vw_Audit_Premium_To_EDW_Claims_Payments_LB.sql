
CREATE VIEW   [dbo].[vw_Audit_Premium_To_EDW_Claims_Payments_LB]
AS

WITH 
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
                                    + LTRIM(RTRIM(cl3.docno))  AS claim_transaction_reference  , SUM(net_d) AS Payments_Premium_OrigCurr,
									 SUM(netl_d) AS Payments_Premium_USD, cl3.trndat
FROM
 AW_SRC.premium_labuan.clm100
                        JOIN AW_SRC.premium_labuan.Clm120 ON AW_SRC.premium_labuan.clm100.claim = AW_SRC.premium_labuan.Clm120.claim
                       
					    JOIN AW_SRC.premium_labuan.Clm130 cl3 ON AW_SRC.premium_labuan.Clm120.claim = cl3.claim
                                                              AND AW_SRC.premium_labuan.Clm120.clmant = cl3.clmant
                                                              AND AW_SRC.premium_labuan.Clm120.clitem = cl3.clitem
WHERE  cl3.reldat is not NULL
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
SUM(CAST(TRN_AMT AS NUMERIC(17,2))) AS Payment_Amounts_PreProd_OrigCurr ,
SUM(CAST(TRAN_AMT_USD AS NUMERIC(17,2))) AS  Payment_Amounts_PreProd_USD ,
transaction_date
FROM
EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs  
JOIN 
 edw_preprod.dbo.map_clm_edw cl ON rs.clm_sect_oid = cl.be_id
 JOIN edw_preprod.dbo.vw_map_policy_claim mp ON cl.mstr_plcy_parent = mp.be_id WHERE 
OS_STATUS_OID = '7203529' 
AND RI_ATTACHMENT_SEQUENCE_OI = '508699'
AND source_key = 6 
GROUP BY
transaction_reference,
transaction_date
)
SELECT
p.claim_transaction_reference  , 
Payments_Premium_OrigCurr AS Payments_Premium_Origcurr ,
Payments_Premium_USD AS Gross_Payments_Premium_USD, 
Payment_Amounts_PreProd_OrigCurr AS Payment_Amounts_PreProd_OrigCurr,
Payment_Amounts_PreProd_USD AS Gross_Amounts_PreProd_USD,
Payments_Premium_USD - Payment_Amounts_PreProd_USD AS Variance_USD,
p.trndat AS Source_Trndat,
e.transaction_date AS Preprod_Trndat
FROM
Premium_Payments p 
LEFT JOIN Prepod_Payments e ON p.claim_transaction_reference = e.transaction_reference COLLATE Latin1_General_CI_AI

