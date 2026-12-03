CREATE VIEW rt.q_budget_us
            AS SELECT 
			reg_dt ,
			touch_dt ,
			budget_amt ,
			assumed_ceded_flg ,
			division_nm ,
			rpt_ofc_cd ,
			rpt_ofc_nm ,
			trty_or_fac_flg  FROM AW_SRC.tirs.q_budget_us

