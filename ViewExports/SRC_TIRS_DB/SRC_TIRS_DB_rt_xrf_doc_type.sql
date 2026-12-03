CREATE VIEW rt.xrf_doc_type
            AS SELECT 
			touch_id ,
			touch_dt ,
			doc_type_cd ,
			desc_txt ,
			apply_rsrv_flg ,
			status_flg  FROM AW_SRC.tirs.xrf_doc_type

