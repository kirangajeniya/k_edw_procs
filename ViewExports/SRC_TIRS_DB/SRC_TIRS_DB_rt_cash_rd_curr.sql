CREATE VIEW rt.cash_rd_curr
            AS SELECT 
			cash_curr_key ,
			cash_rd_key ,
			touch_id ,
			touch_dt ,
			total ,
			curr_cd ,
			old_rd_no ,
			settl_equiv  FROM AW_SRC.tirs.cash_rd_curr

