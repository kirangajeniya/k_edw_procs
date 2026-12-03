CREATE VIEW rt.xrf_trty_doc_cds
            AS SELECT 
			touch_id ,
			touch_dt ,
			doc_type_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_trty_doc_cds

