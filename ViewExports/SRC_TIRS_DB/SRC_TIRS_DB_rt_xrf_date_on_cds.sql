CREATE VIEW rt.xrf_date_on_cds
            AS SELECT 
			date_on_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_date_on_cds

