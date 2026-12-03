-- Database: AW_STG
-- Schema: tirs
-- Procedure: stage_trty_master


CREATE PROC tirs.stage_trty_master

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Mar 15 2011 
-- Description: 	Loads records into AW_STG.tirs.trty_master
-- Revision:  2014-10-15 tq Add actuarial id
----------------------------------------------------------------------------'

	AS

	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
	@v_checkpoint BIGINT ,
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) 

	SET @v_error = 0
	SET @v_process_name = 'stage_trty_master'
	SET @v_source_name = 'trty_master'

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY
	BEGIN TRANSACTION

SET @qry = ''
--SET @qry = 'select * from trty_master where touch_dt >= TO_DATE(''''' + @v_from + ''''', ''''%Y-%m-%d %H:%M:%S'''') and touch_dt < TO_DATE(''''' + @v_to + ''''', ''''%Y-%m-%d %H:%M:%S'''')'
SET @qry = 'select * from trty_master '

SET @qry = ' from Openquery(TIRS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO tirs.trty_master
		(
			assoc_trty_no , bill_co_br_key , bill_co_key , brkr_br_key , brkr_key , canc_cd , hzd_form_yr , naics_key , state_cd , warrant_cd , wording_cd , wth_security_cd , aggregate_cd , cert_status_cd , clr_key , decline_cd , hzd_forms_cd , trty_key , trty_no , und_id_current , und_id_orig , underly_com_br_key , version_no 
, sched_f_co_key , stop_pymt_cd 
, sub_dept_key , touch_id 
, tpa_br_key , tpa_key , port_prem_out_type , port_prem_outbasis , premium_warranty , remit_days 
, report_days , sched_f_co_br_key , port_loss_in_type , port_loss_inbasis , port_loss_out_type , port_loss_outbasis , port_prem_in_type , port_prem_inbasis 
, mga_br_key , mga_key , num_of_installs , pnoc_by_cd , port_freq_loss_yr 
, port_freq_prem_yr , dwngrd_period_cd , dwngrd_rating_cd , dwngrd_thresh_cd , exposure_cd , group_key , life_payback_prd , ceding_co_key , clm_corresp_br_key , confirm_days , country_cd , date_on_cd 
, dwngrd_action_cd , canc_by_cd , canc_days , cap_loss_basis , cash_adv_days , cat_model_type_cd , ceding_co_br_key , active_dt , bind_dt , canc_dt , cap_prem_due_dt , cert_issue_dt , create_dt , warrant_dt , ceding_eff_dt , ceding_expir_dt 
, engin_construc_dt , engin_maint_dt , engin_test_dt , hzd_retro_dt 
, orig_expir_dt , reactivate_dt , stop_pymt_dt , terms_of_trd_dt , touch_dt , version_dt , effective_dt , expiration_dt , inception_dt , last_uw_audit_dt , multi_yr_from_dt , multi_yr_to_dt , cash_adv_oc 
, cash_adv_us , actual_sign_pct , auth_ln_pct 
, cap_dep_prem , cap_flat_prem , cap_lmt , cap_min_prem 
, xs_prim_amt , xs_sir_amt , xs_undln_amt , part1_of_amt , part2_of_amt , policy_lmt_amt , excess_amt 
, wording_pct , xs_ded_amt 
, wth_loss_pct , wth_oth_pct 
, wth_prem_pct , wth_tax_loss_amt , wth_tax_prem_amt , attach_amt , total_primary_pct , total_retro_pct , trc_co_part_pct , wth_int_loss_pct , wth_int_oth_pct , wth_int_prem_pct , port_prem_in_pct , port_prem_out_pct , retro_fac_pct , retro_trty_pct , slip_order_pct , slip_order_sign_ln , init_epi_usd , life_finance_amt , life_interest_rt , loss_ratio , port_loss_in_pct , port_loss_out_pct , ceded_retro_pct , ceding_co_retent , estim_sign_ln_pct 
, expected_margin , gross_up_prem_pct , init_epi_base , cap_retention , cap_rt , cap_subj_prem_amt , cash_adv_not_amt , ceded_min_attach , ceded_max_limit , lead_co_nm , life_int_rt_basis , trty_nm , trty_nm_upper , wth_int_oth_desc , wth_oth_desc , city_nm , cond_req1_txt , cond_req2_txt 
, cover_txt , loc , peril_txt , accommod_bus_flg , accum_risk_cd , actuarial_flg , ale_cut_flg , annl_loss_rsrv_flg , assumed_ceded_flg , risk_grp_flg , tfp_flg , uniform_flg , wording_flg , cond_inspect_flg , cond_stmtval_flg , cond_ulpolicy_flg , hzd_mnscript_flg , prem_pymt_flg , putnam_flg , y2k_expo_cd , trty_or_fac_flg , concur_flg , cond_appl_flg , cond_closings_flg , cond_dbrpt_flg , unusual_loss_flg , us_coast_flg , vat_cd , workers_comp_flg , worldcat_used_flg , wth_freq_cd , terror_expo_cd , trc_lead_flg , trty_ref_old , uep_calc_flg 
, und_yr , underly_policy_no , qc_reviewed_flg , rating_model_flg , rpt_ofc_cd , status_flg , stop_pymt_flg , subject_prem_cd , ny_corp_cover_flg , os_lae_rpt_flg , overview_flg , part_ovr_flg , priority_cd , pro_xol_flg , lirma_ref_no , lloyds_box_flg , nbc_exposure_cd , new_renew_flg 
, no_subsequent_flg , non_trad_flg , full_hist_flg , fully_executed_flg , init_base_curr_cd 
, inuring_reins_flg , lirma_flg 
, lirma_psac_no , data_with_flg , defined_acts_cd , deposit_freq_cd , dwngrd_clause_flg , dwngrd_two_way_flg , file_made_flg , continuous_flg , corp_cover_flg , data_cap_flg , data_cash_flg , data_notepad_flg , data_port_flg , ceding_co_contact 
, ceding_co_ref , clm_corresp_cntact , clm_rpt_flg , comparison_flg , contigent_comm_flg 
, cap_net_out_flg , cap_unlimited_flg , cash_adv_curr_cd , cash_adv_off_flg , cat_model_version , ceded_trty_fac_flg , base_curr_cd , bill_co_ref , bill_contact , brkr_contact_nm , brkr_ref_no 
, canc_freq_cd , actrl_id )
			SELECT assoc_trty_no , bill_co_br_key , bill_co_key , brkr_br_key , brkr_key , canc_cd , hzd_form_yr , naics_key , state_cd , warrant_cd , wording_cd , wth_security_cd , aggregate_cd , cert_status_cd , clr_key , decline_cd , hzd_forms_cd , trty_key , trty_no , und_id_current , und_id_orig , underly_com_br_key , version_no 
, sched_f_co_key , stop_pymt_cd 
, sub_dept_key , touch_id 
, tpa_br_key , tpa_key , port_prem_out_type , port_prem_outbasis , premium_warranty , remit_days 
, report_days , sched_f_co_br_key , port_loss_in_type , port_loss_inbasis , port_loss_out_type , port_loss_outbasis , port_prem_in_type , port_prem_inbasis 
, mga_br_key , mga_key , num_of_installs , pnoc_by_cd , port_freq_loss_yr 
, port_freq_prem_yr , dwngrd_period_cd , dwngrd_rating_cd , dwngrd_thresh_cd , exposure_cd , group_key , life_payback_prd , ceding_co_key , clm_corresp_br_key , confirm_days , country_cd , date_on_cd 
, dwngrd_action_cd , canc_by_cd , canc_days , cap_loss_basis , cash_adv_days , cat_model_type_cd , ceding_co_br_key , active_dt , bind_dt , canc_dt , cap_prem_due_dt , cert_issue_dt , create_dt , warrant_dt , ceding_eff_dt , ceding_expir_dt 
, engin_construc_dt , engin_maint_dt , engin_test_dt , hzd_retro_dt 
, orig_expir_dt , reactivate_dt , stop_pymt_dt , terms_of_trd_dt , touch_dt , version_dt , effective_dt , expiration_dt , inception_dt , last_uw_audit_dt , multi_yr_from_dt , multi_yr_to_dt , cash_adv_oc 
, cash_adv_us , actual_sign_pct , auth_ln_pct 
, cap_dep_prem , cap_flat_prem , cap_lmt , cap_min_prem 
, xs_prim_amt , xs_sir_amt , xs_undln_amt , part1_of_amt , part2_of_amt , policy_lmt_amt , excess_amt 
, wording_pct , xs_ded_amt 
, wth_loss_pct , wth_oth_pct 
, wth_prem_pct , wth_tax_loss_amt , wth_tax_prem_amt , attach_amt , total_primary_pct , total_retro_pct , trc_co_part_pct , wth_int_loss_pct , wth_int_oth_pct , wth_int_prem_pct , port_prem_in_pct , port_prem_out_pct , retro_fac_pct , retro_trty_pct , slip_order_pct , slip_order_sign_ln , init_epi_usd , life_finance_amt , life_interest_rt , loss_ratio , port_loss_in_pct , port_loss_out_pct , ceded_retro_pct , ceding_co_retent , estim_sign_ln_pct 
, expected_margin , gross_up_prem_pct , init_epi_base , cap_retention , cap_rt , cap_subj_prem_amt , cash_adv_not_amt , ceded_min_attach , ceded_max_limit , lead_co_nm , life_int_rt_basis , trty_nm , trty_nm_upper , wth_int_oth_desc , wth_oth_desc , city_nm , cond_req1_txt , cond_req2_txt 
, cover_txt , loc , peril_txt , accommod_bus_flg , accum_risk_cd , actuarial_flg , ale_cut_flg , annl_loss_rsrv_flg , assumed_ceded_flg , risk_grp_flg , tfp_flg , uniform_flg , wording_flg , cond_inspect_flg , cond_stmtval_flg , cond_ulpolicy_flg , hzd_mnscript_flg , prem_pymt_flg , putnam_flg , y2k_expo_cd , trty_or_fac_flg , concur_flg , cond_appl_flg , cond_closings_flg , cond_dbrpt_flg , unusual_loss_flg , us_coast_flg , vat_cd , workers_comp_flg , worldcat_used_flg , wth_freq_cd , terror_expo_cd , trc_lead_flg , trty_ref_old , uep_calc_flg 
, und_yr , underly_policy_no , qc_reviewed_flg , rating_model_flg , rpt_ofc_cd , status_flg , stop_pymt_flg , subject_prem_cd , ny_corp_cover_flg , os_lae_rpt_flg , overview_flg , part_ovr_flg , priority_cd , pro_xol_flg , lirma_ref_no , lloyds_box_flg , nbc_exposure_cd , new_renew_flg 
, no_subsequent_flg , non_trad_flg , full_hist_flg , fully_executed_flg , init_base_curr_cd 
, inuring_reins_flg , lirma_flg 
, lirma_psac_no , data_with_flg , defined_acts_cd , deposit_freq_cd , dwngrd_clause_flg , dwngrd_two_way_flg , file_made_flg , continuous_flg , corp_cover_flg , data_cap_flg , data_cash_flg , data_notepad_flg , data_port_flg , ceding_co_contact 
, ceding_co_ref , clm_corresp_cntact , clm_rpt_flg , comparison_flg , contigent_comm_flg 
, cap_net_out_flg , cap_unlimited_flg , cash_adv_curr_cd , cash_adv_off_flg , cat_model_version , ceded_trty_fac_flg , base_curr_cd , bill_co_ref , bill_contact , brkr_contact_nm , brkr_ref_no 
, canc_freq_cd , actrl_id '	 + @qry
EXEC (@qry)
	/*Collect values for the etl_contoller:*/
	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	/*Log the process to the etl_controller table:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SET @v_data_datetime = CAST(@v_to AS DATETIME)

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key 

		COMMIT TRANSACTION
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

	/*Log the process to the etl_controller table:*/
		SET @v_process_end_datetime = CURRENT_TIMESTAMP
		SET @v_error = ERROR_NUMBER()
		SET @v_error_severity = ERROR_SEVERITY() ;
		SET @v_error_state = ERROR_STATE() ;

	SET @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ ISNULL(CAST(@v_data_datetime AS VARCHAR), 'NULL') + ' and '
		+ ISNULL(CAST(@v_process_end_datetime AS VARCHAR), 'NULL') + ' .'

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key

	/*Log the error into the error_log table */
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'

	/*Still need to raise the Error back to SQL Agent*/
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH

