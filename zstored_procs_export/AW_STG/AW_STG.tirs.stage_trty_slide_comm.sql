-- Database: AW_STG
-- Schema: tirs
-- Procedure: stage_trty_slide_comm

CREATE PROC tirs.stage_trty_slide_comm

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Mar 15 2011 
-- Description: 	Loads records into AW_STG.tirs.trty_slide_comm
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
	SET @v_process_name = 'stage_trty_slide_comm'
	SET @v_source_name = 'trty_slide_comm'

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
SET @qry = 'select * from trty_slide_comm where touch_dt >= TO_DATE(''''' + @v_from + ''''', ''''%Y-%m-%d %H:%M:%S'''') and touch_dt < TO_DATE(''''' + @v_to + ''''', ''''%Y-%m-%d %H:%M:%S'''')'
SET @qry = ' from Openquery(TIRS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO tirs.trty_slide_comm
		(
			sldg_comm_key , acq_key , credit_carry_fwd , deficit_carry_fwd , sldg_no , trty_key , touch_id , sldg_first_adj_dt , sldg_final_adj_dt , touch_dt 
, credit_attach_pt , deficit_attach_pt , sldg_comm1_pct , sldg_comm2_pct 
, sldg_comm3_pct , sldg_lrat1 , ibnr_factor_42 , ibnr_factor_6 , ibnr_factor_12 , ibnr_factor_18 , ibnr_factor_24 , ibnr_factor_30 , ibnr_factor_36 , sldg_prov_comm , sldg_pivot1_comm , sldg_pivot2_comm , sldg_pivot1_lrat , sldg_pivot2_lrat , ibnr_factor_0 , sldg_lrat2 , sldg_lrat3 , sldg_max_comm , sldg_max_lrat , sldg_min_comm , sldg_min_lrat 
, comm_type_flg , sldg_adj_freq_cd , sldg_prem_basis_cd )
			SELECT sldg_comm_key , acq_key , credit_carry_fwd , deficit_carry_fwd , sldg_no , trty_key , touch_id , sldg_first_adj_dt , sldg_final_adj_dt , touch_dt 
, credit_attach_pt , deficit_attach_pt , sldg_comm1_pct , sldg_comm2_pct 
, sldg_comm3_pct , sldg_lrat1 , ibnr_factor_42 , ibnr_factor_6 , ibnr_factor_12 , ibnr_factor_18 , ibnr_factor_24 , ibnr_factor_30 , ibnr_factor_36 , sldg_prov_comm , sldg_pivot1_comm , sldg_pivot2_comm , sldg_pivot1_lrat , sldg_pivot2_lrat , ibnr_factor_0 , sldg_lrat2 , sldg_lrat3 , sldg_max_comm , sldg_max_lrat , sldg_min_comm , sldg_min_lrat 
, comm_type_flg , sldg_adj_freq_cd , sldg_prem_basis_cd '	 + @qry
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
