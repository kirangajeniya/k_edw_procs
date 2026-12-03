CREATE VIEW rt.sec_users_offices
            AS SELECT 
			processing_office ,
			employee_key ,
			stamp ,
			employee_num ,
			active_flag  FROM AW_SRC.tirs.sec_users_offices

