CREATE VIEW rt.xrf_in_limit_types
            AS SELECT 
			touch_id ,
			touch_dt ,
			in_limit_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_in_limit_types

