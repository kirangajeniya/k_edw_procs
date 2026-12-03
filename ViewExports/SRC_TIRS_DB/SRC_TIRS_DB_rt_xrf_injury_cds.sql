CREATE VIEW rt.xrf_injury_cds
            AS SELECT 
			injury_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_injury_cds

