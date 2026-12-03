-- Database: AW_STG
-- Schema: genius
-- Procedure: stage_ZUMUDF00

CREATE PROC genius.stage_ZUMUDF00

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Oct  5 2012 
-- Description: 	Loads records into AW_STG.genius.ZUMUDF00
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
	SET @v_process_name = 'stage_ZUMUDF00'
	SET @v_source_name = 'EUMUDF00'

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
SET @qry = 'select * from EDWLIB.EUMUDF00 where tmstmp >= ''''' + @v_from + ''''' and tmstmp < ''''' + @v_to + ''''''
SET @qry = ' from Openquery(GENIUS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO genius.ZUMUDF00
		(
			MURTI3 , MURST3 
, MUDAT5 , MUDTI6 
, MUDST6 , MUDAT6 , MURTI1 , MURST1 , MUDAT3 , MUDTI4 , MUDST4 , MUDAT4 , MUDTI5 , MUDST5 , MUDAT1 , MUDTI2 , MUDST2 , MUDAT2 
, MUDTI3 , MUDST3 , MUCB19 , MUTI20 , MUTS20 , MUCB20 , MUDTI1 , MUDST1 , MUCB17 , MUTI18 , MUTS18 , MUCB18 , MUTI19 , MUTS19 
, MUCB15 , MUTI16 
, MUTS16 , MUCB16 , MUTI17 , MUTS17 , MUCB13 , MUEDDC , MUDVSQ , MUVSS1 , MULUCO , MUEN1T , MUES1T , MUFTA3 , MUFFT4 
, MUFST4 , MUFTA4 , MUFTA1 , MUFFT2 , MUFST2 , MUFTA2 , MUFFT3 , MUFST3 , MURAT5 , MURTI6 , MURST6 , MURAT6 
, MUFFT1 , MUFST1 , MURAT3 , MURTI4 , MURST4 , MURAT4 , MURTI5 , MURST5 , MURAT1 , MURTI2 , MURST2 , MURAT2 , MUTI06 
, MUTS06 , MUCB06 , MUTI07 , MUTS07 , MUCB03 , MUTI04 , MUTS04 , MUCB04 , MUTI05 , MUTI14 , MUTS14 , MUCB14 , MUTI15 , MUTS15 , MUCB11 , MUTI12 , MUTS12 , MUCB12 
, MUTI13 , MUTS13 , MUCB09 , MUTI10 , MUTS10 , MUCB10 , MUTI11 , MUTS11 , MUCB07 , MUTI08 , MUTS08 , MUCB08 , MUTI09 , MUTS09 
, MUCB05 , MUNA0T , MUTI01 , MUTS01 , MUNA7T , MUEN8T , MUES8T , MUNA8T , MUEN9T , MUES9T 
, MUNA5T , MUEN6T 
, MUES6T , MUNA6T , MUEN7T , MUES7T , MUNA3T , MUEN4T , MUES4T , MUNA4T , MUEN5T , MUES5T , MUNA1T , MUEN2T , MUES2T , MUNA2T 
, MUEN3T , MUES3T , MUTS05 , MUCB01 , MUTI02 , MUTS02 , MUCB02 
, MUTI03 , MUTS03 , MUNA9T , MUEN0T , MUES0T ,CMTLVL, TMSTMP)
			SELECT MURTI3 , MURST3 
, MUDAT5 , MUDTI6 
, MUDST6 , MUDAT6 , MURTI1 , MURST1 , MUDAT3 , MUDTI4 , MUDST4 , MUDAT4 , MUDTI5 , MUDST5 , MUDAT1 , MUDTI2 , MUDST2 , MUDAT2 
, MUDTI3 , MUDST3 , MUCB19 , MUTI20 , MUTS20 , MUCB20 , MUDTI1 , MUDST1 , MUCB17 , MUTI18 , MUTS18 , MUCB18 , MUTI19 , MUTS19 
, MUCB15 , MUTI16 
, MUTS16 , MUCB16 , MUTI17 , MUTS17 , MUCB13 , MUEDDC , MUDVSQ , MUVSS1 , MULUCO , MUEN1T , MUES1T , MUFTA3 , MUFFT4 
, MUFST4 , MUFTA4 , MUFTA1 , MUFFT2 , MUFST2 , MUFTA2 , MUFFT3 , MUFST3 , MURAT5 , MURTI6 , MURST6 , MURAT6 
, MUFFT1 , MUFST1 , MURAT3 , MURTI4 , MURST4 , MURAT4 , MURTI5 , MURST5 , MURAT1 , MURTI2 , MURST2 , MURAT2 , MUTI06 
, MUTS06 , MUCB06 , MUTI07 , MUTS07 , MUCB03 , MUTI04 , MUTS04 , MUCB04 , MUTI05 , MUTI14 , MUTS14 , MUCB14 , MUTI15 , MUTS15 , MUCB11 , MUTI12 , MUTS12 , MUCB12 
, MUTI13 , MUTS13 , MUCB09 , MUTI10 , MUTS10 , MUCB10 , MUTI11 , MUTS11 , MUCB07 , MUTI08 , MUTS08 , MUCB08 , MUTI09 , MUTS09 
, MUCB05 , MUNA0T , MUTI01 , MUTS01 , MUNA7T , MUEN8T , MUES8T , MUNA8T , MUEN9T , MUES9T 
, MUNA5T , MUEN6T 
, MUES6T , MUNA6T , MUEN7T , MUES7T , MUNA3T , MUEN4T , MUES4T , MUNA4T , MUEN5T , MUES5T , MUNA1T , MUEN2T , MUES2T , MUNA2T 
, MUEN3T , MUES3T , MUTS05 , MUCB01 , MUTI02 , MUTS02 , MUCB02 
, MUTI03 , MUTS03 , MUNA9T , MUEN0T , MUES0T ,CMTLVL, TMSTMP'	 + @qry
EXEC (@qry)
	/*Collect values for the etl_contoller:*/
	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	/*Log the process to the etl_controller table:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SELECT @v_data_datetime = MAX(tmstmp) FROM AW_STG.genius.ZUMUDF00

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
