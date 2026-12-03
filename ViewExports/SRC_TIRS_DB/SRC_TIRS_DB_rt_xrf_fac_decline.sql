CREATE VIEW rt.xrf_fac_decline
            AS SELECT 
			decline_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_fac_decline

