CREATE VIEW rt.xrf_occup_class
            AS SELECT 
			occup_class_key ,
			touch_id ,
			touch_dt ,
			occup_class_cd ,
			desc_txt ,
			hsb_code ,
			status_flg  FROM AW_SRC.tirs.xrf_occup_class

