CREATE VIEW rt.xrf_fac_floors
            AS SELECT 
			floors_key ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_fac_floors

