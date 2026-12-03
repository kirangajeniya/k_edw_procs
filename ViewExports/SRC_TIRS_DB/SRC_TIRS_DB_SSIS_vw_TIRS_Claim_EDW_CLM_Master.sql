



CREATE VIEW [SSIS].[vw_TIRS_Claim_EDW_CLM_Master]
AS
SELECT     claim.clm_key AS clm_key, claim.trty_key AS trty_key, claim.section_key AS section_key, claim.insured AS insured, claim.status_flg AS status_flg, 
                      claim.pol_frm_dt AS pol_frm_dt, claim.pol_to_dt AS pol_to_dt, claim.claim_type_cd AS claim_type_cd, claim_type_cds.desc_txt AS claim_type_text, 
                      claim.claimant AS claimant, claim.examiner AS examiner, users_examiner.full_name AS examiner_name, claim.ced_clm_ref AS ced_clm_ref, 
                      claim.lob_key AS lob_key, lob_cds.desc_txt AS lob_text, claim.brkr_clm_ref AS brkr_clm_ref, claim.clm_policy_cd AS clm_policy_cd, 
                      clm_policy_cds.desc_txt AS clm_policy_text, claim.loss_dt AS loss_dt, claim.nature_cd AS nature_cd, nature_cds.desc_txt AS nature_text, 
                      claim.injury_cd AS injury_cd, injury_cds.desc_txt AS injury_text, claim.rpt_dt AS rpt_dt, claim.alae_cd AS alae_cd, alae_cds.desc_txt AS alae_text, 
                      claim.underline_pol_lmt AS underline_pol_lmt, claim.loc AS loc, claim.curr_cd AS curr_cd, curr_names_clm.curr_nm AS clm_currency, 
                      claim.country_cd AS country_cd, country.desc_txt AS country_text, claim.county_cd AS county_cd, county_cds.desc_txt AS county_text, 
                      claim.state_cd AS state_cd, state_cds.state_nm AS state_nm, claim.city_nm AS city_nm, claim.zip_cd AS zip_cd, 
                      claim.liab_assess_cd AS liab_assess_cd, liab_assess.desc_txt AS liab_assess_text, claim.clm_final_disp_cd AS clm_final_disp_cd, 
                      clm_final_disp.desc_txt AS final_disp_text, claim.gross_settl_amt AS gross_settl_amt, claim.ced_settl_amt AS ced_settl_amt, 
                      claim.plaintiff_age AS plaintiff_age, claim.ced_close_dt AS ced_close_dt, claim.trial_yr AS trial_yr, claim.recovery_amt AS recovery_amt, 
                      claim.claim_no_old AS claim_no_old, claim.rpt_ofc_cd AS rpt_ofc_cd, rpt_ofc.rpt_ofc_nm AS rpt_ofc_nm, claim.touch_dt AS lastmod_dt, 
                      claim.touch_id AS lastmod_id, 
sec_users_lastmod.full_name AS lastmod_name,
claim.disputed_amt AS disputed_amt, claim.disputed_dt AS disputed_dt, 
                      claim.disputed_resol_amt AS disputed_resol_amt, claim.disputed_type AS disputed_type, disputed_types.desc_txt AS disputed_type_text, 
                      claim.disputed_status AS disputed_status, claim.disputed_reason_cd AS disputed_reason_cd, disp_reasons.desc_txt AS disputed_reason_text, 
                      claim.disputed_resoln_cd AS disputed_resoln_cd, disp_resolns.desc_txt AS disputed_resoln_text, claim.payee_br_key AS payee_br_key, 
                      claim.cms_id, claim.cms_manager, claim_xrefs.clm_group_key, dbo.trty_master.assumed_ceded_flg, claim_trans.acct_yr, 
                      claim_trans.entry_dt AS trx_entry_dt, claim_trans.curr_cd AS trx_curr_cd, claim_trans.trans_cd, trans_cds.desc_txt AS trans_text, 
                      claim_trans.indmnty_amt, claim_trans.xpns_amt, claim_trans.delta_rsrvs, claim_trans.delta_ac_rsrvs, claim_trans.delta_lae_rsrvs, 
                      claim_trans.trc_xpns, claim_trans.settl_amt, claim_trans.reinstmt_amt, claim_trans.brokerage, claim_trans.tax_on_prem, 
                      claim_trans.indmnty_amt_fgu, claim_trans.xpns_amt_fgu, claim_trans.delta_lae_rsrv_fgu, claim_trans.settl_curr_cd, claim_trans.reg_dt, 
                      claim_trans.recon_key, claim_trans.offset_trans_no, claim_trans.pymt_rqst_dt, claim_trans.curnt_xch_us_rt, claim_trans.lmt_xch_rt, 
                      claim_trans.ceded_trty_key, claim_trans.create_id, claim_trans.delta_rsrvs_fgu, claim_trans.touch_id, claim_trans.touch_dt, claim_trans.trans_key, 
                      claim_trans.gl_export_flg, claim_trans.gl_export_dt, claim_trans.system_source_txt, claim.parent_clm_key, claim_cat.cat_key, cat.cat_iso_cd, 
                      cat.cat_nm, cat.cat_desc, cat.cat_yr, cat.cat_from_dt, cat.cat_to_dt, trty_master.trty_no, trty_master.und_yr, 
                      indmnty_amt + xpns_amt + trc_xpns + delta_rsrvs + delta_ac_rsrvs + delta_lae_rsrvs AS chg_tot_incurred, 
                      xpns_amt + trc_xpns + indmnty_amt AS tot_paid, CASE WHEN claim_trans.trans_cd IN (5, 6, 7) THEN indmnty_amt ELSE 0 END AS trx_recov_amt, 
                      claim.create_dt AS clm_create_dt, claim.create_id AS clm_create_id, isnull(claim_notes.loss_desc,'Uncoded') AS loss_desc
FROM         xrf_disp_resolns disp_resolns RIGHT OUTER JOIN
                      trty_master RIGHT OUTER JOIN
                      xrf_liab_assess liab_assess RIGHT OUTER JOIN
                      xrf_clm_policy_cds clm_policy_cds RIGHT OUTER JOIN
                      sec_users users_examiner RIGHT OUTER JOIN
                      claim_trans claim_trans INNER JOIN
                      xrf_trans_cds trans_cds ON claim_trans.trans_cd = trans_cds.trans_cd RIGHT OUTER JOIN
                      claim claim LEFT OUTER JOIN
                      claim_notes claim_notes ON claim.clm_key = claim_notes.clm_key LEFT OUTER JOIN
                      xrf_rpt_ofc rpt_ofc ON claim.rpt_ofc_cd = rpt_ofc.rpt_ofc_cd LEFT OUTER JOIN
                      xrf_country country ON claim.country_cd = country.country_cd LEFT OUTER JOIN
                      xrf_claim_type_cds claim_type_cds ON claim.claim_type_cd = claim_type_cds.claim_type_cd LEFT OUTER JOIN
                      xrf_county_cds county_cds ON claim.county_cd = county_cds.county_cd ON claim_trans.clm_key = claim.clm_key LEFT OUTER JOIN
                      sec_users sec_users_lastmod ON claim.touch_id = sec_users_lastmod.employee_key LEFT OUTER JOIN
                      xrf_curr_names curr_names_clm ON claim.curr_cd = curr_names_clm.curr_cd ON 
                      users_examiner.employee_key = claim.examiner LEFT OUTER JOIN
                      xrf_injury_cds injury_cds ON claim.injury_cd = injury_cds.injury_cd ON 
                      clm_policy_cds.clm_policy_cd = claim.clm_policy_cd LEFT OUTER JOIN
                      xrf_nature_cds nature_cds ON claim.nature_cd = nature_cds.nature_cd LEFT OUTER JOIN
                      xrf_lob_cds lob_cds ON claim.lob_key = lob_cds.lob_cd LEFT OUTER JOIN
                      xrf_alae_cds alae_cds ON claim.alae_cd = alae_cds.alae_cd ON liab_assess.liab_assess_cd = claim.liab_assess_cd ON 
                      trty_master.trty_key = claim.trty_key LEFT OUTER JOIN
                      xrf_state_cds state_cds ON claim.state_cd = state_cds.state_cd LEFT OUTER JOIN
                      xrf_clm_final_disp clm_final_disp ON claim.clm_final_disp_cd = clm_final_disp.clm_final_disp_cd LEFT OUTER JOIN
                      xrf_disputed_types disputed_types ON claim.disputed_type = disputed_types.disputed_type LEFT OUTER JOIN
                      xrf_disp_reasons disp_reasons ON claim.disputed_reason_cd = disp_reasons.disputed_reason_cd ON 
                      disp_resolns.disputed_resoln_cd = claim.disputed_resoln_cd LEFT OUTER JOIN
                      claim_xrefs claim_xrefs ON claim.clm_key = claim_xrefs.clm_key LEFT OUTER JOIN
                      xrf_cat cat RIGHT OUTER JOIN
                      claim_cat claim_cat ON cat.cat_key = claim_cat.cat_key ON claim.clm_key = claim_cat.clm_key




