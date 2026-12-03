CREATE VIEW rt.xrf_cash_designate
            AS SELECT 
			designation_key ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_cash_designate

