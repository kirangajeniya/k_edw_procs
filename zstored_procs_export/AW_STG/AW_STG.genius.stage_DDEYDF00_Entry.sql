-- Database: AW_STG
-- Schema: genius
-- Procedure: stage_DDEYDF00_Entry

CREATE PROC genius.stage_DDEYDF00_Entry

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Oct  5 2012 
-- Description: 	Loads records into AW_STG.genius.DDEYDF00_Entry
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
	SET @v_process_name = 'stage_DDEYDF00_Entry'
	SET @v_source_name = 'EDEYDF00'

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
SET @qry = 'select * from EDWLIB.EDEYDF00 where tmstmp >= ''''' + @v_from + ''''' and tmstmp < ''''' + @v_to + ''''''
SET @qry = ' from Openquery(GENIUS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO genius.DDEYDF00_Entry
		(
			EYAFNB , EYNRGU , EYAADT , EYA9NB , EYAATI , EYABDT , EYADDT , EYACTI , EYDRSG , EYALNB , EYAGNB 
, EYAHNB , EYAEDT 
, EYADTI , EYACDT , EYABTI , EYAPTX , EYAQST , EYARST , EYAEVN , EYAMCD , EYASST , EYCHCD , EYALCD , EYCICD , EYCJCD , EYARCD , EYASCD , EYATCD , EYAUCD , EYAVCD , EYCGCD 
, EYBBCD , EYCCTX 
, EYCDTX , EYAOCD , EYAPCD , EYAQCD , EYA1ST , EYA2ST , EYA3ST , EYASVN , EYAFVN , EYAGVN , EYBFST , EYATST , EYAHVN , EYAIVN , EYAZST , EYA0ST , EYAYST , EYAUST , EYAVST , EYAXST , EYBVST , EYAWST 
,CMTLVL, TMSTMP)
			SELECT EYAFNB , EYNRGU , EYAADT , EYA9NB , EYAATI , EYABDT , EYADDT , EYACTI , EYDRSG , EYALNB , EYAGNB 
, EYAHNB , EYAEDT 
, EYADTI , EYACDT , EYABTI , EYAPTX , EYAQST , EYARST , EYAEVN , EYAMCD , EYASST , EYCHCD , EYALCD , EYCICD , EYCJCD , EYARCD , EYASCD , EYATCD , EYAUCD , EYAVCD , EYCGCD 
, EYBBCD , EYCCTX 
, EYCDTX , EYAOCD , EYAPCD , EYAQCD , EYA1ST , EYA2ST , EYA3ST , EYASVN , EYAFVN , EYAGVN , EYBFST , EYATST , EYAHVN , EYAIVN , EYAZST , EYA0ST , EYAYST , EYAUST , EYAVST , EYAXST , EYBVST , EYAWST 
,CMTLVL, TMSTMP'	 + @qry
EXEC (@qry)
	/*Collect values for the etl_contoller:*/
	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	/*Log the process to the etl_controller table:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SELECT @v_data_datetime = MAX(tmstmp) FROM AW_STG.genius.DDEYDF00_Entry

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
