-- Database: AW_STG
-- Schema: tirs
-- Procedure: stage_xml_claimmovement_log


-- EXEC AW_STG.tirs.stage_xml_claimmovement_log
-- SELECT * FROM AW_STG.tirs.xml_claimmovement_log

CREATE   PROC tirs.stage_xml_claimmovement_log

----------------------------------------------------------------------------
-- Author:		Vl.Savchuk
-- Date: 		Mar 26 2025
-- Description: Loads records into AW_STG.tirs.stage_xml_claimmovement_log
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
	SET @v_process_name = 'stage_xml_claimmovement_log'
	SET @v_source_name = 'xml_claimmovement_log'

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
SET @qry = 'select * from xml_claimmovement_log where touch_dt >= TO_DATE(''''' + @v_from + ''''', ''''%Y-%m-%d %H:%M:%S'''') and touch_dt < TO_DATE(''''' + @v_to + ''''', ''''%Y-%m-%d %H:%M:%S'''')'
SET @qry = ' from Openquery(TIRS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO tirs.xml_claimmovement_log
		(
		  [xml_claimmovement_log_key]
		  ,[assign_dt]
		  ,[assign_id]
		  ,[broker]
		  ,[brokercontact]
		  ,[brokeremail]
		  ,[brokerphone]
		  ,[brokerreference]
		  ,[cedent]
		  ,[claimamountsindicator]
		  ,[claimbrokerreference]
		  ,[claimclosedorreopenedindicator]
		  ,[clm_key]
		  ,[contractbrokerref]
		  ,[creationdate]
		  ,[explanation]
		  ,[groupreference]
		  ,[loss_dt]
		  ,[lossoreventname]
		  ,[msg_cd]
		  ,[msg_lob_cd]
		  ,[msg_process_status_cd]
		  ,[msg_receiver]
		  ,[msg_sender]
		  ,[msg_type_cd]
		  ,[msg_uuid]
		  ,[msg_version]
		  ,[msg_valid_flg]
		  ,[pol_frm_dt]
		  ,[pol_to_dt]
		  ,[receive_dt]
		  ,[refcmbrkrref]
		  ,[refcmuuid]
		  ,[reftabrokerref]
		  ,[reftechacctuuid]
		  ,[reinsurer]
		  ,[reinsurer_share]
		  ,[reservechangeindicator]
		  ,[seqno]
		  ,[touch_dt]
		  ,[touch_id]
		  ,[trccontact]
		  ,[trccontactemail]
		  ,[trccontactphone]
		  ,[trty_effective_dt]
		  ,[trty_expiration_dt]
		  ,[trty_key]
		  ,[trty_lmt]
		  ,[trty_name]
		  ,[trty_retention]
		  ,[xml_msg]
		  ,[comments]
		  ,[cedentname]
	  )
	SELECT
		  [xml_claimmovement_log_key]
		  ,[assign_dt]
		  ,[assign_id]
		  ,[broker]
		  ,[brokercontact]
		  ,[brokeremail]
		  ,[brokerphone]
		  ,[brokerreference]
		  ,[cedent]
		  ,[claimamountsindicator]
		  ,[claimbrokerreference]
		  ,[claimclosedorreopenedindicator]
		  ,[clm_key]
		  ,[contractbrokerref]
		  ,[creationdate]
		  ,[explanation]
		  ,[groupreference]
		  ,[loss_dt]
		  ,[lossoreventname]
		  ,[msg_cd]
		  ,[msg_lob_cd]
		  ,[msg_process_status_cd]
		  ,[msg_receiver]
		  ,[msg_sender]
		  ,[msg_type_cd]
		  ,[msg_uuid]
		  ,[msg_version]
		  ,[msg_valid_flg]
		  ,[pol_frm_dt]
		  ,[pol_to_dt]
		  ,[receive_dt]
		  ,[refcmbrkrref]
		  ,[refcmuuid]
		  ,[reftabrokerref]
		  ,[reftechacctuuid]
		  ,[reinsurer]
		  ,[reinsurer_share]
		  ,[reservechangeindicator]
		  ,[seqno]
		  ,[touch_dt]
		  ,[touch_id]
		  ,[trccontact]
		  ,[trccontactemail]
		  ,[trccontactphone]
		  ,[trty_effective_dt]
		  ,[trty_expiration_dt]
		  ,[trty_key]
		  ,[trty_lmt]
		  ,[trty_name]
		  ,[trty_retention]
		  ,[xml_msg]
		  ,[comments]
		  ,[cedentname]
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

