CREATE VIEW rt.xrf_clm_final_disp
            AS SELECT 
			clm_final_disp_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_clm_final_disp

