
CREATE VIEW [SSIS].[vw_TIRS_EDW_UW_07SectionRecapCalcs]
AS
SELECT     dbo.trty_master.trty_nm, dbo.trty_master.trty_key, dbo.trty_master.trty_no, dbo.trty_master.und_yr, 
                      SUM(sec_recap.trc_estim_prem_us) AS tot_trc_estim_prem_us, SUM(sec_recap.trc_limit_us) AS tot_trc_limit_us
FROM         dbo.trty_master INNER JOIN
                      dbo.trty_section_recap sec_recap INNER JOIN
                      dbo.trty_section sec ON sec_recap.section_key = sec.section_key INNER JOIN
                      dbo.trty_lob trty_lob ON sec.section_key = trty_lob.section_key INNER JOIN
                      dbo.xrf_lob_cds lob_cds ON trty_lob.lob_cd = lob_cds.lob_cd ON dbo.trty_master.trty_key = trty_lob.trty_key AND 
                      dbo.trty_master.trty_key = sec_recap.trty_key INNER JOIN
                      dbo.trty_premium premium ON sec.section_key = premium.section_key AND 
                      dbo.trty_master.trty_key = premium.trty_key INNER JOIN
                      dbo.EDW_UW_SectionBase SectionMasterUnion ON dbo.trty_master.trty_key = SectionMasterUnion.trty_key AND 
                      sec.section_key = SectionMasterUnion.section_key AND trty_lob.lob_cd = SectionMasterUnion.lob_cd LEFT OUTER JOIN
                      dbo.xrf_subj_prem_cds subj_prem_cds ON dbo.trty_master.subject_prem_cd = subj_prem_cds.subj_prem_cd LEFT OUTER JOIN
                      dbo.xrf_trty_type_cds trty_type_cds ON sec.trty_type_cd = trty_type_cds.trty_type_cd LEFT OUTER JOIN
                      dbo.xrf_cal_freq cal_freq ON dbo.trty_master.deposit_freq_cd = cal_freq.cal_freq_cd
GROUP BY dbo.trty_master.trty_nm, dbo.trty_master.trty_key, dbo.trty_master.trty_no, dbo.trty_master.und_yr


