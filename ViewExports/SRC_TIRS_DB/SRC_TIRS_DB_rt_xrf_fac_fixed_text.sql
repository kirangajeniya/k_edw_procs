CREATE VIEW rt.xrf_fac_fixed_text
            AS SELECT 
			fixed_text_cd ,
			touch_id ,
			touch_dt ,
			fixed_text ,
			title ,
			status_flg  FROM AW_SRC.tirs.xrf_fac_fixed_text

