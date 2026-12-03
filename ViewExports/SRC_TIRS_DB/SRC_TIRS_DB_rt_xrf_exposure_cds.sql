CREATE VIEW rt.xrf_exposure_cds
            AS SELECT 
			exposure_cd ,
			touch_id ,
			touch_dt ,
			exposure_nm ,
			status_flg  FROM AW_SRC.tirs.xrf_exposure_cds

