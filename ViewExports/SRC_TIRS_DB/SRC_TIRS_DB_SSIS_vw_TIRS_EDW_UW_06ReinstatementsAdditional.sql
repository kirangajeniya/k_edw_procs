
CREATE VIEW [SSIS].[vw_TIRS_EDW_UW_06ReinstatementsAdditional]
AS
SELECT     SectionBase.trty_nm, SectionBase.trty_key, SectionBase.trty_no, SectionBase.und_yr, SectionBase.section_key, SectionBase.section_no, 
                      trty_reinstmt.no_reinstmt, trty_reinstmt.free_flg, trty_reinstmt.time_flg, trty_reinstmt.min_pct, trty_reinstmt.amt_flg, trty_reinstmt.prem_pct, 
                      trty_reinstmt.brkr_pct, addl_prem.seq_no, addl_prem.pay_as_cd, addl_prem.pay_amt, addl_prem.pay_pct, addl_prem.extra_cond
FROM         dbo.EDW_UW_SectionBase SectionBase LEFT OUTER JOIN
                      dbo.trty_reinstmt trty_reinstmt ON SectionBase.trty_key = trty_reinstmt.trty_key AND 
                      SectionBase.section_key = trty_reinstmt.section_key LEFT OUTER JOIN
                      dbo.trty_addl_prem addl_prem ON SectionBase.trty_key = addl_prem.trty_key AND SectionBase.section_key = addl_prem.section_key


