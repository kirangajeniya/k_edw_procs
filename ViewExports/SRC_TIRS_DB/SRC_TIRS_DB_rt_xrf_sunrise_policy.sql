CREATE VIEW rt.xrf_sunrise_policy
            AS SELECT 
			sunrise_pol_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_sunrise_policy

