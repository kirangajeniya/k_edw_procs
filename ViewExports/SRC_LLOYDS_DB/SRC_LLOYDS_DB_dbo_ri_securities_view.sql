



/*********************************************************************************************** 
VIEW   NAME        :	ri_securities_view
MIGRATED BY        :    EXODUS TOOL
MIGRATED ON        : 	16-11-2005
**********************************************************************************************/
CREATE  VIEW [dbo].[ri_securities_view]
AS 
	SELECT d.i1_c_obxprt AS security_number, 
		d.i1_t_name_search AS security_name, 
		d.i1_c_prt_cd1 AS security_code, 
		a.r3_c_synd AS synd, 
		b.r3_r_repref AS uwref, 
		a.r3_r_lvl AS lvl, 
		c.i1_t_name_search AS reassured, 
		DATEPART(YEAR, 
		a.r3_d_periodfr) AS year, 
		a.r3_d_periodfr AS periodfr, 
		a.r3_d_periodto AS periodto, 
		a.r3_n_omr, 
		a.i3_r_uwref,
		a.r3_t_slip_lead AS leader, 
		a.r3_c_sts AS status, 
		a.r3_d_s_created, 
		a.r3_d_sett_due, 
		a.r3_q_claims, 
		b.i1_c_obxprt AS broker,
		ISNULL(b.r3_p_bkg,0) AS brokeragepct,
		ISNULL(b.r3_p_tax,0) AS taxpct,
		ISNULL(b.r3_p_comm,0) AS commpct,
		ISNULL(b.r3_p_prm_comm,0) AS premcommpct,
		ISNULL(b.r3_p_profit_comm,0) AS profitcommpct,
		ISNULL(b.r3_p_orc,0) AS orcpct,
		ISNULL(b.r3_p_int_prm_rsrv,0) AS intpremrsrvpct,
		ISNULL(b.r3_p_int_clm_rsrv,0) AS intclmrsrvpct,
		f.r3_c_ccy AS limit_ccy, 
		f.r3_p_roe AS limit_roe, 
		f.r3_a_val1 AS limit, 
		f.r3_a_val2 AS excess, 
		g.r3_c_stcode2 AS basis, 
		--b.r3_p_ord,
		--e.r5_p_tot_ceded,
		--b.r3_p_cnceded,
		SUM((ISNULL(1,0) * ISNULL(e.r5_p_tot_ceded,0) * ISNULL(b.r3_p_cnceded,0)/1) / 100) AS ri_share, 	
		SUM((ISNULL(b.r3_p_ord,0) * ISNULL(e.r5_p_tot_ceded,0) * ISNULL(b.r3_p_cnceded,0)/100) / 100) AS ri_propn, 
		SUM((ISNULL(b.r3_p_ord,0) * ISNULL(e.r5_p_tot_ceded,0)) / 100)/100 * f.r3_a_val1 AS security_exposure, 
		SUM((ISNULL(b.r3_p_ord,0) * ISNULL(e.r5_p_tot_ceded,0)) / 100)/100 * f.r3_a_val1 * (ISNULL(h.r3_a_val2, 
		0)+1) AS reinstatement_exposure, 
		ISNULL(h.r3_a_val2, 0) AS total_reinstatements, 
		e.r5_n_4_attached_key AS r5_n_4_attached_key,
		--SUM(ISNULL(r3a.r3_a_val1, 0)) AS prem,
		r3a.r3_p_roe AS prem_roe,
		r3a.r3_c_ccy AS prem_ccy
		
	FROM (dbo.r3_1_contract a LEFT join dbo.r3_3_values h on a.r3_n_omr = h.r3_n_omr AND h.r3_c_val = '06' AND h.r3_n_val_seq = 1 LEFT JOIN dbo. r3_3_values r3a on a.r3_n_omr = r3a.r3_n_omr and r3a.r3_c_val = '54' and ISNULL(r3a.r3_c_ccy, '') <> '' AND r3a.r3_p_roe > 0) , 
		dbo.r3_2_broker b, 
		dbo.i1_1_partner c, 
		dbo.i1_1_partner d, 
		dbo.r5_3_propn e, 
		dbo.r3_3_values f, 
		dbo.r3_4_stats g 
	WHERE a.r3_n_omr = b.r3_n_omr AND b.r3_n_omr = e.r3_n_omr 
		AND b.r3_n_2_broker_key = e.r3_n_2_broker_key 
		AND e.i1_c_obxprt = d.i1_c_obxprt 
		AND a.r3_c_obx_reassured = c.i1_c_obxprt 
		AND a.r3_n_omr = f.r3_n_omr 
		AND a.r3_n_omr = g.r3_n_omr 
		AND f.r3_c_val = '52' 
		AND f.r3_n_val_seq = 1 
		AND g.r3_q_st_cd = '20' 
	GROUP BY d.i1_c_obxprt, 
			a.i3_r_uwref,
		d.i1_t_name_search, 
		d.i1_c_prt_cd1, 
		b.r3_r_repref, 
		a.r3_r_lvl, 
		a.r3_c_synd, 
		a.r3_n_uwref_yr, 
		c.i1_t_name_search, 
		a.r3_d_periodfr, 
		a.r3_d_periodto, 
		a.r3_n_omr, 
		a.r3_t_slip_lead, 
		a.r3_c_sts, 
		a.r3_d_s_created, 
		a.r3_d_sett_due, 
		a.r3_q_claims, 
		b.i1_c_obxprt, 
		ISNULL(b.r3_p_bkg,0),
		ISNULL(b.r3_p_tax,0),
		ISNULL(b.r3_p_comm,0),
		ISNULL(b.r3_p_prm_comm,0),
		ISNULL(b.r3_p_profit_comm,0),
		ISNULL(b.r3_p_orc,0),
		ISNULL(b.r3_p_int_prm_rsrv,0),
		ISNULL(b.r3_p_int_clm_rsrv,0),
		f.r3_c_ccy, 
		f.r3_p_roe, 
		f.r3_a_val1, 
		f.r3_a_val2, 
		g.r3_c_stcode2, 
		h.r3_a_val2, 
		e.r5_n_4_attached_key,
		r3a.r3_p_roe,
		r3a.r3_c_ccy
		--b.r3_p_ord,
		--e.r5_p_tot_ceded,
		--b.r3_p_cnceded	























