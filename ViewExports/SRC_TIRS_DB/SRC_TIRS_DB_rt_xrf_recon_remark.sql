CREATE VIEW rt.xrf_recon_remark
            AS SELECT 
			remark_no ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_recon_remark

