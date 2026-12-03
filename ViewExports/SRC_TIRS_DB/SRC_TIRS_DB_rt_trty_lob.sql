CREATE VIEW rt.trty_lob
            AS SELECT 
			section_key ,
			trty_key ,
			trty_no ,
			touch_id ,
			touch_dt ,
			max_pol_lmt_amt ,
			prem_pct ,
			und_yr ,
			delete_flg ,
			lob_key ,
			lob_cd  FROM AW_SRC.tirs.trty_lob

