CREATE VIEW rt.xrf_air_cov_types
            AS SELECT 
			touch_id ,
			touch_dt ,
			coverage_type ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_air_cov_types

