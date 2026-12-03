
CREATE VIEW [dbo].[EDW_CLM_Master_Totals]
AS
SELECT DISTINCT 
                      claim.clm_key, claim.status_flg, claim.rpt_ofc_cd, claim.rpt_ofc_nm, claim.trty_key, claim.claim_type_cd, claim.claim_type_text, uw.division_nm, 
                      uw.trty_no, uw.trty_nm, SUM(claim.indmnty_amt + claim.xpns_amt + claim.delta_ac_rsrvs + claim.delta_lae_rsrvs + claim.trc_xpns)
                      AS [Change in Total Incurred], 
indmnty_amt=SUM(claim.indmnty_amt ),
xpns_amt=SUM(claim.xpns_amt),
delta_ac_rsrvs=SUM(claim.delta_ac_rsrvs ),
delta_lae_rsrvs=SUM(claim.delta_lae_rsrvs ),
trc_xpns=SUM(claim.trc_xpns),
CASE WHEN claim.rpt_ofc_nm IN ('International', 'Zurich') AND claim_type_cd = 'P' AND 
                      SUM(claim.indmnty_amt + claim.xpns_amt + claim.delta_ac_rsrvs + claim.delta_lae_rsrvs + claim.trc_xpns) 
                      < 2.99 THEN '1' WHEN claim.rpt_ofc_nm NOT IN ('International', 'Zurich') AND claim_type_cd = 'P' AND 
                      SUM(claim.indmnty_amt + claim.xpns_amt + claim.delta_ac_rsrvs + claim.delta_lae_rsrvs + claim.trc_xpns) 
                      = 1 THEN '1' WHEN claim.rpt_ofc_nm IN ('International', 'Zurich') AND claim_type_cd = 'P' AND 
                      SUM(claim.indmnty_amt + claim.xpns_amt + claim.delta_ac_rsrvs + claim.delta_lae_rsrvs + claim.trc_xpns) 
                      < 8 THEN '3' WHEN claim.rpt_ofc_nm NOT IN ('International', 'Zurich') AND claim_type_cd = 'P' AND 
                      SUM(claim.indmnty_amt + claim.xpns_amt + claim.delta_ac_rsrvs + claim.delta_lae_rsrvs + claim.trc_xpns) 
                      = 3 THEN '3' WHEN claim_type_cd = 'P' AND 
                      SUM(claim.indmnty_amt + claim.xpns_amt + claim.delta_ac_rsrvs + claim.delta_lae_rsrvs + claim.trc_xpns) IS NULL 
                      THEN 'X' WHEN claim_type_cd = 'P' AND SUM(claim.indmnty_amt + claim.xpns_amt + claim.delta_ac_rsrvs + claim.delta_lae_rsrvs + claim.trc_xpns) 
                      = 0 THEN 'X' WHEN claim_type_cd = 'P' AND claim.rpt_ofc_nm IN ('International', 'Zurich') AND claim.status_flg = 'O' AND 
                      SUM(claim.indmnty_amt + claim.xpns_amt + claim.delta_ac_rsrvs + claim.delta_lae_rsrvs + claim.trc_xpns) 
                      >= 8 THEN 'X' WHEN claim_type_cd = 'P' AND claim.rpt_ofc_nm NOT IN ('International', 'Zurich') AND claim.status_flg = 'O' AND 
                      SUM(claim.indmnty_amt + claim.xpns_amt + claim.delta_ac_rsrvs + claim.delta_lae_rsrvs + claim.trc_xpns) 
                      > 3 THEN 'X' ELSE 'FALSE' END AS PRE_MARKER
FROM         dbo.EDW_CLM_Master AS claim INNER JOIN
                      (select distinct trty_key, division_nm, trty_no, trty_nm from dbo.EDW_UW_01General) uw ON uw.trty_key = claim.trty_key
GROUP BY claim.clm_key, claim.status_flg, claim.rpt_ofc_cd, claim.rpt_ofc_nm, claim.trty_key, claim.claim_type_cd, claim.claim_type_text, uw.division_nm, 
                      uw.trty_no, uw.trty_nm

