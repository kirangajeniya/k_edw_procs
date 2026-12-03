-- Database: AW_STG
-- Schema: tirs
-- Procedure: stage_trty_life_acturial

CREATE PROC tirs.stage_trty_life_acturial

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Mar 15 2011 
-- Description: 	Loads records into AW_STG.tirs.trty_life_acturial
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
	SET @v_process_name = 'stage_trty_life_acturial'
	SET @v_source_name = 'trty_life_acturial'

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
SET @qry = 'select * from trty_life_acturial where touch_dt >= TO_DATE(''''' + @v_from + ''''', ''''%Y-%m-%d %H:%M:%S'''') and touch_dt < TO_DATE(''''' + @v_to + ''''', ''''%Y-%m-%d %H:%M:%S'''')'
SET @qry = ' from Openquery(TIRS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO tirs.trty_life_acturial
		(
			trty_key , lapse_rate_years , touch_id , touch_dt , interest_rate_p , interest_rate_s , interest_rate_r , risk_disc_rate_p , risk_disc_rate_s , risk_disc_rate_r , profit_loading_p , profit_loading_s 
, profit_loading_r , irr_p , financing_amount , expenses_pct_p , expenses_pct_s , expenses_pct_r , expenses_fixed_p , expenses_fixed_s , expenses_fixed_r , dread_adjust_a_r , dread_adjust_k_r , dread_adjust_b_r , dread_sel_disc_p , dread_sel_disc_s 
, dread_sel_disc_r , dread_adjust_a_p 
, dread_adjust_k_p , dread_adjust_b_p , dread_adjust_a_s , dread_adjust_k_s , dread_adjust_b_s , mobid_adjust_a_r , mobid_adjust_k_r , mobid_adjust_b_r , mobid_sel_disc_p , mobid_sel_disc_s , mobid_sel_disc_r , mobid_adjust_a_p , mobid_adjust_k_p , mobid_adjust_b_p , mobid_adjust_a_s , mobid_adjust_k_s , mobid_adjust_b_s 
, mort_adjust_a_r , mort_adjust_k_r , mort_adjust_b_r , mort_sel_disc_p , mort_sel_disc_s 
, mort_sel_disc_r , mort_adjust_a_p 
, mort_adjust_k_p , mort_adjust_b_p , mort_adjust_a_s , mort_adjust_k_s , mort_adjust_b_s , financing_rate_p , financing_rate_s , financing_rate_r 
, inflation_p , inflation_s , inflation_r , financing_text_p , financing_text_s , financing_text_r , mort_table_p , mort_table_s , mort_table_r , financing_curr_cd , mobid_table_p , mobid_table_s , mobid_table_r , dread_disease_p , dread_disease_s , dread_disease_r )
			SELECT trty_key , lapse_rate_years , touch_id , touch_dt , interest_rate_p , interest_rate_s , interest_rate_r , risk_disc_rate_p , risk_disc_rate_s , risk_disc_rate_r , profit_loading_p , profit_loading_s 
, profit_loading_r , irr_p , financing_amount , expenses_pct_p , expenses_pct_s , expenses_pct_r , expenses_fixed_p , expenses_fixed_s , expenses_fixed_r , dread_adjust_a_r , dread_adjust_k_r , dread_adjust_b_r , dread_sel_disc_p , dread_sel_disc_s 
, dread_sel_disc_r , dread_adjust_a_p 
, dread_adjust_k_p , dread_adjust_b_p , dread_adjust_a_s , dread_adjust_k_s , dread_adjust_b_s , mobid_adjust_a_r , mobid_adjust_k_r , mobid_adjust_b_r , mobid_sel_disc_p , mobid_sel_disc_s , mobid_sel_disc_r , mobid_adjust_a_p , mobid_adjust_k_p , mobid_adjust_b_p , mobid_adjust_a_s , mobid_adjust_k_s , mobid_adjust_b_s 
, mort_adjust_a_r , mort_adjust_k_r , mort_adjust_b_r , mort_sel_disc_p , mort_sel_disc_s 
, mort_sel_disc_r , mort_adjust_a_p 
, mort_adjust_k_p , mort_adjust_b_p , mort_adjust_a_s , mort_adjust_k_s , mort_adjust_b_s , financing_rate_p , financing_rate_s , financing_rate_r 
, inflation_p , inflation_s , inflation_r , financing_text_p , financing_text_s , financing_text_r , mort_table_p , mort_table_s , mort_table_r , financing_curr_cd , mobid_table_p , mobid_table_s , mobid_table_r , dread_disease_p , dread_disease_s , dread_disease_r '	 + @qry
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
