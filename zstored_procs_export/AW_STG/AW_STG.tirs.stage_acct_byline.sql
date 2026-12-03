-- Database: AW_STG
-- Schema: tirs
-- Procedure: stage_acct_byline

CREATE PROC [tirs].[stage_acct_byline]

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Mar 15 2011 
-- Description: 	Loads records into AW_STG.tirs.acct_byline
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
	SET @v_process_name = 'stage_acct_byline'
	SET @v_source_name = 'acct_byline'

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
SET @qry = 'select * from acct_byline where touch_dt >= TO_DATE(''''' + @v_from + ''''', ''''%Y-%m-%d %H:%M:%S'''') and touch_dt < TO_DATE(''''' + @v_to + ''''', ''''%Y-%m-%d %H:%M:%S'''')'
SET @qry = ' from Openquery(TIRS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO tirs.acct_byline
		(
			byline_key , doc_key 
, doc_no , pr_cls_cd , puc_cd , set_cashloss_h_key 
, set_fundprem_r_key , touch_id , set_cashloss_r_key , set_defprem_h_key , set_defprem_r_key , set_fundloss_h_key , set_fundloss_r_key , set_fundprem_h_key , touch_dt , brokerage , cash_loss_adv_amt , cash_loss_refund , comm , dac_assets , def_prem_rel , zur_ibnr , zur_cont_fund , math_reserve , annuities_reserve , zur_iocr , int_funds_gross , tax_on_prem , tax_refund , unearned_prem , xch_diff , xpns_amt , prov_comm_amt , return_prem , rpt_ibnr , rpt_lae , sldg_comm_amt , tax_nonrefund 
, pft_comm_pd , port_loss_in_amt , port_loss_out_amt 
, port_prem_in_amt , port_prem_out_amt , prem_wr , no_clm_rebate , no_clm_rebate_rsrv , os_lae , os_losses , overrider_comm_amt , other_return_prem , funds_wth_prem , gross_prem , int_funds_wth , lae , loss_pd 
, loss_refund , def_prem_wth , deferred_comm_amt , fire_prevent_fund , funds_rel_loss , funds_rel_prem , funds_wth_loss , system_source_txt , trty_ref_old , trty_or_fac_flg 
)
			SELECT byline_key , doc_key 
, doc_no , pr_cls_cd , puc_cd , set_cashloss_h_key 
, set_fundprem_r_key , touch_id , set_cashloss_r_key , set_defprem_h_key , set_defprem_r_key , set_fundloss_h_key , set_fundloss_r_key , set_fundprem_h_key , touch_dt , brokerage , cash_loss_adv_amt , cash_loss_refund , comm , dac_assets , def_prem_rel , zur_ibnr , zur_cont_fund , math_reserve , annuities_reserve , zur_iocr , int_funds_gross , tax_on_prem , tax_refund , unearned_prem , xch_diff , xpns_amt , prov_comm_amt , return_prem , rpt_ibnr , rpt_lae , sldg_comm_amt , tax_nonrefund 
, pft_comm_pd , port_loss_in_amt , port_loss_out_amt 
, port_prem_in_amt , port_prem_out_amt , prem_wr , no_clm_rebate , no_clm_rebate_rsrv , os_lae , os_losses , overrider_comm_amt , other_return_prem , funds_wth_prem , gross_prem , int_funds_wth , lae , loss_pd 
, loss_refund , def_prem_wth , deferred_comm_amt , fire_prevent_fund , funds_rel_loss , funds_rel_prem , funds_wth_loss , system_source_txt , trty_ref_old , trty_or_fac_flg 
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
