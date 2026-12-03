CREATE VIEW rt.xrf_layer_cds
            AS SELECT 
			layer_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_layer_cds

