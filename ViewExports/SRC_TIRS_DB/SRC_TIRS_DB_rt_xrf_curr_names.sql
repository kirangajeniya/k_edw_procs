CREATE VIEW rt.xrf_curr_names
            AS SELECT 
			country_cd ,
			touch_id ,
			touch_dt ,
			curr_cd ,
			curr_nm ,
			curr_iso_cd ,
			status_flg  FROM AW_SRC.tirs.xrf_curr_names

