CREATE VIEW rt.sec_acts
            AS SELECT 
			stamp ,
			action ,
			module ,
			verify_reqd ,
			amount_tested  FROM AW_SRC.tirs.sec_acts

