
CREATE VIEW [SSIS].[vw_TIRS_EDW_UW_SectionBase]
AS
SELECT     TOP 100 PERCENT dbo.trty_master.trty_key, dbo.trty_master.trty_no, dbo.trty_master.und_yr, 
                      dbo.trty_master.trty_nm, ISNULL(MAX(trty_lob.prem_pct), 0) AS MaxOfprem_pct, MAX(trty_lob.lob_cd) AS lob_cd, sec.section_key, 
                      sec.section_no, dbo.trty_master.base_curr_cd

FROM         dbo.trty_section sec INNER JOIN
                      dbo.trty_lob trty_lob ON sec.section_key = trty_lob.section_key AND sec.trty_key = trty_lob.trty_key INNER JOIN
                      dbo.xrf_lob_cds xrf_lob_cds ON trty_lob.lob_cd = xrf_lob_cds.lob_cd INNER JOIN
                      dbo.trty_master ON sec.trty_key = dbo.trty_master.trty_key
GROUP BY sec.section_key, sec.section_no, dbo.trty_master.trty_key, dbo.trty_master.trty_no, dbo.trty_master.trty_nm, 
                      dbo.trty_master.und_yr, dbo.trty_master.base_curr_cd
ORDER BY dbo.trty_master.trty_no, dbo.trty_master.und_yr, sec.section_no
