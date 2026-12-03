CREATE VIEW rt.xrf_lob_cds
            AS SELECT 
			lob_cd ,
			annl_stmt_key ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_lob_cds

