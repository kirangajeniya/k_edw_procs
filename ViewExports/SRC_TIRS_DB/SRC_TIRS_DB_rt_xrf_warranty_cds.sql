CREATE VIEW rt.xrf_warranty_cds
            AS SELECT 
			warranty_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_warranty_cds

