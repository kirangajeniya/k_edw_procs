CREATE VIEW rt.xrf_platform_aggrs
            AS SELECT 
			platform_aggr_key ,
			block ,
			touch_id ,
			touch_dt ,
			sum_insured ,
			platform_nm ,
			region ,
			status_flg ,
			und_yr  FROM AW_SRC.tirs.xrf_platform_aggrs

