CREATE VIEW rt.xrf_cm_trigger
            AS SELECT 
			cm_trigger_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_cm_trigger

