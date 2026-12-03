

CREATE VIEW [SSIS].[vw_TIRS_EDW_UW_SlidingScale]
AS
SELECT     dbo.EDW_UW_01General.trty_key, dbo.EDW_UW_01General.trty_no, dbo.EDW_UW_01General.und_yr, dbo.EDW_UW_01General.trty_nm, 
                      dbo.trty_acq_xpns.section_key, dbo.trty_slide_comm.sldg_comm_key, dbo.trty_slide_comm.acq_key, 
                      dbo.trty_slide_comm.comm_type_flg, dbo.trty_slide_comm.credit_attach_pt, dbo.trty_slide_comm.credit_carry_fwd, 
                      dbo.trty_slide_comm.deficit_attach_pt, dbo.trty_slide_comm.deficit_carry_fwd, dbo.trty_slide_comm.sldg_adj_freq_cd, 
                      dbo.trty_slide_comm.sldg_comm1_pct, dbo.trty_slide_comm.sldg_comm2_pct, dbo.trty_slide_comm.sldg_comm3_pct, 
                      dbo.trty_slide_comm.sldg_first_adj_dt, dbo.trty_slide_comm.sldg_final_adj_dt, dbo.trty_slide_comm.sldg_lrat1, 
                      dbo.trty_slide_comm.sldg_lrat2, dbo.trty_slide_comm.sldg_lrat3, dbo.trty_slide_comm.sldg_max_comm, 
                      dbo.trty_slide_comm.sldg_max_lrat, dbo.trty_slide_comm.sldg_min_comm, dbo.trty_slide_comm.sldg_min_lrat, 
                      dbo.trty_slide_comm.sldg_prem_basis_cd, dbo.trty_slide_comm.sldg_prov_comm, 
                      dbo.trty_slide_comm.sldg_pivot1_comm, dbo.trty_slide_comm.sldg_pivot2_comm, dbo.trty_slide_comm.sldg_pivot1_lrat, 
                      dbo.trty_slide_comm.sldg_pivot2_lrat, dbo.trty_slide_comm.sldg_no, dbo.trty_slide_comm.touch_id, 
                      dbo.trty_slide_comm.touch_dt, dbo.trty_slide_comm.ibnr_factor_0, dbo.trty_slide_comm.ibnr_factor_6, 
                      dbo.trty_slide_comm.ibnr_factor_12, dbo.trty_slide_comm.ibnr_factor_18, dbo.trty_slide_comm.ibnr_factor_24, 
                      dbo.trty_slide_comm.ibnr_factor_30, dbo.trty_slide_comm.ibnr_factor_36, dbo.trty_slide_comm.ibnr_factor_42,sec.section_no
FROM         dbo.trty_acq_xpns INNER JOIN
             dbo.trty_slide_comm ON dbo.trty_acq_xpns.acq_key = dbo.trty_slide_comm.acq_key 
            INNER JOIN dbo.trty_section sec ON dbo.trty_acq_xpns.section_key=sec.section_key---added by rmotiani 09/03/2009 to get section_no
			RIGHT OUTER JOIN dbo.EDW_UW_01General ON dbo.trty_slide_comm.trty_key = dbo.EDW_UW_01General.trty_key



