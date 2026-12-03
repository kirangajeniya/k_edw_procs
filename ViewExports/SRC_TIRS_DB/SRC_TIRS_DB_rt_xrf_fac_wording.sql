CREATE VIEW rt.xrf_fac_wording
            AS SELECT 
			wording_cd ,
			touch_id ,
			touch_dt ,
			wording_txt ,
			ceding_ret_flg ,
			pct_flg ,
			pol_limits_flg ,
			pro_cas_flg ,
			reinsur_acc_flg ,
			status_flg  FROM AW_SRC.tirs.xrf_fac_wording

