-- Database: AW_STG
-- Schema: tirs
-- Procedure: stage_trty_loss_limit

CREATE PROC tirs.stage_trty_loss_limit

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Mar 15 2011 
-- Description: 	Loads records into AW_STG.tirs.trty_loss_limit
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
	SET @v_process_name = 'stage_trty_loss_limit'
	SET @v_source_name = 'trty_loss_limit'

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
SET @qry = 'select * from trty_loss_limit where touch_dt >= TO_DATE(''''' + @v_from + ''''', ''''%Y-%m-%d %H:%M:%S'''') and touch_dt < TO_DATE(''''' + @v_to + ''''', ''''%Y-%m-%d %H:%M:%S'''')'
SET @qry = ' from Openquery(TIRS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO tirs.trty_loss_limit
		(
			loss_lmt_key , aggr_lmt_cd , annl_aggr_lmt_cd , cap_lrat_cd , occ_lmt_cd , section_key , trty_key , warranty_risk_cd 
, warranty_risk_no , touch_id , index_type , touch_dt , index_dt , aggr_lmt_amt , aggr_lmt_pct , annl_aggr_lmt_amt , annl_aggr_lmt_pct , cap_lrat_amt 
, cap_lrat_pct , xpl_amt , xpl_annl_aggr_amt , xpl_pct , index_no , occ_lmt_amt , occ_lmt_pct , part_cedco_takeback_pct , part_lrat_beg , part_lrat_end , warranty_indust , eco_annl_aggr_amt 
, eco_pct , franchise_est_amt , franchise_max_amt , franchise_min_amt , margin_pct , cedco_takeback_pct , corr_lrat_beg , corr_lrat_end , corr_xch_rt_beg , corr_xch_rt_end , eco_amt , aggr_lmt_flg , annl_aggr_lmt_flg , cap_lrat_flg , eco_in_lmt_flg , idx_txt , occ_lmt_flg 
, trty_ref_old , warranty_curr_cd , xpl_in_lmt_flg , index_nm , index_curr 
)
			SELECT loss_lmt_key , aggr_lmt_cd , annl_aggr_lmt_cd , cap_lrat_cd , occ_lmt_cd , section_key , trty_key , warranty_risk_cd 
, warranty_risk_no , touch_id , index_type , touch_dt , index_dt , aggr_lmt_amt , aggr_lmt_pct , annl_aggr_lmt_amt , annl_aggr_lmt_pct , cap_lrat_amt 
, cap_lrat_pct , xpl_amt , xpl_annl_aggr_amt , xpl_pct , index_no , occ_lmt_amt , occ_lmt_pct , part_cedco_takeback_pct , part_lrat_beg , part_lrat_end , warranty_indust , eco_annl_aggr_amt 
, eco_pct , franchise_est_amt , franchise_max_amt , franchise_min_amt , margin_pct , cedco_takeback_pct , corr_lrat_beg , corr_lrat_end , corr_xch_rt_beg , corr_xch_rt_end , eco_amt , aggr_lmt_flg , annl_aggr_lmt_flg , cap_lrat_flg , eco_in_lmt_flg , idx_txt , occ_lmt_flg 
, trty_ref_old , warranty_curr_cd , xpl_in_lmt_flg , index_nm , index_curr 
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
