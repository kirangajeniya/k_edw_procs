CREATE VIEW rt.claim_deduct
            AS SELECT 
			deduct_key ,
			clm_key ,
			touch_id ,
			trty_key ,
			entry_dt ,
			touch_dt ,
			loss_dt ,
			amount ,
			amount_os ,
			cedant_amount ,
			cedant_amount_os ,
			curr_cd ,
			insured  FROM AW_SRC.tirs.claim_deduct

