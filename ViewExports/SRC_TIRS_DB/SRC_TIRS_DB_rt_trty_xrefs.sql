CREATE VIEW rt.trty_xrefs
            AS SELECT 
			trty_key ,
			trty_xref_key ,
			touch_id ,
			touch_dt  FROM AW_SRC.tirs.trty_xrefs

