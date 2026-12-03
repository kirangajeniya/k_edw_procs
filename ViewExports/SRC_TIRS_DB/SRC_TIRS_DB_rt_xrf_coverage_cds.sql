CREATE VIEW rt.xrf_coverage_cds
            AS SELECT 
			coverage_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_coverage_cds

