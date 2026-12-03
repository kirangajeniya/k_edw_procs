CREATE VIEW rt.xrf_swing_methods
            AS SELECT 
			touch_id ,
			touch_dt ,
			swing_method_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_swing_methods

