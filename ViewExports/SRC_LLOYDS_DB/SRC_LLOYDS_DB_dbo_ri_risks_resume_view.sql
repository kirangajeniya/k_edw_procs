

CREATE VIEW [dbo].[ri_risks_resume_view]

AS 
	SELECT 	a.r3_n_omr, 
			a.r3_r_uwref AS uwref, 
			a.i3_r_uwref,
			b.i1_c_obxprt AS bkr, 
			a.r3_d_periodfr AS periodfr, 
			a.r3_d_periodto AS periodto,
			a.r3_c_sts AS status , --RM added this from [dbo].[ri_risks_view] 
			b.r3_p_ord AS ord, 
			b.r3_p_cnceded AS ceded, 
			r3c.r3_c_cover_synd AS synd, 
			b.r3_n_year_account AS year_ac, 
			e.r3_c_ccy AS lim_ccy, 
			e.r3_a_val1 AS limit, 
			e.r3_a_val2 AS excess, 
			f.r3_c_ccy AS prm_ccy, 
			f.r3_a_val1 AS Prem, 
			f.r3_p_roe AS prem_roe, 
			g.r3_c_stcode1 AS policy_type, 
			a.r3_r_lvl, 
			h.r3_c_stcode2 AS period_type, 
			a.r3_c_prog, 
			i.r3_s_narr AS act_covered, 
			j.r3_a_val2 AS total_reinst, 
			a.i3_n_omr, 
			a.r3_p_session, 
			a.r3_q_session, 
			'' AS m1_c_uwteam, 
			rsub.total_prem * f.r3_p_roe AS total_premium, 
			rsub.total_prem AS total_premium_usd,
			f.r3_c_val1 AS premium_type, 
			o.r3_a_val2 AS min_adj_rate, 
			e.r3_a_val3 AS agg_xs, 
			i1.i1_t_shortname AS sleader,
			i1.i1_c_prt_cd1 AS sleadercode, 
			r.r3_s_narr AS ri_resume_comment, 
			(b.r3_p_ord * b.r3_p_cnceded)/100 AS placed, 
			b.r3_p_orc AS overrider, 
			b.r3_p_profit_comm AS pc, 
			t.r3_a_val1 AS Max_Cession, 
			(rsub2.ricost * (rsub.total_prem * f.r3_p_roe)) + (rsub.total_prem * f.r3_p_roe) AS cost,
		ISNULL(b.r3_p_bkg,0) AS brokeragepct,
		ISNULL(b.r3_p_tax,0) AS taxpct,
		ISNULL(b.r3_p_comm,0) AS commpct,
		ISNULL(b.r3_p_prm_comm,0) AS premcommpct,
		ISNULL(b.r3_p_profit_comm,0) AS profitcommpct,
		ISNULL(b.r3_p_orc,0) AS orcpct,
		ISNULL(b.r3_p_int_prm_rsrv,0) AS intpremrsrvpct,
		ISNULL(b.r3_p_int_clm_rsrv,0) AS intclmrsrvpct
	FROM 	(dbo.r3_1_contract a 
				LEFT 	join dbo.r3_3_values o 
				on 		a.r3_n_omr = o.r3_n_omr AND 
						o.r3_c_val = '57' AND 
						o.r3_n_val_seq = 1 
				LEFT 	join dbo.r3_9_narr r 
				on 		a.r3_n_omr = r.r3_n_omr AND 
						r.r3_c_narr = 'R9' AND 
						r.r3_n_narr_seq = 1 
				LEFT 	join dbo.r3_3_values t 
				on 		a.r3_n_omr = t.r3_n_omr AND 
						t.r3_c_val = '59' AND 
						t.r3_n_val_seq = 1 
				LEFT 	join dbo.ri_risks_resume_sub_view rsub 
				on 		a.r3_n_omr = rsub.r3_n_omr 
				LEFT 	join dbo.ri_risks_resume_sub2_view rsub2 
				on 		a.r3_n_omr = rsub2.r3_n_omr ), 
			dbo.r3_3_values e, 
			dbo.r3_3_values f, 
			dbo.r3_4_stats g, 
			dbo.r3_4_stats h, 
			dbo.r3_9_narr i, 
			dbo.r3_3_values j, 
			dbo.r3_4_stats m, 
			dbo.r3_cover_details r3c, 
			dbo.r3_2_broker b 
			LEFT join dbo.r5_3_propn q 
			on 	b.r3_n_omr = q.r3_n_omr AND 
				b.r3_n_2_broker_key = q.r3_n_2_broker_key AND 
				q.r5_c_leader_ind = 'Y' 
			LEFT join dbo.i1_1_partner i1 
			on 	q.i1_c_obxprt = i1.i1_c_obxprt 
	WHERE 	a.r3_n_omr = b.r3_n_omr AND 
			a.r3_n_omr = e.r3_n_omr AND 
			e.r3_c_val = '52' AND 
			e.r3_n_val_seq = 1 AND 
			a.r3_n_omr = f.r3_n_omr AND 
			f.r3_c_val = '54' AND 
			f.r3_n_val_seq = 1 AND 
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
			a.r3_n_omr = m.r3_n_omr AND 
			m.r3_q_st_cd = '40' AND 
			m.r3_n_st_seq = 6 AND 
			a.r3_n_omr = r3c.r3_n_omr AND 
			r3c.r3_n_cover_details_key in 
			( 
				SELECT min(r3_n_cover_details_key) 
				FROM dbo.r3_cover_details r3d 
				GROUP BY r3d.r3_n_omr
			)













