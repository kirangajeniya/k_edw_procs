CREATE VIEW rt.xrf_peril_cds
            AS SELECT 
			peril_key ,
			touch_id ,
			touch_dt ,
			peril_nm ,
			status_flg  FROM AW_SRC.tirs.xrf_peril_cds

