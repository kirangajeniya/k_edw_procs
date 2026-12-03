CREATE VIEW rt.xrf_liab_assess
            AS SELECT 
			liab_assess_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_liab_assess

