CREATE VIEW rt.fac_hazard
            AS SELECT 
			hazard_key ,
			hazard_cd ,
			hazard_expo_cd ,
			touch_id ,
			trty_key ,
			touch_dt ,
			base_amt ,
			estim_prem_amt ,
			delete_flg  FROM AW_SRC.tirs.fac_hazard

