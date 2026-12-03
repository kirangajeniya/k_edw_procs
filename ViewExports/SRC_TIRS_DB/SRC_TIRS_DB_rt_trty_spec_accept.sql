CREATE VIEW rt.trty_spec_accept
            AS SELECT 
			spec_accept_key ,
			trty_key ,
			touch_id ,
			pol_to_dt ,
			pol_from_dt ,
			spec_accept_dt ,
			touch_dt ,
			pol_lmt ,
			acct_nm ,
			bound_flg ,
			comment_flg ,
			location  FROM AW_SRC.tirs.trty_spec_accept

