CREATE VIEW rt.xrf_priority_cds
            AS SELECT 
			touch_id ,
			touch_dt ,
			priority_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_priority_cds

