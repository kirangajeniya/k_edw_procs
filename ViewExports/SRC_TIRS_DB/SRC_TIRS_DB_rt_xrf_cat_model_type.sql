CREATE VIEW rt.xrf_cat_model_type
            AS SELECT 
			cat_model_type_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_cat_model_type

