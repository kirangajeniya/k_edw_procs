CREATE VIEW rt.xrf_trty_type_cds
            AS SELECT 
			trty_type_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			screen_type ,
			status_flg  FROM AW_SRC.tirs.xrf_trty_type_cds

