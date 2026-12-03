CREATE VIEW rt.fac_ceding_ref
            AS SELECT 
			ceding_ref_key ,
			touch_id ,
			trty_key ,
			touch_dt ,
			ceding_co_ref ,
			delete_flg  FROM AW_SRC.tirs.fac_ceding_ref

