CREATE VIEW rt.ibnr_age_factors
            AS SELECT 
			cnty_subdept_key ,
			age ,
			touch_id ,
			touch_dt ,
			earned_prem_qs ,
			earned_prem_xol ,
			ibnr_qs ,
			ibnr_xol ,
			prem_qs ,
			prem_xol ,
			unpaid_qs ,
			unpaid_xol ,
			earned_prem_fac ,
			ibnr_fac ,
			prem_fac ,
			unpaid_fac  FROM AW_SRC.tirs.ibnr_age_factors

