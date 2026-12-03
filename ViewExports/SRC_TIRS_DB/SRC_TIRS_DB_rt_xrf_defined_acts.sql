CREATE VIEW rt.xrf_defined_acts
            AS SELECT 
			touch_id ,
			touch_dt ,
			defined_acts_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_defined_acts

