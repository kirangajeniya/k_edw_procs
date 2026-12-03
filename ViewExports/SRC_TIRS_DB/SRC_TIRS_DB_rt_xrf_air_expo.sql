CREATE VIEW rt.xrf_air_expo
            AS SELECT 
			expo_key ,
			airline_id ,
			expo_no_of_mo ,
			touch_id ,
			expo_incept_dt ,
			reg_dt ,
			touch_dt ,
			comb_lmt ,
			comb_retention ,
			hull_lmt ,
			hull_retention ,
			liab_lmt ,
			liab_retention ,
			comb_curr_cd ,
			coverage_type ,
			hull_curr_cd ,
			liab_curr_cd  FROM AW_SRC.tirs.xrf_air_expo

