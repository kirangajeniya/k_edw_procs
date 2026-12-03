CREATE VIEW rt.fac_endt_values
            AS SELECT 
			endt_val_key ,
			endt_key ,
			field_no ,
			table_key ,
			touch_id ,
			trty_key ,
			touch_dt ,
			col_value ,
			value_type  FROM AW_SRC.tirs.fac_endt_values

