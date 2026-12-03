CREATE VIEW rt.xrf_disputed_types
            AS SELECT 
			touch_id ,
			touch_dt ,
			disputed_type ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_disputed_types

