-- Database: AW_STG
-- Schema: genius
-- Procedure: stage_ZUMSDF00

CREATE PROC genius.stage_ZUMSDF00

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Oct  5 2012 
-- Description: 	Loads records into AW_STG.genius.ZUMSDF00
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
	SET @v_process_name = 'stage_ZUMSDF00'
	SET @v_source_name = 'EUMSDF00'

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
SET @qry = 'select * from EDWLIB.EUMSDF00 where tmstmp >= ''''' + @v_from + ''''' and tmstmp < ''''' + @v_to + ''''''
SET @qry = ' from Openquery(GENIUS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO genius.ZUMSDF00
		(
			MSED15 , MSED04 , MSED05 , MSES06 , MSES07 , MSES08 , MSES09 
, MSFT3C , MSFT4U 
, MSFT4C , MSES01 , MSES02 , MSES03 , MSEDNC , MSFT1U , MSFT1C , MSFT2U , MSER6C 
, MSRFC6 , MSNAAL , MSER4D , MSER4C , MSRFC4 , MSER5U , MSER5D , MSER5C , MSRFC2 , MSER3U , MSER3D , MSER3C , MSRFC3 , MSER4U 
, MSER1D , MSER1C 
, MSRFC1 , MSER2U , MSER2D , MSER2C , MSED5C , MSDFC5 , MSED6U , MSED6C , MSDFC6 , MSER1U , MSED3C , MSDFC3 , MSED4U , MSED4C , MSDFC4 , MSED5U 
, MSED1C , MSDFC1 , MSED2U , MSED2C 
, MSDFC2 , MSED3U , MSEF19 , MSDU20 
, MSDD20 , MSEC20 , MSEF20 , MSED1U , MSDD18 , MSFT2C , MSFT3U , MSRFC5 , MSER6U , MSER6D , MSDVD1 , MSDVD2 , MSDVD3 , MSDVD4 , MSDVD5 , MSDVD6 , MSED3D , MSED4D , MSED5D , MSED16 , MSES17 , MSED18 , MSED19 
, MSED20 , MSES21 , MSES10 , MSES11 , MSED12 , MSES13 , MSES14 , MSDU01 , MSDD01 , MSEC01 , MSDVU8 , MSDVC8 , MSNFC8 , MSDVU9 , MSDVC9 , MSNFC9 , MSDVU6 , MSDVC6 , MSED6D , MSDVD7 , MSDVD8 , MSDVD9 , MSDVD0 , MSED1D , MSED2D , MSEDDC , MSDVSQ , MSVSS1 , MSDVU1 , MSDVC1 , MSNFC1 , MSES28 , MSES29 
, MSES30 , MSES22 , MSES23 , MSES24 , MSES25 , MSES26 , MSES27 , MSNFC6 , MSDVU7 , MSDVC7 
, MSNFC7 , MSDVU4 , MSDVC4 , MSNFC4 , MSDVU5 
, MSDVC5 , MSNFC5 , MSDVU2 , MSDVC2 
, MSNFC2 , MSDVU3 , MSDVC3 , MSNFC3 , MSEC18 , MSEF18 , MSDU19 , MSDD19 , MSEC19 , MSEF16 , MSDU17 , MSDD17 , MSEC17 
, MSEF17 , MSDU18 , MSDD15 , MSEC15 , MSEF15 , MSDU16 , MSDC16 , MSEC16 , MSEF13 , MSDU14 , MSDD14 , MSEC14 , MSEF14 , MSDU15 
, MSDD12 , MSEC12 
, MSEF12 , MSDU13 , MSDD13 , MSCR13 , MSEF10 , MSDU11 , MSDD11 , MSCR11 , MSEF11 , MSDU12 , MSDD09 , MSEC09 , MSEF09 , MSDU10 
, MSDD10 , MSEC10 , MSEF07 , MSDU08 , MSDD08 , MSEC08 , MSEF08 , MSDU09 , MSDD06 , MSEC06 , MSEF06 , MSDU07 , MSDD07 , MSEC07 
, MSEF04 , MSDU05 
, MSDD05 , MSEC05 , MSEF05 , MSDU06 , MSDD03 , MSEC03 , MSEF03 , MSDU04 , MSDD04 , MSEC04 , MSEF01 , MSDU02 , MSDD02 , MSEC02 
, MSEF02 , MSDU03 , MSDVU0 
, MSDVC0 , MSNFC0 ,CMTLVL, TMSTMP)
			SELECT MSED15 , MSED04 , MSED05 , MSES06 , MSES07 , MSES08 , MSES09 
, MSFT3C , MSFT4U 
, MSFT4C , MSES01 , MSES02 , MSES03 , MSEDNC , MSFT1U , MSFT1C , MSFT2U , MSER6C 
, MSRFC6 , MSNAAL , MSER4D , MSER4C , MSRFC4 , MSER5U , MSER5D , MSER5C , MSRFC2 , MSER3U , MSER3D , MSER3C , MSRFC3 , MSER4U 
, MSER1D , MSER1C 
, MSRFC1 , MSER2U , MSER2D , MSER2C , MSED5C , MSDFC5 , MSED6U , MSED6C , MSDFC6 , MSER1U , MSED3C , MSDFC3 , MSED4U , MSED4C , MSDFC4 , MSED5U 
, MSED1C , MSDFC1 , MSED2U , MSED2C 
, MSDFC2 , MSED3U , MSEF19 , MSDU20 
, MSDD20 , MSEC20 , MSEF20 , MSED1U , MSDD18 , MSFT2C , MSFT3U , MSRFC5 , MSER6U , MSER6D , MSDVD1 , MSDVD2 , MSDVD3 , MSDVD4 , MSDVD5 , MSDVD6 , MSED3D , MSED4D , MSED5D , MSED16 , MSES17 , MSED18 , MSED19 
, MSED20 , MSES21 , MSES10 , MSES11 , MSED12 , MSES13 , MSES14 , MSDU01 , MSDD01 , MSEC01 , MSDVU8 , MSDVC8 , MSNFC8 , MSDVU9 , MSDVC9 , MSNFC9 , MSDVU6 , MSDVC6 , MSED6D , MSDVD7 , MSDVD8 , MSDVD9 , MSDVD0 , MSED1D , MSED2D , MSEDDC , MSDVSQ , MSVSS1 , MSDVU1 , MSDVC1 , MSNFC1 , MSES28 , MSES29 
, MSES30 , MSES22 , MSES23 , MSES24 , MSES25 , MSES26 , MSES27 , MSNFC6 , MSDVU7 , MSDVC7 
, MSNFC7 , MSDVU4 , MSDVC4 , MSNFC4 , MSDVU5 
, MSDVC5 , MSNFC5 , MSDVU2 , MSDVC2 
, MSNFC2 , MSDVU3 , MSDVC3 , MSNFC3 , MSEC18 , MSEF18 , MSDU19 , MSDD19 , MSEC19 , MSEF16 , MSDU17 , MSDD17 , MSEC17 
, MSEF17 , MSDU18 , MSDD15 , MSEC15 , MSEF15 , MSDU16 , MSDC16 , MSEC16 , MSEF13 , MSDU14 , MSDD14 , MSEC14 , MSEF14 , MSDU15 
, MSDD12 , MSEC12 
, MSEF12 , MSDU13 , MSDD13 , MSCR13 , MSEF10 , MSDU11 , MSDD11 , MSCR11 , MSEF11 , MSDU12 , MSDD09 , MSEC09 , MSEF09 , MSDU10 
, MSDD10 , MSEC10 , MSEF07 , MSDU08 , MSDD08 , MSEC08 , MSEF08 , MSDU09 , MSDD06 , MSEC06 , MSEF06 , MSDU07 , MSDD07 , MSEC07 
, MSEF04 , MSDU05 
, MSDD05 , MSEC05 , MSEF05 , MSDU06 , MSDD03 , MSEC03 , MSEF03 , MSDU04 , MSDD04 , MSEC04 , MSEF01 , MSDU02 , MSDD02 , MSEC02 
, MSEF02 , MSDU03 , MSDVU0 
, MSDVC0 , MSNFC0 ,CMTLVL, TMSTMP'	 + @qry
EXEC (@qry)
	/*Collect values for the etl_contoller:*/
	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	/*Log the process to the etl_controller table:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SELECT @v_data_datetime = MAX(tmstmp) FROM AW_STG.genius.ZUMSDF00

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
