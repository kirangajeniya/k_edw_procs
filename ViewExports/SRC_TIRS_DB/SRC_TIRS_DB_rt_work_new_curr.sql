CREATE VIEW rt.work_new_curr
            AS SELECT 
			country_cd ,
			touch_id ,
			curr_key ,
			xch_rt_dt ,
			touch_dt ,
			xch_rt ,
			curr_cd ,
			curr_nm ,
			curr_iso_cd ,
			latest_rates_flg ,
			status_flg  FROM AW_SRC.tirs.work_new_curr

