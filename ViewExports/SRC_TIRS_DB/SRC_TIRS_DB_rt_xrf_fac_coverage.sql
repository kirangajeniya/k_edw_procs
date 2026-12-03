CREATE VIEW rt.xrf_fac_coverage
            AS SELECT 
			cover_cd ,
			order_num ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			pro_cas_flg ,
			status_flg  FROM AW_SRC.tirs.xrf_fac_coverage

