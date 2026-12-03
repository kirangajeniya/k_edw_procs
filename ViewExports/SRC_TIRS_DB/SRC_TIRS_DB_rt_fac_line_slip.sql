CREATE VIEW rt.fac_line_slip
            AS SELECT 
			slip_key ,
			acc_with ,
			clr_key ,
			construct_key ,
			dec_no ,
			floors_key ,
			naics_key ,
			sec2 ,
			sprinkler_key ,
			touch_id ,
			trty_key ,
			effective_dt ,
			touch_dt ,
			eml_amt ,
			estim_prem_amt ,
			lmt_amt ,
			trc_eml_amt ,
			trc_pct_of_whole ,
			cover_txt ,
			full_name  FROM AW_SRC.tirs.fac_line_slip

