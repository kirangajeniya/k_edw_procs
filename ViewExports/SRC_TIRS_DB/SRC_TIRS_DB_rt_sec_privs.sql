CREATE VIEW rt.sec_privs
            AS SELECT 
			employee_key ,
			stamp ,
			amount ,
			employee_num ,
			module ,
			action  FROM AW_SRC.tirs.sec_privs

