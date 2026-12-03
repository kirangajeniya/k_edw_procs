CREATE VIEW rt.xrf_loss_period
            AS SELECT 
			loss_period_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_loss_period

