CREATE VIEW rt.xrf_pymt_types
            AS SELECT 
			touch_id ,
			touch_dt ,
			pymt_type_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_pymt_types

