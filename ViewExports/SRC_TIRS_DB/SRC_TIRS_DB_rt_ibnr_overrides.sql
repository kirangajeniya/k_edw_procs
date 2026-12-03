CREATE VIEW rt.ibnr_overrides
            AS SELECT 
			trty_key ,
			touch_id ,
			reg_dt ,
			comments_dt ,
			touch_dt ,
			deficit_amt ,
			over_comm_rsrv ,
			estim_lrat_pct ,
			exp_loss_cost_amt ,
			lrat_pct ,
			proj_prem_amt ,
			over_ncr_rsrv ,
			over_sldg_rsrv ,
			reinstmt_prem_amt ,
			ultimate_prem_amt ,
			comments ,
			ultimate_prem_flg ,
			trty_or_fac_flg  FROM AW_SRC.tirs.ibnr_overrides

