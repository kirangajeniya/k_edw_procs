CREATE VIEW rt.xrf_city_cds
            AS SELECT 
			city_cd ,
			state_cd ,
			county_cd ,
			country_cd ,
			touch_id ,
			touch_dt ,
			city_nm ,
			status_flg  FROM AW_SRC.tirs.xrf_city_cds

