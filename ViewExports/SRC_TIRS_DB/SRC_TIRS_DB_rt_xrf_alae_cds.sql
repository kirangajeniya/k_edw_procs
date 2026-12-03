CREATE VIEW rt.xrf_alae_cds
            AS SELECT 
			alae_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_alae_cds

