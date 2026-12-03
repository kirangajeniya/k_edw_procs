CREATE VIEW rt.xrf_annl_stmt_line
            AS SELECT 
			annl_stmt_key ,
			touch_id ,
			touch_dt ,
			annl_stmt_ln ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_annl_stmt_line

