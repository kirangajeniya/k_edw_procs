
CREATE VIEW [SSIS].[vw_TIRS_EDW_UW_09_IBNR_UltimatePremium]
AS
SELECT     dbo.EDW_UW_01General.trty_key AS trty_key_contract, dbo.EDW_UW_01General.trty_no, dbo.EDW_UW_01General.und_yr, 
                      dbo.EDW_UW_01General.trty_nm, dbo.m_detl_oc.*
FROM         dbo.m_detl_oc INNER JOIN
                      dbo.EDW_UW_01General ON dbo.m_detl_oc.trty_key = dbo.EDW_UW_01General.trty_key
WHERE     (dbo.m_detl_oc.pr_cls_cd = 0)


