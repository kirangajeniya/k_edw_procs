CREATE VIEW rt.util_err_msg
            AS SELECT 
			err_cd ,
			touch_id ,
			touch_dt ,
			err_msg  FROM AW_SRC.tirs.util_err_msg

