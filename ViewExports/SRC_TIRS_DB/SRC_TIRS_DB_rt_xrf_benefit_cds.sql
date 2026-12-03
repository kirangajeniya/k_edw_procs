CREATE VIEW rt.xrf_benefit_cds
            AS SELECT 
			benefit_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_benefit_cds

