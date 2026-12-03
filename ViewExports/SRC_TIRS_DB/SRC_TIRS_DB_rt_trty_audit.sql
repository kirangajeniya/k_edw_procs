CREATE VIEW rt.trty_audit
            AS SELECT 
			audit_key ,
			table_key ,
			touch_id ,
			trty_key ,
			ver_no ,
			touch_dt ,
			column_nm ,
			table_nm ,
			prev_value ,
			new_value  FROM AW_SRC.tirs.trty_audit

