CREATE VIEW rt.trty_life_lapse_rt
            AS SELECT 
			life_lapse_rt_key ,
			touch_id ,
			trty_key ,
			year ,
			touch_dt ,
			lapse_rate_p ,
			lapse_rate_r ,
			lapse_rate_s  FROM AW_SRC.tirs.trty_life_lapse_rt

