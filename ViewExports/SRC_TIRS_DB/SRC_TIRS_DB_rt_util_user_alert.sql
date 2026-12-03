CREATE VIEW rt.util_user_alert
            AS SELECT 
			employee_key ,
			touch_id ,
			touch_dt ,
			threshold_amt ,
			alert_event  FROM AW_SRC.tirs.util_user_alert

