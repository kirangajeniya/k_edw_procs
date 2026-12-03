CREATE VIEW rt.fpps_property_info
            AS SELECT 
			fpps_property_key ,
			fpps_peril_cd ,
			peril_num ,
			section_key ,
			touch_id ,
			trty_key ,
			touch_dt ,
			peril_deductible ,
			peril_tiv ,
			deduct_pct ,
			max_deduct_amt ,
			sublimit_amt ,
			peril_prem_amt ,
			estimated_loss ,
			standard_deviation ,
			peril_in_balance  FROM AW_SRC.tirs.fpps_property_info

