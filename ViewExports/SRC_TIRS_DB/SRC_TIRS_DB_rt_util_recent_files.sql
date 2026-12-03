CREATE VIEW rt.util_recent_files
            AS SELECT 
			recent_key ,
			employee_key ,
			file_key ,
			file_no ,
			file_sub_key ,
			file_date ,
			touch_dt ,
			file_trty_fac_flg ,
			file_und_yr ,
			module  FROM AW_SRC.tirs.util_recent_files

