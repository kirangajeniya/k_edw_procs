CREATE VIEW rt.trty_ceded
            AS SELECT 
			ceded_trty_key ,
			trty_key ,
			touch_id ,
			touch_dt ,
			retro_pct ,
			trty_ref_old  FROM AW_SRC.tirs.trty_ceded

