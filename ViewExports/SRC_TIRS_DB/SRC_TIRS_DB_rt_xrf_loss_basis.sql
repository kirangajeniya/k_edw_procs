CREATE VIEW rt.xrf_loss_basis
            AS SELECT 
			loss_basis_cd ,
			touch_dt ,
			desc_txt ,
			status_flg ,
			touch_id  FROM AW_SRC.tirs.xrf_loss_basis

