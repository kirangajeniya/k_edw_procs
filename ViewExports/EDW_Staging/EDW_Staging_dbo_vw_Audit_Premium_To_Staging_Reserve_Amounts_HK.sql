

CREATE VIEW [dbo].[vw_Audit_Premium_To_Staging_Reserve_Amounts_HK]
AS

WITH 
Premium_Reserve_Amounts
AS
(
SELECT LTRIM(RTRIM(c.claim)) AS claim  , ISNULL(SUM(res_r),0) AS Premium_Reserves 
FROM
aw_src.premium_hongkong.clm100 c 
JOIN aw_src.premium_hongkong.Clm120 cl ON c.claim = cl.claim
JOIN AW_SRC.premium_hongkong.claim_reserves cr ON cl.claim = cr.claim
                                                              AND cl.clmant = cr.clmant
                                                              AND cl.clitem = cr.clitem    
WHERE
1=1
GROUP BY c.claim
),

Staging_Reserve_Amounts
AS 
(
SELECT
clm.CLM_MST_REF, SUM(CAST(MVMT_AMT AS NUMERIC(17,2))) AS Reserve_Amounts_Staging
FROM
 EDW_Staging.dbo.stg_clm_tds_Claims_premium  tds 
JOIN  EDW_Staging.dbo.stg_clm_cbe_claim_premium clm ON tds.clm_cd = clm.clm_cd
WHERE  CLM_TRN_AMT_CD = '1'  AND tds.RI_ATTCH_SQ = '-9999' AND tds.source_key = 7 
AND loaded_by_sub_query = 5
GROUP BY clm.clm_mst_ref
)
SELECT
p.claim AS Claim_Code,
Premium_Reserves AS Premium_Reserves,
s.Reserve_Amounts_Staging AS  Movement_Amounts_Staging,
Premium_Reserves -  s.Reserve_Amounts_Staging AS  Reserve_Amounts_Difference
FROM
Premium_Reserve_Amounts p 
LEFT JOIN Staging_Reserve_Amounts s ON 1=1 AND p.claim = s.clm_mst_ref
                                                            

