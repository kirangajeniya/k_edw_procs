





/*********************************************************************************************** 
VIEW   NAME        :	ri_risks_view
MIGRATED BY        :    EXODUS TOOL
MIGRATED ON        : 	23-12-2005
**********************************************************************************************/
CREATE VIEW [dbo].[ri_risks_view]

AS 
	SELECT 	a.r3_r_uwref AS uwref , 
			a.r3_r_uwref_orig , 
			a.r3_r_lvl AS lvl , 
			b.i1_c_obxprt AS bkr , 
			c.i1_t_shortname AS reassured , 
			a.r3_d_periodfr AS periodfr , 
			a.r3_d_periodto AS periodto , 
			a.r3_n_omr , 
			a.r3_t_slip_lead AS leader , 
			a.r3_c_sts AS status , 
			b.r3_p_ord AS ord , 
			b.r3_p_cnceded AS ceded , 
			a.r3_c_rclass AS audit , 
			a.r3_c_rclass AS rcc , 
			b.r3_r_repref AS bkr_uwref , 
			a.r3_d_s_created , 
			a.r3_d_sett_due , 
			a.r3_q_claims , 
			b.r3_p_sign AS signed , 
			b.r3_c_synd AS synd , 
			b.r3_n_year_account AS year_ac , 
			a.r3_p_rol , 
			e.r3_c_ccy AS lim_ccy , 
			e.r3_a_val1 AS limit , 
			e.r3_a_val2 AS excess , 
			e.r3_c_val1 AS limit_type , 
			f.r3_c_ccy AS prm_ccy , 
			f.r3_a_val1 AS prem , 
			f.r3_p_roe AS prem_roe , 
			g.r3_c_stcode1 AS policy_type , 
			h.r3_c_stcode2 AS period_type , 
			a.r3_c_prog , 
			i.r3_s_narr AS act_covered , 
			b.r3_r_bkr_ref1 , 
			b.r3_p_dedn , 
			j.r3_a_val2 AS total_reinst , 
			a.i3_n_omr , 
			a.r3_r_next_uwref , 
			a.r3_c_basis , 
			a.r3_r_riskkey , 
			a.r3_p_session , 
			a.r3_q_session , 
			k.r3_c_stcode1 AS cover , 
			l.r3_c_stcode1 AS class, 
			m.r3_c_stcode1 AS moa , 
			a.r3_r_grp_uwref ,
			null as m1_c_uwteam
	FROM 	dbo.r3_1_contract a , 
			dbo.r3_2_broker b , 
			dbo.i1_1_partnerxa c , 
			dbo.r3_3_values e , 
			dbo.r3_3_values f , 
			dbo.r3_4_stats g , 
			dbo.r3_4_stats h , 
			dbo.r3_9_narr i , 
			dbo.r3_3_values j , 
			dbo.r3_4_stats k , 
			dbo.r3_4_stats l, 
			dbo.r3_4_stats m 
	WHERE 	a.r3_n_omr = b.r3_n_omr AND 
			a.r3_n_omr = e.r3_n_omr AND 
			e.r3_c_val = '52' AND 
			e.r3_n_val_seq = 1 AND 
			a.r3_n_omr = f.r3_n_omr AND 
			f.r3_c_val = '54' AND 
			f.r3_n_val_seq = 1 AND 
			a.r3_c_obx_reassured = c.i1_c_obxprt AND 
			g.r3_n_omr = a.r3_n_omr AND 
			g.r3_q_st_cd = '54' AND 
			h.r3_n_omr = a.r3_n_omr AND 
			h.r3_q_st_cd = '20' AND 
			a.r3_n_omr = i.r3_n_omr AND 
			i.r3_c_narr = '98' AND 
			i.r3_n_narr_seq = 1 AND 
			a.r3_n_omr = j.r3_n_omr AND 
			j.r3_c_val = '06' AND 
			j.r3_n_val_seq = 1 AND 
			a.r3_n_omr = k.r3_n_omr AND 
			k.r3_q_st_cd = '16' AND 
			k.r3_n_st_seq = 1 AND 
			a.r3_n_omr = l.r3_n_omr AND 
			l.r3_q_st_cd = '40' AND 
			l.r3_n_st_seq = 1 AND 
			a.r3_n_omr = m.r3_n_omr AND 
			m.r3_q_st_cd = '40' AND 
			m.r3_n_st_seq = 2
	







