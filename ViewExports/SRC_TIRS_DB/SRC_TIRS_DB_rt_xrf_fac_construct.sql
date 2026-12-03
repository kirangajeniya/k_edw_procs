CREATE VIEW rt.xrf_fac_construct
            AS SELECT 
			construct_key ,
			touch_id ,
			touch_dt ,
			construct_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_fac_construct

