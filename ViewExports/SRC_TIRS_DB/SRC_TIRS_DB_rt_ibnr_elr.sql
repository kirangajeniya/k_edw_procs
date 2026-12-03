CREATE VIEW rt.ibnr_elr
            AS SELECT 
			cnty_subdept_key ,
			touch_id ,
			touch_dt ,
			elr_qs ,
			elr_xol ,
			elr_fac ,
			und_yr  FROM AW_SRC.tirs.ibnr_elr

