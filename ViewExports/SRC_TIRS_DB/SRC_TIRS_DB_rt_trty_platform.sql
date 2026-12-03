CREATE VIEW rt.trty_platform
            AS SELECT 
			platform_key ,
			platform_aggr_key ,
			touch_id ,
			trty_key ,
			touch_dt ,
			ced_co_sum_insured  FROM AW_SRC.tirs.trty_platform

