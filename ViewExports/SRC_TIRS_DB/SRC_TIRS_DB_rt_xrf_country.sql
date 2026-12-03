CREATE VIEW rt.xrf_country
            AS SELECT 
			country_cd ,
			geo_region ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			country_abbrv ,
			status_flg  FROM AW_SRC.tirs.xrf_country

