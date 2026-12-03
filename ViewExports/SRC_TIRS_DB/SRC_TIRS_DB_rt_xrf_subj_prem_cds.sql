CREATE VIEW rt.xrf_subj_prem_cds
            AS SELECT 
			touch_id ,
			touch_dt ,
			subj_prem_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_subj_prem_cds

