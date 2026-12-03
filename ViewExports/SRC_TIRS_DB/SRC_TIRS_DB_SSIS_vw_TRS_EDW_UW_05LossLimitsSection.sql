

CREATE VIEW [SSIS].[vw_TRS_EDW_UW_05LossLimitsSection]
AS
SELECT     dbo.trty_master.trty_nm, dbo.trty_master.trty_key, dbo.trty_master.trty_no, dbo.trty_master.und_yr, 
                      sec_recap.section_key, sec.section_no, sec.program_nm, sec.trty_type_cd, trty_type_cds.desc_txt AS trty_type_text, 
                      EDW_UW_LossLimit.losslimit_section_flg, loss_limit_treaty.aggr_lmt_flg, loss_limit_treaty.aggr_lmt_amt, loss_limit_treaty.aggr_lmt_pct, 
                      loss_limit_treaty.aggr_lmt_cd, loss_limit_treaty.aggr_lmt_amt AS aggr_lmt_amt_100, 
                      loss_limit_treaty.aggr_lmt_amt * (dbo.trty_master.actual_sign_pct / 100) AS aggr_lmt_amt_awac, loss_limit_treaty.occ_lmt_flg, 
                      loss_limit_treaty.occ_lmt_amt, loss_limit_treaty.occ_lmt_pct, loss_limit_treaty.occ_lmt_cd, loss_limit_treaty.occ_lmt_amt AS occ_lmt_amt_100, 
                      loss_limit_treaty.occ_lmt_amt * dbo.trty_master.actual_sign_pct / 100 AS occ_lmt_amt_awac, loss_limit_treaty.annl_aggr_lmt_flg, 
                      loss_limit_treaty.annl_aggr_lmt_amt, loss_limit_treaty.annl_aggr_lmt_pct, loss_limit_treaty.annl_aggr_lmt_cd, 
                      loss_limit_treaty.annl_aggr_lmt_amt AS annl_aggr_lmt_amt_100, 
                      loss_limit_treaty.annl_aggr_lmt_amt * dbo.trty_master.actual_sign_pct / 100 AS annl_aggr_lmt_amt_awac, loss_limit_treaty.cap_lrat_flg, 
                      loss_limit_treaty.cap_lrat_amt, loss_limit_treaty.cap_lrat_pct, loss_limit_treaty.cap_lrat_cd, loss_limit_treaty.cap_lrat_amt AS cap_lrat_amt_100, 
                      loss_limit_treaty.cap_lrat_amt * dbo.trty_master.actual_sign_pct / 100 AS cap_lrat_amt_awac, loss_limit_treaty.franchise_min_amt, 
                      loss_limit_treaty.franchise_max_amt, loss_limit_treaty.franchise_est_amt, loss_limit_treaty.warranty_risk_no, loss_limit_treaty.warranty_indust, 
                      loss_limit_treaty.corr_lrat_beg, loss_limit_treaty.corr_lrat_end, loss_limit_treaty.corr_xch_rt_beg, loss_limit_treaty.corr_xch_rt_end, 
                      loss_limit_treaty.cedco_takeback_pct, loss_limit_treaty.part_lrat_beg, loss_limit_treaty.part_lrat_end, loss_limit_treaty.part_cedco_takeback_pct, 
                      loss_limit_treaty.xpl_in_lmt_flg, loss_limit_treaty.xpl_amt, loss_limit_treaty.xpl_pct, loss_limit_treaty.xpl_annl_aggr_amt, 
                      loss_limit_treaty.eco_in_lmt_flg, loss_limit_treaty.eco_amt, loss_limit_treaty.eco_pct, loss_limit_treaty.eco_annl_aggr_amt, 
                      loss_limit_treaty.index_no, loss_limit_treaty.index_dt, loss_limit_treaty.index_nm, loss_limit_treaty.index_curr, loss_limit_treaty.index_type, 
                      loss_limit_treaty.idx_txt
FROM         dbo.trty_master INNER JOIN
                      dbo.trty_section_recap sec_recap INNER JOIN
                      dbo.trty_section sec ON sec_recap.section_key = sec.section_key ON dbo.trty_master.trty_key = sec_recap.trty_key INNER JOIN
                      dbo.EDW_UW_LossLimit EDW_UW_LossLimit ON dbo.trty_master.trty_key = EDW_UW_LossLimit.trty_key INNER JOIN
                      dbo.EDW_UW_SectionBase SectionMaster_Union ON dbo.trty_master.trty_key = SectionMaster_Union.trty_key AND 
                      sec.section_key = SectionMaster_Union.section_key INNER JOIN
                      dbo.trty_lob trty_lob ON sec.section_key = trty_lob.section_key AND dbo.trty_master.trty_key = trty_lob.trty_key AND 
                      SectionMaster_Union.lob_cd = trty_lob.lob_cd LEFT OUTER JOIN
                      dbo.trty_loss_limit loss_limit_treaty ON dbo.trty_master.trty_key = loss_limit_treaty.trty_key AND 
                      sec.section_key = loss_limit_treaty.section_key LEFT OUTER JOIN
                      dbo.xrf_trty_type_cds trty_type_cds ON sec.trty_type_cd = trty_type_cds.trty_type_cd
WHERE     (EDW_UW_LossLimit.losslimit_section_flg = 'Y')



