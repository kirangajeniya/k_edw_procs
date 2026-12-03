CREATE VIEW rt.xrf_prem_rt_cds
            AS SELECT 
			prem_rt_basis_cd ,
			touch_id ,
			touch_dt ,
			desc_txt ,
			status_flg  FROM AW_SRC.tirs.xrf_prem_rt_cds

