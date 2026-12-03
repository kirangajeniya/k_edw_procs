-- Database: AW_STG
-- Schema: tirs
-- Procedure: stage_claim_trans

CREATE PROC [tirs].[stage_claim_trans]

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Mar 15 2011 
-- Description: 	Loads records into AW_STG.tirs.claim_trans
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
	SET @v_process_name = 'stage_claim_trans'
	SET @v_source_name = 'claim_trans'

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
SET @qry = 'select * from claim_trans where touch_dt >= TO_DATE(''''' + @v_from + ''''', ''''%Y-%m-%d %H:%M:%S'''') and touch_dt < TO_DATE(''''' + @v_to + ''''', ''''%Y-%m-%d %H:%M:%S'''')'
SET @qry = ' from Openquery(TIRS,''' + @qry + ''')'
SET @qry = 	
'INSERT INTO tirs.claim_trans
		(
			acct_yr , ceded_trty_key , clm_key , clm_no_old , cms_policy_no 
, create_id , lob_key , gl_journal_type , offset_trans_no , recon_key , settl_adj_trans_no , touch_id 
, trans_cd , trans_key , bad_debt_reg_dt , cedent_as_at_dt , entry_dt , entry_tm , pymt_rqst_dt , reg_dt , stmt_create_dt , touch_dt , gl_export_dt 
, brokerage , curnt_xch_base_rt , curnt_xch_us_rt , delta_ac_rsrvs , delta_rsrvs , indmnty_amt , xpns_amt , delta_lae_rsrv_fgu , delta_lae_rsrvs , delta_rsrvs_fgu , indmnty_amt_fgu , xpns_amt_fgu , lmt_xch_rt , reinstmt_amt , rpt_ofc_xch_rt , settl_amt , tax_on_prem , trc_xpns , assumed_ceded_flg , bad_debt_flg , curr_cd , invoice_no 
, late_pymt_txt , lirma_seq_ref , gl_export_flg , pymt_type_cd , reinstmt_due_flg , rpt_ofc_cd 
, rpt_ofc_curr_cd , settl_curr_cd , system_source_txt , trans_no )
			
			SELECT acct_yr , ceded_trty_key , clm_key , clm_no_old , cms_policy_no 
, create_id , lob_key , gl_journal_type , offset_trans_no , recon_key , settl_adj_trans_no , touch_id 
, trans_cd , trans_key , bad_debt_reg_dt , 

CASE cedent_as_at_dt WHEN  ''0133-02-01'' THEN ''2013-02-01'' 
when ''1201-01-01'' then ''2013-01-01'' else cedent_as_at_dt end as cedent_as_at_dt, entry_dt , entry_tm , pymt_rqst_dt , reg_dt , stmt_create_dt , touch_dt , gl_export_dt 
, brokerage , curnt_xch_base_rt , curnt_xch_us_rt , delta_ac_rsrvs , delta_rsrvs , indmnty_amt , xpns_amt , delta_lae_rsrv_fgu , delta_lae_rsrvs , delta_rsrvs_fgu , indmnty_amt_fgu , xpns_amt_fgu , lmt_xch_rt , reinstmt_amt , rpt_ofc_xch_rt , settl_amt , tax_on_prem , trc_xpns , assumed_ceded_flg , bad_debt_flg , curr_cd , invoice_no 
, late_pymt_txt , lirma_seq_ref , gl_export_flg , pymt_type_cd , reinstmt_due_flg , rpt_ofc_cd 
, rpt_ofc_curr_cd , settl_curr_cd , system_source_txt , trans_no '	 + @qry
EXEC (@qry)
--print @qry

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
