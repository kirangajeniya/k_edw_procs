CREATE VIEW rt.xrf_index_types
            AS SELECT 
			index_type ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_index_types

