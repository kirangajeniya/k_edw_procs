-- Database: AW_STG
-- Schema: tirs
-- Procedure: stage_trty_ceded_factor

CREATE PROC tirs.stage_trty_ceded_factor

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Mar 15 2011 
-- Description: 	Loads records into AW_STG.tirs.trty_ceded_factor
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
	SET @v_process_name = 'stage_trty_ceded_factor'
	SET @v_source_name = 'trty_ceded_factor'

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
SET @qry = 'select * from trty_ceded_factor where touch_dt >= TO_DATE(''''' + @v_from + ''''', ''''%Y-%m-%d %H:%M:%S'''') and touch_dt < TO_DATE(''''' + @v_to + ''''', ''''%Y-%m-%d %H:%M:%S'''')'
SET @qry = ' from Openquery(TIRS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO tirs.trty_ceded_factor
		(
			ceded_factor_key , annuities_reserv_f , brokerage_f , comm_f , cash_loss_adv_am_f , cash_loss_refund_f , zur_cont_fund_f , zur_iocr_f , touch_id , trty_key , unearned_prem_f , xch_diff_f , xpns_amt_f , zur_ibnr_f 
, rpt_ibnr_f , rpt_lae_f , sldg_comm_amt_f 
, tax_nonrefund_f , tax_on_prem_f , tax_refund_f , port_loss_out_am_f , port_prem_in_amt_f , port_prem_out_am_f , prem_wr_f , prov_comm_amt_f , return_prem_f , os_lae_f , os_losses_f , other_return_pre_f , overrider_comm_a_f , pft_comm_pd_f 
, port_loss_in_amt_f , lae_f 
, loss_pd_f , loss_refund_f , math_reserve_f , no_clm_rebate_f , no_clm_rebate_rs_f , funds_rel_prem_f , funds_wth_loss_f , funds_wth_prem_f , gross_prem_f , int_funds_gross_f , int_funds_wth_f , dac_assets_f , def_prem_rel_f , def_prem_wth_f 
, deferred_comm_am_f , fire_prevent_fun_f , funds_rel_loss_f , touch_dt , ceded_acct_curr )
			SELECT ceded_factor_key , annuities_reserv_f , brokerage_f , comm_f , cash_loss_adv_am_f , cash_loss_refund_f , zur_cont_fund_f , zur_iocr_f , touch_id , trty_key , unearned_prem_f , xch_diff_f , xpns_amt_f , zur_ibnr_f 
, rpt_ibnr_f , rpt_lae_f , sldg_comm_amt_f 
, tax_nonrefund_f , tax_on_prem_f , tax_refund_f , port_loss_out_am_f , port_prem_in_amt_f , port_prem_out_am_f , prem_wr_f , prov_comm_amt_f , return_prem_f , os_lae_f , os_losses_f , other_return_pre_f , overrider_comm_a_f , pft_comm_pd_f 
, port_loss_in_amt_f , lae_f 
, loss_pd_f , loss_refund_f , math_reserve_f , no_clm_rebate_f , no_clm_rebate_rs_f , funds_rel_prem_f , funds_wth_loss_f , funds_wth_prem_f , gross_prem_f , int_funds_gross_f , int_funds_wth_f , dac_assets_f , def_prem_rel_f , def_prem_wth_f 
, deferred_comm_am_f , fire_prevent_fun_f , funds_rel_loss_f , touch_dt , ceded_acct_curr '	 + @qry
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
