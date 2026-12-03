CREATE VIEW rt.xrf_cert_status
            AS SELECT 
			cert_status_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_cert_status

