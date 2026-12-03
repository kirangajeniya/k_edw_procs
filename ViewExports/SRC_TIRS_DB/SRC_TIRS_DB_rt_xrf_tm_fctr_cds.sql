CREATE VIEW rt.xrf_tm_fctr_cds
            AS SELECT 
			touch_id ,
			touch_dt ,
			tm_factor_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_tm_fctr_cds

