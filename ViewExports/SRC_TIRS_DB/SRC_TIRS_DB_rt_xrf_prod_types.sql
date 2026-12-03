CREATE VIEW rt.xrf_prod_types
            AS SELECT 
			touch_id ,
			touch_dt ,
			type_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_prod_types

