



CREATE VIEW SSIS.[vw_TIRS_EDW_UW_01General] as
SELECT     trty_master.trty_key, trty_master.trty_no, trty_master.und_yr, trty_master.trty_nm, trty_submis.submis_key, 
                      trty_master.clm_rpt_flg, trty_master.trty_or_fac_flg, 
                      CASE trty_master.trty_or_fac_flg WHEN 'T' THEN 'Treaty' ELSE 'FAC' END AS trty_or_fac_text, trty_master.group_key, 
                      sub_dept_cds.division_nm, sub_dept_cds.dept_nm, trty_master.sub_dept_key, sub_dept_cds.sub_dept_nm, 
                      trty_master.und_id_orig, users_origuw.full_name AS orig_uw, trty_master.und_id_current, users_curruw.full_name AS curr_uw, 
                      trty_master.country_cd, country.desc_txt AS country_text, trty_master.exposure_cd, exposure_cds.exposure_nm, 
                      trty_master.base_curr_cd, trty_master.rpt_ofc_cd, rpt_ofc.rpt_ofc_nm, trty_master.version_no, 
                      trty_master.status_flg, 
                      CASE trty_master.status_flg WHEN 'A' THEN 'Active' WHEN 'C' THEN 'Cancelled' ELSE 'Temporary' END AS status_text, 
                      trty_master.create_dt, trty_master.touch_dt, trty_master.touch_id, users_touch.full_name AS touch_name, 
                      trty_master.assumed_ceded_flg, trty_master.pro_xol_flg, trty_master.new_renew_flg, trty_master.auth_ln_pct, 
                      trty_master.estim_sign_ln_pct, trty_master.actual_sign_pct, trty_master.assoc_trty_no, trty_master.us_coast_flg, 
                      trty_master.priority_cd, priority_cds.desc_txt AS priority_text, trty_master.y2k_expo_cd, y2k_expo_cds.desc_txt AS y2k_expo_text, 
                      trty_master.workers_comp_flg, trty_master.actuarial_flg, trty_master.inuring_reins_flg, trty_master.uep_calc_flg, 
                      trty_master.ale_cut_flg, trty_master.qc_reviewed_flg, trty_master.accommod_bus_flg, 
                      trty_master.unusual_loss_flg, trty_master.trc_lead_flg, trty_master.lead_co_nm, trty_master.retro_trty_pct, 
                      trty_master.retro_fac_pct, trty_master.accum_risk_cd, accum_risk.desc_txt AS accum_risk_text, trty_master.vat_cd, 
                      vat_cds.desc_txt AS vat_text, trty_master.trc_co_part_pct, trty_master.total_retro_pct, trty_master.total_primary_pct, 
                      trty_master.lirma_ref_no, trty_master.lirma_psac_no, trty_master.lirma_flg, trty_master.lloyds_box_flg, 
                      trty_master.slip_order_sign_ln, trty_master.slip_order_pct, trty_master.terror_expo_cd, expo_cds.desc_txt AS expo_text, 
                      trty_master.defined_acts_cd, defined_acts.desc_txt AS defined_acts_text, trty_master.nbc_exposure_cd, 
                      nbc_expo_cds.desc_txt AS nbc_text, trty_master.dwngrd_clause_flg, trty_master.dwngrd_rating_cd, 
                      trty_master.dwngrd_two_way_flg, trty_master.dwngrd_thresh_cd, trty_master.dwngrd_period_cd, 
                      trty_master.dwngrd_action_cd, [EDW_UW_07SectionRecapCalcs].tot_trc_estim_prem_us, 
[EDW_UW_07SectionRecapCalcs].tot_trc_limit_us, 
CASE WHEN tot_trc_limit_us > 0 THEN [tot_trc_estim_prem_us] / [tot_trc_limit_us] * 100 ELSE 0 END AS rt_on_line,
--                      [tot_trc_estim_prem_us] / [tot_trc_limit_us] * 100 AS rt_on_line, 
CASE WHEN tot_trc_estim_prem_us >0 THEN [tot_trc_limit_us] / [tot_trc_estim_prem_us] ELSE 0 END AS payback
--[tot_trc_limit_us] / [tot_trc_estim_prem_us] AS payback
FROM         (((((((((((((((trty_master LEFT JOIN
                      xrf_sub_dept_cds AS sub_dept_cds ON trty_master.sub_dept_key = sub_dept_cds.sub_dept_key) LEFT JOIN
                      sec_users AS users_origuw ON trty_master.und_id_orig = users_origuw.employee_key) LEFT JOIN
                      sec_users AS users_curruw ON trty_master.und_id_current = users_curruw.employee_key) LEFT JOIN
                      xrf_country AS country ON trty_master.country_cd = country.country_cd) LEFT JOIN
                      xrf_exposure_cds AS exposure_cds ON trty_master.exposure_cd = exposure_cds.exposure_cd) LEFT JOIN
                      xrf_rpt_ofc AS rpt_ofc ON trty_master.rpt_ofc_cd = rpt_ofc.rpt_ofc_cd) LEFT JOIN
                      sec_users AS users_touch ON trty_master.touch_id = users_touch.employee_key) LEFT JOIN
                      xrf_priority_cds AS priority_cds ON trty_master.priority_cd = priority_cds.priority_cd) LEFT JOIN
                      xrf_accum_risk AS accum_risk ON trty_master.accum_risk_cd = accum_risk.accum_risk_cd) LEFT JOIN
                      xrf_vat_cds AS vat_cds ON trty_master.vat_cd = vat_cds.vat_cd) LEFT JOIN
                      xrf_y2k_expo_cds AS expo_cds ON trty_master.terror_expo_cd = expo_cds.y2k_expo_cd) LEFT JOIN
                      xrf_defined_acts AS defined_acts ON trty_master.defined_acts_cd = defined_acts.defined_acts_cd) LEFT JOIN
                      xrf_y2k_expo_cds AS nbc_expo_cds ON trty_master.nbc_exposure_cd = nbc_expo_cds.y2k_expo_cd) LEFT JOIN
                      xrf_y2k_expo_cds AS y2k_expo_cds ON trty_master.y2k_expo_cd = y2k_expo_cds.y2k_expo_cd) LEFT JOIN
                      trty_submis AS trty_submis ON (trty_master.und_yr = trty_submis.renew_und_yr) AND 
                      (trty_master.trty_no = trty_submis.renew_trty_no)) LEFT JOIN
                      [dbo].[EDW_UW_07SectionRecapCalcs] [EDW_UW_07SectionRecapCalcs] ON trty_master.trty_key = [EDW_UW_07SectionRecapCalcs].trty_key

WHERE trty_master.status_flg <> 'T'




