CREATE VIEW rt.fac_peril
            AS SELECT 
			cert_peril_key ,
			peril_cd ,
			touch_id ,
			trty_key ,
			touch_dt ,
			inc_exc_flg ,
			delete_flg  FROM AW_SRC.tirs.fac_peril

