CREATE VIEW rt.fac_xrefs
            AS SELECT 
			fac_xref_key ,
			touch_id ,
			trty_key ,
			xref_trty_key ,
			touch_dt ,
			delete_flg  FROM AW_SRC.tirs.fac_xrefs

