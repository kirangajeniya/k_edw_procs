CREATE VIEW rt.xrf_ovr_base_cds
            AS SELECT 
			ovr_base_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_ovr_base_cds

