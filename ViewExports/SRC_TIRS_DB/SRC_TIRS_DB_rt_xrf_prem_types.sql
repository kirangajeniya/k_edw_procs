CREATE VIEW rt.xrf_prem_types
            AS SELECT 
			prem_type_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_prem_types

