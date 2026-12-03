CREATE VIEW rt.trty_premium
            AS SELECT 
			prem_key ,
			section_key ,
			trty_key ,
			touch_id ,
			touch_dt ,
			deposit_prem_amt ,
			estim_prem_amt ,
			flat_min_prem_amt ,
			gross_prem_amt ,
			subject_prem_amt ,
			xch_rt ,
			xol_rt ,
			accum_prem_flg ,
			curr_cd ,
			trty_ref_old ,
			delete_flg  FROM AW_SRC.tirs.trty_premium

