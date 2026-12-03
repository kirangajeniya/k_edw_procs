

CREATE VIEW [SSIS].[vw_TIRS_EDW_UW_ProfitCommission]
AS
SELECT     TOP 100 PERCENT dbo.EDW_UW_01General.trty_key, dbo.EDW_UW_01General.trty_no, dbo.EDW_UW_01General.und_yr, 
                      dbo.EDW_UW_01General.trty_nm, dbo.trty_pft_comm.acq_key, dbo.trty_acq_xpns.section_key, 
                      dbo.trty_pft_comm.pft_comm_type_flg, dbo.trty_pft_comm.pft_comm1_pct, dbo.trty_pft_comm.mgt_xpns1_pct, 
                      dbo.trty_pft_comm.mgt_xpns1_base_cd, dbo.trty_pft_comm.pft_first_adj_dt, dbo.trty_pft_comm.pft_final_adj_dt, 
                      dbo.trty_pft_comm.pft_adj_freq_cd,sec.section_no
FROM dbo.trty_acq_xpns 
INNER JOIN dbo.trty_pft_comm ON dbo.trty_acq_xpns.acq_key = dbo.trty_pft_comm.acq_key
INNER JOIN dbo.trty_section sec ON dbo.trty_acq_xpns.section_key=sec.section_key---added by rmotiani 09/03/2009 to get section_no
RIGHT OUTER JOIN dbo.EDW_UW_01General ON dbo.trty_pft_comm.trty_key = dbo.EDW_UW_01General.trty_key
ORDER BY dbo.EDW_UW_01General.trty_no, dbo.EDW_UW_01General.und_yr



