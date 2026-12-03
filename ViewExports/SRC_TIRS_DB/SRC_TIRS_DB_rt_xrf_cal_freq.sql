CREATE VIEW rt.xrf_cal_freq
            AS SELECT 
			touch_id ,
			touch_dt ,
			cal_freq_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_cal_freq

