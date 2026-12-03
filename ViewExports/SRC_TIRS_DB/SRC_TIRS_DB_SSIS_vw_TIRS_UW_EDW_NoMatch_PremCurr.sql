

CREATE VIEW [SSIS].[vw_TIRS_UW_EDW_NoMatch_PremCurr]
AS
SELECT     TOP 100 PERCENT SectionMaster.trty_key, SectionMaster.trty_no, SectionMaster.und_yr, 
                      SectionMaster.trty_nm, SectionMaster.section_key, SectionMaster.section_no, 
                      SectionMaster.base_curr_cd, dbo.trty_premium.prem_key, dbo.trty_premium.curr_cd, 
                      SectionMaster.lob_cd
FROM         dbo.EDW_UW_SectionBase SectionMaster LEFT OUTER JOIN
                      dbo.trty_premium ON SectionMaster.section_key = dbo.trty_premium.section_key AND 
                      SectionMaster.trty_key = dbo.trty_premium.trty_key AND 
                      SectionMaster.base_curr_cd = dbo.trty_premium.curr_cd
WHERE     (dbo.trty_premium.prem_key IS NULL)
ORDER BY SectionMaster.trty_key, SectionMaster.trty_no, SectionMaster.und_yr, 
                      SectionMaster.section_no



