CREATE VIEW rt.xrf_sub_status
            AS SELECT 
			status_no ,
			touch_id ,
			touch_dt ,
			status_desc ,
			status_flg  FROM AW_SRC.tirs.xrf_sub_status

