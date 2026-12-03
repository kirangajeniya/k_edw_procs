CREATE VIEW rt.ibnr_fac_overrides
            AS SELECT 
			trty_key ,
			age ,
			touch_id ,
			touch_dt ,
			earned_prem_pct ,
			ibnr_pct ,
			prem_pct ,
			unpaid_pct  FROM AW_SRC.tirs.ibnr_fac_overrides

