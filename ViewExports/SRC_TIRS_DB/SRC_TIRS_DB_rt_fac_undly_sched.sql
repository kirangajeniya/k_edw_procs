CREATE VIEW rt.fac_undly_sched
            AS SELECT 
			undly_sched_key ,
			schedule_cd ,
			touch_id ,
			trty_key ,
			touch_dt ,
			annl_aggr_amt ,
			loss_amt  FROM AW_SRC.tirs.fac_undly_sched

