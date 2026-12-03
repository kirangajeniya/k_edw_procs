CREATE VIEW rt.xrf_vat_cds
            AS SELECT 
			touch_id ,
			touch_dt ,
			vat_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_vat_cds

