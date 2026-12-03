CREATE VIEW rt.trty_ceded_subdept
            AS SELECT 
			ceded_subdept_key ,
			trty_key ,
			sub_dept_key ,
			touch_id ,
			touch_dt  FROM AW_SRC.tirs.trty_ceded_subdept

