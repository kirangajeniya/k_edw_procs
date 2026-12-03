CREATE VIEW rt.trty_sched_f
            AS SELECT 
			sched_f_co_key ,
			sched_f_co_br ,
			trty_key ,
			touch_id ,
			touch_dt ,
			sched_f_co_pct  FROM AW_SRC.tirs.trty_sched_f

