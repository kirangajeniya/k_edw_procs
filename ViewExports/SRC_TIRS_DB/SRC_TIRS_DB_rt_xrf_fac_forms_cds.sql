CREATE VIEW rt.xrf_fac_forms_cds
            AS SELECT 
			hzd_forms_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_fac_forms_cds

