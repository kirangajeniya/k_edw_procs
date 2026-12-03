CREATE VIEW rt.xrf_clm_policy_cds
            AS SELECT 
			clm_policy_cd ,
			nature_group_key ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_clm_policy_cds

