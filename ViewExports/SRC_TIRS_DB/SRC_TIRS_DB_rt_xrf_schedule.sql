CREATE VIEW rt.xrf_schedule
            AS SELECT 
			schedule_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_schedule

