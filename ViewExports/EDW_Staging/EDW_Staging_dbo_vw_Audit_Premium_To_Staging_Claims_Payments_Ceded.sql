
CREATE VIEW [dbo].[vw_Audit_Premium_To_Staging_Claims_Payments_Ceded] 
AS

WITH 
Premium_Ceded_Payments
AS
(
SELECT  LTRIM(RTRIM(c.claim)) AS claim  , SUM(ramt) Ceded_Payments_Premium  FROM
 AW_SRC.premium_singapore.clm100 c 
                        JOIN AW_SRC.premium_singapore.Clm120 cl  ON c.claim = cl.claim
					    JOIN AW_SRC.premium_singapore.Clm301  ON  cl.claim  = AW_SRC.premium_singapore.Clm301.claim
                                                              AND cl.clmant = AW_SRC.premium_singapore.Clm301.clmant
                                                              AND cl.clitem = AW_SRC.premium_singapore.Clm301.clitem
WHERE
c.branch = 'SB'
GROUP BY c.claim
),
Staging_Ceded_Payments
AS (
SELECT
clm.CLM_MST_REF,SUM(CAST(TRANS_AMT AS numeric(17,2) )) AS Ceded_Payments_Staging
FROM
 EDW_Staging.dbo.stg_clm_tds_Claims_premium  tds 
 JOIN  EDW_Staging.dbo.STG_CLM_CBE_Claim_premium clm ON tds.clm_cd = clm.clm_cd
WHERE  CLM_TRN_AMT_CD = '2' AND tds.RI_ATTCH_SQ = '001'
AND (SUBSTRING(CLM_TRN_HDR_CD, CHARINDEX('-',CLM_TRN_HDR_CD, 1)+1,
                                          1) = 'P' OR SUBSTRING(CLM_TRN_HDR_CD, CHARINDEX('-',CLM_TRN_HDR_CD, 1)+1,
                                          1) = '0') AND tds.source_key = 5 
GROUP BY clm.CLM_MST_REF
)
SELECT
p.claim AS Claim_Code,
Ceded_Payments_Premium AS Ceded_Payments_Premium ,
Ceded_Payments_Staging AS  Ceded_Payments_Staging,
Ceded_Payments_Premium  - Ceded_Payments_Staging  AS Amount_Diff

FROM
Premium_Ceded_Payments p 
LEFT JOIN Staging_Ceded_Payments e ON LTRIM(RTRIM(p.claim)) =e.clm_mst_ref AND 1=1



