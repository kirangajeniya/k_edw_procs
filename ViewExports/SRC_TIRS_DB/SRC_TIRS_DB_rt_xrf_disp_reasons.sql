CREATE VIEW rt.xrf_disp_reasons
            AS SELECT 
			disputed_reason_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_disp_reasons

