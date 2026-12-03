CREATE VIEW rt.xrf_rpt_ofc
            AS SELECT 
			touch_id ,
			touch_dt ,
			rpt_ofc_cd ,
			rpt_ofc_group ,
			rpt_ofc_nm ,
			rpt_ofc_sched_flg ,
			rpt_ofc_curr_cd ,
			status_flg ,
			rpt_ofc_phone_no ,
			rpt_ofc_fax_no ,
			co_full_nm ,
			co_short_nm ,
			logo_filename ,
			auto_book_flg ,
			trty_or_fac_flg ,
			rpt_ofc_addr ,
			rpt_ofc_city ,
			rpt_ofc_state ,
			rpt_ofc_zip ,
			rpt_ofc_country  FROM AW_SRC.tirs.xrf_rpt_ofc

