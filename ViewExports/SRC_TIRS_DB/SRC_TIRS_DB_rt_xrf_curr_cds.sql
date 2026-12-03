CREATE VIEW rt.xrf_curr_cds
            AS SELECT 
			country_cd ,
			touch_id ,
			xch_rt_dt ,
			touch_dt ,
			xch_rt ,
			curr_cd ,
			curr_nm ,
			curr_iso_cd ,
			latest_rates_flg ,
			status_flg  FROM AW_SRC.tirs.xrf_curr_cds

