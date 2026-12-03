CREATE VIEW rt.trty_life_comm
            AS SELECT 
			life_comm_key ,
			touch_id ,
			section_key ,
			trty_key ,
			year ,
			touch_dt ,
			commission_pct  FROM AW_SRC.tirs.trty_life_comm

