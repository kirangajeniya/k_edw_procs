CREATE VIEW rt.xrf_const_class
            AS SELECT 
			const_class_key ,
			touch_id ,
			touch_dt ,
			const_class_cd ,
			desc_txt ,
			status_flg ,
			iso_quake ,
			rms_wind  FROM AW_SRC.tirs.xrf_const_class

