
CREATE VIEW [dbo].[vw_Audit_Premium_To_edw_Claims_Payments_Ceded_LB] 
AS

WITH 
Premium_Ceded_Payments
AS
(
SELECT  LTRIM(RTRIM(c.claim)) AS claim  , SUM(ramt) Ceded_Payments_Premium_OrigCurr, SUM(ramtl) AS Ceded_Payments_Premium_USD FROM
 AW_SRC.premium_labuan.clm100 c 
                        JOIN AW_SRC.premium_labuan.Clm120 cl  ON c.claim = cl.claim
					    JOIN AW_SRC.premium_labuan.Clm301  ON  cl.claim  = AW_SRC.premium_labuan.Clm301.claim
                                                              AND cl.clmant = AW_SRC.premium_labuan.Clm301.clmant
                                                              AND cl.clitem = AW_SRC.premium_labuan.Clm301.clitem
GROUP BY c.claim
),

Prepod_Ceded_Payments
AS
(
SELECT
cl.clm_mstr_ref,
SUM(CAST(TRN_AMT AS NUMERIC(17,2))) AS Ceded_Payments_PreProd_OrigCurr ,
SUM(CAST(TRAN_AMT_USD AS NUMERIC(17,2))) AS  Ceded_Payments_PreProd_USD 
FROM
EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs  
JOIN 
 edw_preprod.dbo.map_clm_edw cl ON rs.clm_sect_oid = cl.be_id
 JOIN edw_preprod.dbo.vw_map_policy_claim mp ON cl.mstr_plcy_parent = mp.be_id WHERE 
OS_STATUS_OID = '7203529' 
AND RI_ATTACHMENT_SEQUENCE_OI = '508692'
AND source_key = 6 
GROUP BY clm_mstr_ref 
)
SELECT
p.claim AS Claim_Code,
Ceded_Payments_Premium_Origcurr AS Ceded_Payments_Premium_OrigCurr ,
Ceded_Payments_Premium_USD AS  Ceded_Payments_Premium_USD,
Ceded_Payments_PreProd_OrigCurr AS Ceded_Payments_PreProd_OrigCurr ,
Ceded_Payments_PreProd_USD AS Ceded_Payments_PreProd_USD ,
Ceded_Payments_Premium_USD  + Ceded_Payments_PreProd_USD AS Variance_USD
FROM
Premium_Ceded_Payments p 
LEFT JOIN Prepod_Ceded_Payments e ON LTRIM(RTRIM(p.claim)) =e.clm_mstr_ref COLLATE Latin1_General_CI_AI AND 1=1 



