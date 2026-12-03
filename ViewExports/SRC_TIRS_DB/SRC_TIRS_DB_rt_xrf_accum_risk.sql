CREATE VIEW rt.xrf_accum_risk
            AS SELECT 
			touch_id ,
			touch_dt ,
			accum_risk_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_accum_risk

