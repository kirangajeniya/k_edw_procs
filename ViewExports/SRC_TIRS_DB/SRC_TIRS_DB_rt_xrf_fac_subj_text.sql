CREATE VIEW rt.xrf_fac_subj_text
            AS SELECT 
			subj_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			desc_header ,
			status_flg  FROM AW_SRC.tirs.xrf_fac_subj_text

