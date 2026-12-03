

CREATE VIEW [SSIS].[vw_TIRS_EDW_UW_04Acct]
AS
SELECT     TOP 100 PERCENT dbo.trty_master.trty_nm, dbo.trty_master.trty_key, dbo.trty_master.trty_no, 
                      dbo.trty_master.und_yr, sec_recap.section_key, sec.section_no, sec.program_nm, dbo.trty_master.deposit_freq_cd, 
                      cal_freq.desc_txt AS deposit_freq_text, sec.trty_type_cd, trty_type_cds.desc_txt AS trty_type_text, sec.prem_adj_dt, 
                      dbo.trty_master.report_days, dbo.trty_master.remit_days, dbo.trty_master.num_of_installs, premium.curr_cd, 
                      premium.deposit_prem_amt, premium.flat_min_prem_amt, dbo.trty_master.confirm_days, dbo.trty_master.premium_warranty, 
                      dbo.trty_master.subject_prem_cd, subj_prem_cds.desc_txt AS subject_premium_text, dbo.trty_master.gross_up_prem_pct, 
                      dbo.trty_limit.accum_lmt_flg, dbo.trty_limit.ceding_co_lmt, dbo.trty_limit.lmt_amt, dbo.trty_limit.lmt_pct, 
                      dbo.trty_limit.max_cession_amt, dbo.trty_limit.part_of_amt, dbo.trty_limit.pml_amt, 
                      dbo.trty_limit.principl_aggregate, dbo.trty_limit.principle_warranty, dbo.trty_limit.retention_amt, 
                      dbo.trty_limit.retention_pct, dbo.trty_limit.subject_amt, dbo.trty_limit.trc_pml_amt, dbo.trty_limit.trc_trty_lmt, 
                      dbo.trty_limit.work_prog_warranty, dbo.trty_limit.curr_cd AS curr_cd_limit, dbo.trty_master.annl_loss_rsrv_flg
FROM         dbo.trty_master INNER JOIN
                      dbo.trty_section_recap sec_recap INNER JOIN
                      dbo.trty_section sec ON sec_recap.section_key = sec.section_key INNER JOIN
                      dbo.trty_lob trty_lob ON sec.section_key = trty_lob.section_key INNER JOIN
                      dbo.xrf_lob_cds lob_cds ON trty_lob.lob_cd = lob_cds.lob_cd ON dbo.trty_master.trty_key = sec_recap.trty_key AND 
                      dbo.trty_master.trty_key = trty_lob.trty_key INNER JOIN
                      dbo.EDW_UW_SectionBase SectionMasterUnion ON trty_lob.lob_cd = SectionMasterUnion.lob_cd AND 
                      sec.section_key = SectionMasterUnion.section_key AND dbo.trty_master.trty_key = SectionMasterUnion.trty_key AND 
                      sec.trty_key = SectionMasterUnion.trty_key LEFT OUTER JOIN
                      dbo.trty_premium premium ON SectionMasterUnion.base_curr_cd = premium.curr_cd AND 
                      dbo.trty_master.trty_key = premium.trty_key AND sec.section_key = premium.section_key LEFT OUTER JOIN
                      dbo.trty_limit ON SectionMasterUnion.base_curr_cd = dbo.trty_limit.curr_cd AND 
                      sec.section_key = dbo.trty_limit.section_key AND dbo.trty_master.trty_key = dbo.trty_limit.trty_key LEFT OUTER JOIN
                      dbo.xrf_subj_prem_cds subj_prem_cds ON dbo.trty_master.subject_prem_cd = subj_prem_cds.subj_prem_cd LEFT OUTER JOIN
                      dbo.xrf_trty_type_cds trty_type_cds ON sec.trty_type_cd = trty_type_cds.trty_type_cd LEFT OUTER JOIN
                      dbo.xrf_cal_freq cal_freq ON dbo.trty_master.deposit_freq_cd = cal_freq.cal_freq_cd
ORDER BY dbo.trty_master.trty_no, dbo.trty_master.und_yr, sec.section_no



