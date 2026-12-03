CREATE VIEW rt.trty_installs
            AS SELECT 
			install_key ,
			doc_key ,
			install_no ,
			prem_key ,
			trty_key ,
			touch_id ,
			install_dt ,
			touch_dt ,
			install_amt ,
			install_amt_trc ,
			install_pct ,
			delete_flg  FROM AW_SRC.tirs.trty_installs

