CREATE VIEW rt.cat_loss_proj
            AS SELECT 
			cat_loss_proj_key ,
			cat_key ,
			trty_key ,
			touch_id ,
			reg_dt ,
			touch_dt ,
			loss_pd ,
			curr_cd ,
			trty_ref_old  FROM AW_SRC.tirs.cat_loss_proj

