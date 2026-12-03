CREATE VIEW rt.xrf_puc_cds
            AS SELECT 
			effective_yr ,
			puc_cd ,
			touch_id ,
			touch_dt ,
			lob_flg ,
			desc_txt ,
			puc_trc_cd ,
			puc_putn_cd ,
			sqs_flg  FROM AW_SRC.tirs.xrf_puc_cds

