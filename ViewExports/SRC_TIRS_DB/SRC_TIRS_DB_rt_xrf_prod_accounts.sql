CREATE VIEW rt.xrf_prod_accounts
            AS SELECT 
			account_key ,
			bank_br_key ,
			prod_br_key ,
			touch_id ,
			touch_dt ,
			account_no ,
			bank_code ,
			comments ,
			curr_cd ,
			swift_code  FROM AW_SRC.tirs.xrf_prod_accounts

