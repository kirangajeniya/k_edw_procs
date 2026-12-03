
CREATE VIEW   [dbo].[vw_Audit_Premium_To_Preprod_Claims_Payments]
AS

WITH 
Premium_Gross_Payments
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
                                    + LTRIM(RTRIM(cl3.docno))  AS claim_transaction_reference  , SUM(net_d) AS Gross_Payments_Premium
FROM
 AW_SRC.premium_singapore.clm100
                        JOIN AW_SRC.premium_singapore.Clm120 ON AW_SRC.premium_singapore.clm100.claim = AW_SRC.premium_singapore.Clm120.claim
                       
					    JOIN AW_SRC.premium_singapore.Clm130 cl3 ON AW_SRC.premium_singapore.Clm120.claim = cl3.claim
                                                              AND AW_SRC.premium_singapore.Clm120.clmant = cl3.clmant
                                                              AND AW_SRC.premium_singapore.Clm120.clitem = cl3.clitem
WHERE
clm100.branch = 'SB'
GROUP BY 
cl3.claim,
cl3.clmant,
cl3.clitem,
cl3.cpc_cd,
cl3.trnty1,
cl3.branch,
cl3.docno
UNION
SELECT                                        
      LTRIM(RTRIM(cl3.claim)) + '-' + 'P' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                                    + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.trnty1)) + '-'
                                    + LTRIM(RTRIM(cl3.branch)) + '-'
                                    + LTRIM(RTRIM(cl3.docno))  AS claim_transaction_reference  , SUM(net_d) AS Gross_Payments_Premium
FROM
 AW_SRC.premium_labuan.clm100
                        JOIN AW_SRC.premium_labuan.Clm120 ON AW_SRC.premium_labuan.clm100.claim = AW_SRC.premium_labuan.Clm120.claim
                       
					    JOIN AW_SRC.premium_labuan.Clm130 cl3 ON AW_SRC.premium_labuan.Clm120.claim = cl3.claim
                                                              AND AW_SRC.premium_labuan.Clm120.clmant = cl3.clmant
                                                              AND AW_SRC.premium_labuan.Clm120.clitem = cl3.clitem
GROUP BY 
cl3.claim,
cl3.clmant,
cl3.clitem,
cl3.cpc_cd,
cl3.trnty1,
cl3.branch,
cl3.docno
),
Prepod_Gross_Payments
AS
(
SELECT
transaction_reference, 
SUM(CAST(TRN_AMT AS NUMERIC(17,2))) AS  Gross_Amounts_PreProd
FROM
EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs  WHERE 
 OS_STATUS_OID = '4500538' AND RI_ATTACHMENT_SEQUENCE_OI = '508699'AND source_key IN (5, 6) 
GROUP BY
transaction_reference
)
SELECT
p.claim_transaction_reference  , 
Gross_Payments_Premium AS Gross_Payments_Premium ,
Gross_Amounts_PreProd AS Gross_Amounts_PreProd,
Gross_Payments_Premium - Gross_Amounts_PreProd AS Amt_Diff_Source_PreProd
FROM
Premium_Gross_Payments p 
LEFT JOIN Prepod_Gross_Payments e ON p.claim_transaction_reference = e.transaction_reference COLLATE Latin1_General_CI_AI







