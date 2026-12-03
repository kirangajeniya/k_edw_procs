CREATE VIEW rt.trty_reinstmt
            AS SELECT 
			reinstmt_key ,
			band_no ,
			no_reinstmt ,
			section_key ,
			trty_key ,
			touch_id ,
			touch_dt ,
			brkr_pct ,
			min_pct ,
			prem_pct ,
			amt_flg ,
			free_flg ,
			time_flg ,
			trty_ref_old  FROM AW_SRC.tirs.trty_reinstmt

