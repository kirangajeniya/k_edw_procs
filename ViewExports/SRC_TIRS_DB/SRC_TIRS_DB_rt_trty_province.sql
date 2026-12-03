CREATE VIEW rt.trty_province
            AS SELECT 
			province_key ,
			trty_key ,
			state_cd ,
			touch_id ,
			touch_dt ,
			province_pct ,
			trty_ref_old  FROM AW_SRC.tirs.trty_province

