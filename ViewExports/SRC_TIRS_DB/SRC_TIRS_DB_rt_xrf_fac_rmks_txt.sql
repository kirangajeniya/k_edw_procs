CREATE VIEW rt.xrf_fac_rmks_txt
            AS SELECT 
			remarks_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			desc_header ,
			status_flg  FROM AW_SRC.tirs.xrf_fac_rmks_txt

