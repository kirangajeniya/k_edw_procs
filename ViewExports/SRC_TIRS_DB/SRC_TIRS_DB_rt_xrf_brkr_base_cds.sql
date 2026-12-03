CREATE VIEW rt.xrf_brkr_base_cds
            AS SELECT 
			brkr_base_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_brkr_base_cds

