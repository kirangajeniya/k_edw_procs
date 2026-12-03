CREATE VIEW rt.xrf_sir_cds
            AS SELECT 
			sir_ded_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_sir_cds

