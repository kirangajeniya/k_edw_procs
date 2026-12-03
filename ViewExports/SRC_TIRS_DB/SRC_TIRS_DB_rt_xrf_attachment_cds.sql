CREATE VIEW rt.xrf_attachment_cds
            AS SELECT 
			attachment_cd ,
			coverage_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_attachment_cds

