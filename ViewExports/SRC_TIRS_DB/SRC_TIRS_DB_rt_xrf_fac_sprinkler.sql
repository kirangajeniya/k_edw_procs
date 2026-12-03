CREATE VIEW rt.xrf_fac_sprinkler
            AS SELECT 
			sprinkler_key ,
			touch_id ,
			touch_dt ,
			sprinkler_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_fac_sprinkler

