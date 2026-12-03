
create view [SSIS].[vw_TIRS_EDW_UW_LossLimit] as
SELECT     trty_loss_limit.trty_key, MAX(trty_loss_limit.section_key) AS max_section, 
                      CASE WHEN section_key = 0 THEN 'N' ELSE 'Y' END AS losslimit_section_flg
FROM         trty_loss_limit
GROUP BY trty_loss_limit.trty_key, CASE WHEN section_key = 0 THEN 'N' ELSE 'Y' END


