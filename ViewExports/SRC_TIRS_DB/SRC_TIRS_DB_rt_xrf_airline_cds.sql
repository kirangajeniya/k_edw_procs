CREATE VIEW rt.xrf_airline_cds
            AS SELECT 
			airline_id ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			us_flg ,
			status_flg  FROM AW_SRC.tirs.xrf_airline_cds

