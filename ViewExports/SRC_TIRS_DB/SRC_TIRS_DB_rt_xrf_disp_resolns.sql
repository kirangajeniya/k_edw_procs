CREATE VIEW rt.xrf_disp_resolns
            AS SELECT 
			disputed_resoln_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_disp_resolns

