CREATE VIEW rt.xrf_claim_type_cds
            AS SELECT 
			touch_id ,
			touch_dt ,
			claim_type_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_claim_type_cds

