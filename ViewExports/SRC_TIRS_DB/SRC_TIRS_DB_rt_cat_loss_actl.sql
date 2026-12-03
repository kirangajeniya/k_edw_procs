CREATE VIEW rt.cat_loss_actl
            AS SELECT 
			cat_loss_actl_key ,
			cat_key ,
			clm_key ,
			trty_key ,
			touch_id ,
			cedent_as_at_dt ,
			reg_dt ,
			touch_dt ,
			os_losses ,
			loss_pd ,
			curr_cd ,
			trty_ref_old  FROM AW_SRC.tirs.cat_loss_actl

