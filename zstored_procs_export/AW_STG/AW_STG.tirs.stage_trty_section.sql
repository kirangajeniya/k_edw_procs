-- Database: AW_STG
-- Schema: tirs
-- Procedure: stage_trty_section

CREATE PROC tirs.stage_trty_section

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Mar 15 2011 
-- Description: 	Loads records into AW_STG.tirs.trty_section
-- Revision: 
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
	SET @v_process_name = 'stage_trty_section'
	SET @v_source_name = 'trty_section'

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
SET @qry = 'select * from trty_section where touch_dt >= TO_DATE(''''' + @v_from + ''''', ''''%Y-%m-%d %H:%M:%S'''') and touch_dt < TO_DATE(''''' + @v_to + ''''', ''''%Y-%m-%d %H:%M:%S'''')'
SET @qry = ' from Openquery(TIRS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO tirs.trty_section
		(
			section_key , alae_cd , attachment_cd , basis_place_cd , cm_extension_mo , cm_trig_cd , sunrise_policy_cd 
, sunset_clause_cd , sunset_mo , touch_id , trty_key , trty_type_cd , loss_period_cd , pol_avg_mo , pol_max_mo , prem_rt_basis_cd 
, section_no , sir_ded_cd , coverage_cd , date_on_cd 
, extended_avg_mo , extended_max_mo , layer_cd , loss_basis_cd , bond_incept_dt , cm_retro_dt , common_expir_dt , common_incept_dt , pol_avg_retro_dt , pol_max_retro_dt , swing_end_block_dt , swing_first_due_dt , touch_dt , prem_adj_dt , prem_adj_dt_final , sunrise_incept_dt , sunrise_loss_dt , sunrise_term_dt , swing_beg_block_dt , actual_sign_ln_pct , cm_max_pol_lmt , cm_prem_pct 
, cm_rsrv_trig_amt , co_ins_factor_pct , discov_thresh_amt , swing_other_pct , swing_prov_pct , trc_gross_pct , alae_pct , reluctance_factor , standard_deviation , swing_adj_base_pct , swing_max_pct , swing_min_pct , estimated_loss , loss_load_plus , loss_load_times , max_no_of_lines 
, occ_max_pol_lmt , occ_prem_pct , bond_incept_flg , co_ins_factor_flg , co_ins_factor_prem , prem_adj_freq_cd , program_nm , qualify_loss_txt , swing_freq_cd , swing_method_cd 
, trty_ref_old , delete_flg 
)
			SELECT section_key , alae_cd , attachment_cd , basis_place_cd , cm_extension_mo , cm_trig_cd , sunrise_policy_cd 
, sunset_clause_cd , sunset_mo , touch_id , trty_key , trty_type_cd , loss_period_cd , pol_avg_mo , pol_max_mo , prem_rt_basis_cd 
, section_no , sir_ded_cd , coverage_cd , date_on_cd 
, extended_avg_mo , extended_max_mo , layer_cd , loss_basis_cd , bond_incept_dt , cm_retro_dt , common_expir_dt , common_incept_dt , pol_avg_retro_dt , pol_max_retro_dt , swing_end_block_dt , swing_first_due_dt , touch_dt , prem_adj_dt , prem_adj_dt_final , sunrise_incept_dt , sunrise_loss_dt , sunrise_term_dt , swing_beg_block_dt , actual_sign_ln_pct , cm_max_pol_lmt , cm_prem_pct 
, cm_rsrv_trig_amt , co_ins_factor_pct , discov_thresh_amt , swing_other_pct , swing_prov_pct , trc_gross_pct , alae_pct , reluctance_factor , standard_deviation , swing_adj_base_pct , swing_max_pct , swing_min_pct , estimated_loss , loss_load_plus , loss_load_times , max_no_of_lines 
, occ_max_pol_lmt , occ_prem_pct , bond_incept_flg , co_ins_factor_flg , co_ins_factor_prem , prem_adj_freq_cd , program_nm , qualify_loss_txt , swing_freq_cd , swing_method_cd 
, trty_ref_old , delete_flg 
'	 + @qry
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
