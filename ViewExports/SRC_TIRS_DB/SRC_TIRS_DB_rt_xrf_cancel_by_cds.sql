CREATE VIEW rt.xrf_cancel_by_cds
            AS SELECT 
			canc_by_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_cancel_by_cds

