CREATE VIEW rt.xrf_zip_codes
            AS SELECT 
			zip_key ,
			city_cd ,
			touch_id ,
			touch_dt ,
			zip_code ,
			status_flg  FROM AW_SRC.tirs.xrf_zip_codes

