CREATE VIEW rt.fac_endt_print
            AS SELECT 
			endt_print_key ,
			endt_key ,
			touch_id ,
			trty_key ,
			touch_dt ,
			endt_text  FROM AW_SRC.tirs.fac_endt_print

