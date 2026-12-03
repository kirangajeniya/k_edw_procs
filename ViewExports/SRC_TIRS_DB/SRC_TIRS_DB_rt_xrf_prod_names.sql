CREATE VIEW rt.xrf_prod_names
            AS SELECT 
			prod_key ,
			create_id ,
			insolvency_cd ,
			parent_key ,
			touch_id ,
			create_dt ,
			touch_dt ,
			aig_flg ,
			auth_flg ,
			brkr_pseudonym ,
			tax_id ,
			full_nm ,
			naic_no ,
			umr_brkr_cd ,
			us_flg ,
			priority_cd ,
			prod_comments ,
			prod_no ,
			proper_nm ,
			trty_or_fac_flg ,
			type_cd  FROM AW_SRC.tirs.xrf_prod_names

