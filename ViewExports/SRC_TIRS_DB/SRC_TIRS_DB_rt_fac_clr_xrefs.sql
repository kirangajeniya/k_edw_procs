CREATE VIEW rt.fac_clr_xrefs
            AS SELECT 
			clr_key ,
			xref_clr_key ,
			touch_id ,
			touch_dt  FROM AW_SRC.tirs.fac_clr_xrefs

