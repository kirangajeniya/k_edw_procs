CREATE VIEW rt.xrf_fpps_peril
            AS SELECT 
			fpps_peril_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_fpps_peril

