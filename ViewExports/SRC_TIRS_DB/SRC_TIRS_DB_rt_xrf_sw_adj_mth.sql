CREATE VIEW rt.xrf_sw_adj_mth
            AS SELECT 
			touch_id ,
			touch_dt ,
			swing_adj_mth_cd ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_sw_adj_mth

