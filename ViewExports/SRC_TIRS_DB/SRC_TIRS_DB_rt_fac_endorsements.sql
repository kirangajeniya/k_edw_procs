CREATE VIEW rt.fac_endorsements
            AS SELECT 
			endt_key ,
			status_cd ,
			touch_id ,
			trty_key ,
			due_dt ,
			effective_dt ,
			expiration_dt ,
			touch_dt ,
			prem_amt ,
			book_flg ,
			ceding_co_endt_no ,
			curr_cd ,
			endt_no ,
			internal_flg ,
			prem_flg  FROM AW_SRC.tirs.fac_endorsements

