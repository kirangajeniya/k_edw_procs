CREATE VIEW rt.xrf_stop_pay_cds
            AS SELECT 
			stop_pymt_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_stop_pay_cds

