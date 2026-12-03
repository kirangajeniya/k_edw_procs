CREATE VIEW rt.xrf_pay_as_cds
            AS SELECT 
			pay_as_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_pay_as_cds

