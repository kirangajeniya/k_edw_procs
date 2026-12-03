CREATE VIEW rt.trty_addl_prem
            AS SELECT 
			addl_prem_key ,
			pay_as_cd ,
			section_key ,
			seq_no ,
			touch_id ,
			trty_key ,
			touch_dt ,
			pay_amt ,
			pay_pct ,
			extra_cond  FROM AW_SRC.tirs.trty_addl_prem

