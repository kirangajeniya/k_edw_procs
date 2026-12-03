CREATE VIEW rt.xrf_trans_cds
            AS SELECT 
			trans_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			pymt_flg ,
			status_flg  FROM AW_SRC.tirs.xrf_trans_cds

