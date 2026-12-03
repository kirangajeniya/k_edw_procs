CREATE VIEW rt.xrf_y2k_expo_cds
            AS SELECT 
			touch_id ,
			touch_dt ,
			y2k_expo_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_y2k_expo_cds

