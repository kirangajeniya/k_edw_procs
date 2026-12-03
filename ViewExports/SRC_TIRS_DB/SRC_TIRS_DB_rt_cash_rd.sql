CREATE VIEW rt.cash_rd
            AS SELECT 
			cash_rd_key ,
			bill_co_br_key ,
			bill_co_key ,
			create_id ,
			designation_key ,
			touch_id ,
			create_dt ,
			journal_dt ,
			reg_dt ,
			touch_dt ,
			assumed_ceded_flg ,
			old_rd_no ,
			pymt_dept_flg ,
			pymt_no ,
			pymt_type_cd ,
			rd_flg ,
			receipt_ref ,
			rpt_ofc_cd ,
			settl_amt ,
			settl_curr_cd ,
			trty_or_fac_flg  FROM AW_SRC.tirs.cash_rd

