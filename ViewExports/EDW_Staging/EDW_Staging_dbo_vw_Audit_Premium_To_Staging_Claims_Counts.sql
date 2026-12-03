
CREATE VIEW [dbo].[vw_Audit_Premium_To_Staging_Claims_Counts] 
AS

WITH 
Premium_Claim
AS
(
SELECT    
m.policy + '_'+ CAST(m.rencnt AS VARCHAR(2)) AS Policy_Premium,
COUNT(distinct m.claim) AS Claim_Count_Premium
FROM
aw_src.premium_singapore.clm100 m
JOIN aw_src.premium_singapore.clm120 r ON (m.claim = r.claim)
WHERE
1=1
AND  m.branch = 'SB'
GROUP BY
m.policy , 
m.rencnt
),
Staging_Claim
AS (
SELECT
p.mstr_plcy_cd AS Policy_Staging,
COUNT(DISTINCT p.CLM_MST_REF) AS Claim_Count_Staging
FROM
edw_staging.[dbo].[STG_CLM_CBE_Claim_premium] p WHERE source_key = 5 
GROUP BY
p.mstr_plcy_cd)

SELECT
Policy_Premium,
Claim_Count_Premium,
Claim_Count_Staging,
Claim_Count_Premium - Claim_Count_Staging AS Count_Diff
FROM
Premium_Claim p 
LEFT JOIN Staging_Claim e ON (p.policy_premium = e.Policy_Staging)



