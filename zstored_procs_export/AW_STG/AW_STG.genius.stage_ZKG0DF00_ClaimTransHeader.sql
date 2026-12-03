-- Database: AW_STG
-- Schema: genius
-- Procedure: stage_ZKG0DF00_ClaimTransHeader

CREATE PROC genius.stage_ZKG0DF00_ClaimTransHeader

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Oct  5 2012 
-- Description: 	Loads records into AW_STG.genius.ZKG0DF00_ClaimTransHeader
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
	SET @v_process_name = 'stage_ZKG0DF00_ClaimTransHeader'
	SET @v_source_name = 'EKG0DF00'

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
SET @qry = 'select * from EDWLIB.EKG0DF00 where tmstmp >= ''''' + @v_from + ''''' and tmstmp < ''''' + @v_to + ''''''
SET @qry = ' from Openquery(GENIUS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO genius.ZKG0DF00_ClaimTransHeader
		(
			G0F3NG , G0F3AR , G0F3OA , G0G0D1 , G0G0D2 , G0G0RU , G0G0FD , G0F3PD , G0E0CD , G0OBRT , G0G0T0 , G0G0TA , G0G0TB , G0G0RG , G0COCD , G0F3AC , G0F3OC , G0F3AO , G0F3AA 
, G0OBXT , G0ACID , G0G0G8 , G0G0G9 , G0G0G0 , G0G0G2 , G0G0G3 , G0G0G4 , G0G0G5 
, G0G0G6 , G0G0G7 , G0G0MS , G0G0SS , G0RIAQ , G0G0RL , G0G0XO , G0G0G1 , G0G0P1 , G0G0P2 , G0MANU 
, G0MASE , G0RKRS , G0G0MN , G0CTHA , G0F3MN , G0F3MS 
, G0F3SS , G0G0RI , G0G0RP , G0G0BD , G0G0C1 
, G0G0C2 , G0G0CD , G0T8ID , G0JBNM , G0G0NP , G0G0AN , G0FANO , G0FBCD , G0F3CD , G0G0DT , G0BICD , G0OGCU , G0G0B1 , G0G0B2 , G0G0A1 
, G0G0A2 , G0G0XR , G0WDJM , G0DJD1 , G0DJQ1 , G0G0PN , G0G0RM , G0G0RS , G0E2CD , G0G0PD , G0G0CQ , G0G0PQ 
, G0G0NI , G0ADCD , G0LECD , G0TRLC , G0F3TD , G0F3RP , G0G0F1 
, G0G0F2 , G0G0F3 , G0G0F4 , G0G0PT , G0G0PY , G0SBCD 
, G0SMTY , G0TRRF , G0G0OR , G0G0TR , G0G0TD ,CMTLVL, TMSTMP)
			SELECT G0F3NG , G0F3AR , G0F3OA , G0G0D1 , G0G0D2 , G0G0RU , G0G0FD , G0F3PD , G0E0CD , G0OBRT , G0G0T0 , G0G0TA , G0G0TB , G0G0RG , G0COCD , G0F3AC , G0F3OC , G0F3AO , G0F3AA 
, G0OBXT , G0ACID , G0G0G8 , G0G0G9 , G0G0G0 , G0G0G2 , G0G0G3 , G0G0G4 , G0G0G5 
, G0G0G6 , G0G0G7 , G0G0MS , G0G0SS , G0RIAQ , G0G0RL , G0G0XO , G0G0G1 , G0G0P1 , G0G0P2 , G0MANU 
, G0MASE , G0RKRS , G0G0MN , G0CTHA , G0F3MN , G0F3MS 
, G0F3SS , G0G0RI , G0G0RP , G0G0BD , G0G0C1 
, G0G0C2 , G0G0CD , G0T8ID , G0JBNM , G0G0NP , G0G0AN , G0FANO , G0FBCD , G0F3CD , G0G0DT , G0BICD , G0OGCU , G0G0B1 , G0G0B2 , G0G0A1 
, G0G0A2 , G0G0XR , G0WDJM , G0DJD1 , G0DJQ1 , G0G0PN , G0G0RM , G0G0RS , G0E2CD , G0G0PD , G0G0CQ , G0G0PQ 
, G0G0NI , G0ADCD , G0LECD , G0TRLC , G0F3TD , G0F3RP , G0G0F1 
, G0G0F2 , G0G0F3 , G0G0F4 , G0G0PT , G0G0PY , G0SBCD 
, G0SMTY , G0TRRF , G0G0OR , G0G0TR , G0G0TD ,CMTLVL, TMSTMP'	 + @qry
EXEC (@qry)
	/*Collect values for the etl_contoller:*/
	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	/*Log the process to the etl_controller table:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SELECT @v_data_datetime = MAX(tmstmp) FROM AW_STG.genius.ZKG0DF00_ClaimTransHeader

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
