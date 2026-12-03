CREATE VIEW rt.trty_ll_recap
            AS SELECT 
			trty_key ,
			section_key ,
			touch_id ,
			touch_dt ,
			aggr_lmt_amt_100 ,
			aggr_lmt_amt_trc ,
			annl_aggr_lmt_100 ,
			annl_aggr_lmt_trc ,
			cap_lrat_amt_100 ,
			cap_lrat_amt_trc ,
			occ_lmt_amt_100 ,
			occ_lmt_amt_trc ,
			base_curr_cd  FROM AW_SRC.tirs.trty_ll_recap

