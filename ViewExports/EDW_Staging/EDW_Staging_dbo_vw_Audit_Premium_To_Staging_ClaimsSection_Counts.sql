
CREATE VIEW  [dbo].[vw_Audit_Premium_To_Staging_ClaimsSection_Counts]
AS

WITH 
Premium_Claim
AS
(
SELECT COUNT(clm120.claim) AS Claim_Section_Premium_Count 
FROM aw_src.premium_singapore.clm120 JOIN aw_src.premium_singapore.clm100 ON aw_src.premium_singapore.clm120.claim = aw_src.premium_singapore.clm100.claim
WHERE clm100.branch = 'SB'
),
Staging_Claim
AS (
SELECT
COUNT(DISTINCT SECT_CD) AS Claims_Section_Count_Staging
FROM
edw_staging.[dbo].[STG_CLM_CBE_ClaimsSection_premium] p WHERE source_key = 5
)
SELECT
Claim_Section_Premium_Count AS Claim_Section_Premium,
Claims_Section_Count_Staging AS Claims_Section_Count_Staging,
Claim_Section_Premium_Count - Claims_Section_Count_Staging AS Count_Diff
FROM
Premium_Claim p 
LEFT JOIN Staging_Claim e ON 1=1


