CREATE VIEW rt.fac_eng_uep_detail
            AS SELECT 
			fac_eng_uep_key ,
			alop_period ,
			construct_period ,
			maintenance_period ,
			mb_cover_period ,
			mlop_period ,
			testing_period ,
			touch_id ,
			trty_key ,
			touch_dt ,
			alop_pct ,
			ceded_pct ,
			construct_pct ,
			cpe_pct ,
			maintenance_pct ,
			mb_cover_pct ,
			mlop_pct ,
			net_written_prem ,
			testing_pct ,
			tpl_pct ,
			earnings_type  FROM AW_SRC.tirs.fac_eng_uep_detail

