CREATE VIEW rt.xrf_state_cds
            AS SELECT 
			state_abbrv ,
			status_flg ,
			state_cd ,
			country_cd ,
			touch_id ,
			touch_dt ,
			state_nm  FROM AW_SRC.tirs.xrf_state_cds

