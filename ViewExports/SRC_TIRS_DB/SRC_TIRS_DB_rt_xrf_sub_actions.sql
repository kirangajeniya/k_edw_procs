CREATE VIEW rt.xrf_sub_actions
            AS SELECT 
			action_no ,
			touch_id ,
			touch_dt ,
			action_txt ,
			action_desc ,
			action_txt_fac ,
			status_flg  FROM AW_SRC.tirs.xrf_sub_actions

