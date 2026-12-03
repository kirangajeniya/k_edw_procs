CREATE VIEW rt.xrf_lirma_doc_type
            AS SELECT 
			lirma_doc_no ,
			touch_id ,
			touch_dt ,
			lon_dtype ,
			doc_type_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_lirma_doc_type

