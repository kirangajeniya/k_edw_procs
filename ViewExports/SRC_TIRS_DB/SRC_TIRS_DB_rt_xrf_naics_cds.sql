CREATE VIEW rt.xrf_naics_cds
            AS SELECT 
			naics_key ,
			touch_id ,
			touch_dt ,
			naics_cd ,
			desc_txt ,
			common_flg ,
			status_flg  FROM AW_SRC.tirs.xrf_naics_cds

