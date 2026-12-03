CREATE VIEW rt.xrf_fwd_idx_cds
            AS SELECT 
			fwd_idx_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_fwd_idx_cds

