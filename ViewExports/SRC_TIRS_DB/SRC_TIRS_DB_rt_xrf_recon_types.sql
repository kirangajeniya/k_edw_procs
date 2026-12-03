CREATE VIEW rt.xrf_recon_types
            AS SELECT 
			touch_id ,
			touch_dt ,
			recon_type_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_recon_types

