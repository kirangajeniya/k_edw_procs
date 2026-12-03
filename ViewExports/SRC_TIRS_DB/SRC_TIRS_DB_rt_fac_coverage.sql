CREATE VIEW rt.fac_coverage
            AS SELECT 
			cert_cover_key ,
			cover_cd ,
			touch_id ,
			trty_key ,
			touch_dt ,
			delete_flg  FROM AW_SRC.tirs.fac_coverage

