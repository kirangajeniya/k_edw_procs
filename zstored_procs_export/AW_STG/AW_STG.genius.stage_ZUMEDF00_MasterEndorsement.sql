-- Database: AW_STG
-- Schema: genius
-- Procedure: stage_ZUMEDF00_MasterEndorsement

CREATE PROC genius.stage_ZUMEDF00_MasterEndorsement

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Oct  5 2012 
-- Description: 	Loads records into AW_STG.genius.ZUMEDF00_MasterEndorsement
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
	SET @v_process_name = 'stage_ZUMEDF00_MasterEndorsement'
	SET @v_source_name = 'EUMEDF00'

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
SET @qry = 'select * from EDWLIB.EUMEDF00 where tmstmp >= ''''' + @v_from + ''''' and tmstmp < ''''' + @v_to + ''''''
SET @qry = ' from Openquery(GENIUS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO genius.ZUMEDF00_MasterEndorsement
		(
			MEEKDT , MEMAWD , MEINTM , MEEXTM 
, MESRPC , MEDTLU , MEMANU , MEMASE , MEEDNO , MEMATI , MEMAMT , MESSCD , MELMNO , MELMSQ , MEMARW , MEMAPR , MEMACT , MEMANR , MEMARM , MEMARS , MEMAS3 , MEMAS4 , MEMAIO , MEMASK , MEMAAU , MEMAST 
, MEMAP1 , MEMAP2 
, MEMAP3 , MEMAP4 , MEMAS1 , MEMAS2 , MEMA2V , MEMA3W , MEMA3V , MEPCFG , MECNCD , MEMALU , MEMAT1 , MEBLCD , MEMARQ , MEMA1W , MEMA1V 
, MEMA2W , MEMABN , MEMAA1 
, MEMAA2 , MEMAA3 , MECYOR , MEMAC1 , MEMJCD , MEMNCD , MEMAIT , MEPNSN , MEBRNC , MEDPCD , MEPRCO , MEKPSQ 
, MEMAI1 , MEMAI2 , MEPORF , MEMASN , MEMADS , MEMADE , MENRGU , MEICDT , MEUWYR , MEOGIC , MEMAPD ,CMTLVL, TMSTMP)
			SELECT MEEKDT , MEMAWD , MEINTM , MEEXTM 
, MESRPC , MEDTLU , MEMANU , MEMASE , MEEDNO , MEMATI , MEMAMT , MESSCD , MELMNO , MELMSQ , MEMARW , MEMAPR , MEMACT , MEMANR , MEMARM , MEMARS , MEMAS3 , MEMAS4 , MEMAIO , MEMASK , MEMAAU , MEMAST 
, MEMAP1 , MEMAP2 
, MEMAP3 , MEMAP4 , MEMAS1 , MEMAS2 , MEMA2V , MEMA3W , MEMA3V , MEPCFG , MECNCD , MEMALU , MEMAT1 , MEBLCD , MEMARQ , MEMA1W , MEMA1V 
, MEMA2W , MEMABN , MEMAA1 
, MEMAA2 , MEMAA3 , MECYOR , MEMAC1 , MEMJCD , MEMNCD , MEMAIT , MEPNSN , MEBRNC , MEDPCD , MEPRCO , MEKPSQ 
, MEMAI1 , MEMAI2 , MEPORF , MEMASN , MEMADS , MEMADE , MENRGU , MEICDT , MEUWYR , MEOGIC , MEMAPD ,CMTLVL, TMSTMP'	 + @qry
EXEC (@qry)
	/*Collect values for the etl_contoller:*/
	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	/*Log the process to the etl_controller table:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SELECT @v_data_datetime = MAX(tmstmp) FROM AW_STG.genius.ZUMEDF00_MasterEndorsement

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
