CREATE VIEW rt.trty_surety_prncpl
            AS SELECT 
			pml_pct ,
			curr_cd ,
			surety_prncpl_key ,
			principal_cd ,
			touch_id ,
			trty_key ,
			as_at_dt ,
			touch_dt ,
			exposure_amt ,
			pml_liab  FROM AW_SRC.tirs.trty_surety_prncpl

