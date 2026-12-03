-- Database: AW_STG
-- Schema: genius
-- Procedure: stage_ZANLDF00_AccountingActivityHdr

CREATE PROC genius.stage_ZANLDF00_AccountingActivityHdr

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Oct  5 2012 
-- Description: 	Loads records into AW_STG.genius.ZANLDF00_AccountingActivityHdr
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
	SET @v_process_name = 'stage_ZANLDF00_AccountingActivityHdr'
	SET @v_source_name = 'EANLDF00'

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
SET @qry = 'select * from EDWLIB.EANLDF00 where tmstmp >= ''''' + @v_from + ''''' and tmstmp < ''''' + @v_to + ''''''
SET @qry = ' from Openquery(GENIUS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO genius.ZANLDF00_AccountingActivityHdr
		(
			NLT0ST , NLT1ST 
, NLT2ST , NLT3ST , NLTDTX , NLMLCD , NLTZST , NLMVNB , NLMONB , NLFGTD 
, NLA0VA , NLMWNB , NLA1VA , NLABTM , NLNRGU , NLA4VA , NLA5VA , NLA2VA , NLA3VA , NLAEDT 
, NLADDT , NLETIM , NLAFDT , NLTXST , NLTYST , NLCNCD , NLMABN , NLB541 , NLB300 , NLTHTX , NLT4ST , NLT5ST , NLT6ST , NLTETX , NLTFTX , NLTGTX 
, NLB068 , NLMCVN , NLSQTX , NLPCCD , NLUZST ,CMTLVL, TMSTMP)
			SELECT NLT0ST , NLT1ST 
, NLT2ST , NLT3ST , NLTDTX , NLMLCD , NLTZST , NLMVNB , NLMONB , NLFGTD 
, NLA0VA , NLMWNB , NLA1VA , NLABTM , NLNRGU , NLA4VA , NLA5VA , NLA2VA , NLA3VA , NLAEDT 
, NLADDT , NLETIM , NLAFDT , NLTXST , NLTYST , NLCNCD , NLMABN , NLB541 , NLB300 , NLTHTX , NLT4ST , NLT5ST , NLT6ST , NLTETX , NLTFTX , NLTGTX 
, NLB068 , NLMCVN , NLSQTX , NLPCCD , NLUZST ,CMTLVL, TMSTMP'	 + @qry
EXEC (@qry)
	/*Collect values for the etl_contoller:*/
	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	/*Log the process to the etl_controller table:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SELECT @v_data_datetime = MAX(tmstmp) FROM AW_STG.genius.ZANLDF00_AccountingActivityHdr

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
		+ ISNULL(CAST(@v_from AS VARCHAR), 'NULL') + ' and '
		+ ISNULL(CAST(@v_to AS VARCHAR), 'NULL') + ' .'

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
