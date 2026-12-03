
CREATE VIEW   [dbo].[vw_Audit_Premium_To_Staging_Claims_Payments_HK]
AS

WITH 
Premium_Gross_Payments
AS
(
SELECT                                        
LTRIM(RTRIM(clm130.claim)) AS claim  , SUM(net_d) AS Gross_Payments_Premium
FROM
 AW_SRC.premium_hongkong.clm100
                        JOIN AW_SRC.premium_hongkong.Clm120 ON AW_SRC.premium_hongkong.clm100.claim = AW_SRC.premium_hongkong.Clm120.claim
                       
					    JOIN AW_SRC.premium_hongkong.Clm130 ON AW_SRC.premium_hongkong.Clm120.claim = AW_SRC.premium_hongkong.Clm130.claim
                                                              AND AW_SRC.premium_hongkong.Clm120.clmant = AW_SRC.premium_hongkong.Clm130.clmant
                                                              AND AW_SRC.premium_hongkong.Clm120.clitem = AW_SRC.premium_hongkong.Clm130.clitem
GROUP BY clm130.claim 
),
Staging_Gross_Payments
AS (
SELECT
clm.clm_mst_ref , SUM(CAST(TRANS_AMT AS NUMERIC(17,2))) AS Gross_Payments_Staging
FROM
 EDW_Staging.dbo.stg_clm_tds_Claims_premium  tds 
 JOIN EDW_Staging..[STG_CLM_CBE_Claim_premium] clm ON tds.clm_cd = clm.clm_cd 
WHERE tds.RI_ATTCH_SQ = '-9999' AND tds.CLM_TRN_AMT_CD = 1 AND RI_PLCY_CD = '-9999' AND tds.source_key = 7 AND tds.OUTSNG_PAYMNT = 1 
GROUP BY clm.clm_mst_ref 
)
SELECT
p.claim , 
Gross_Payments_Premium AS Gross_Payments_Premium ,
Gross_Payments_Staging AS  Gross_Payments_Staging,
Gross_Payments_Premium -  Gross_Payments_Staging AS Count_Diff
FROM
Premium_Gross_Payments p 
LEFT JOIN Staging_Gross_Payments e ON LTRIM(RTRIM(p.claim)) = e.clm_mst_ref



