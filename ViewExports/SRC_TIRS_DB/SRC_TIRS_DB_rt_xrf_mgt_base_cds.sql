CREATE VIEW rt.xrf_mgt_base_cds
            AS SELECT 
			mgt_xpns_base_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_mgt_base_cds

