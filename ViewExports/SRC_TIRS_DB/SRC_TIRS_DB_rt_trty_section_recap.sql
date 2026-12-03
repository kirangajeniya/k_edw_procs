
CREATE VIEW [rt].[trty_section_recap]
            AS SELECT 
			trty_key ,
			section_key ,
			touch_id ,
			touch_dt ,
			trc_estim_prem_us ,
			trc_limit_us ,
			retention_us ,
			lmt_amt_us ,
			subject_amt_us ,
			pml_amt_us ,
			trc_pml_amt_us ,
			estim_prem_amt_us ,
			lob_desc ,
			status_flg  FROM AW_SRC.tirs.trty_section_recap


