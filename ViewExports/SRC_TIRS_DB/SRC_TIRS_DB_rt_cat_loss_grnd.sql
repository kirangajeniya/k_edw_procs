CREATE VIEW rt.cat_loss_grnd
            AS SELECT 
			cat_loss_grnd_key ,
			cat_key ,
			ced_co_key ,
			touch_id ,
			reg_dt ,
			touch_dt ,
			loss_pd ,
			curr_cd  FROM AW_SRC.tirs.cat_loss_grnd

