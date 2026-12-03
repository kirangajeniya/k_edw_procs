CREATE VIEW rt.fac_endt_blob
            AS SELECT 
			endt_text_key ,
			endt_key ,
			field_no ,
			touch_id ,
			trty_key ,
			touch_dt ,
			col_value ,
			value_type  FROM AW_SRC.tirs.fac_endt_blob

