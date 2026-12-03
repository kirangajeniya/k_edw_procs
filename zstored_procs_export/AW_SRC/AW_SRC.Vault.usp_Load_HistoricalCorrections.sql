-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Load_HistoricalCorrections


CREATE procedure vault.usp_Load_HistoricalCorrections
@ReasonForChange varchar(255)

/* Exec vault.usp_Load_HistoricalCorrections @ReasonForChange='400kVarianceHistoricalCorrections'*/
as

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
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name


declare @Transactionid bigint

/*For Using While lopp*/
Declare @TransactionCount int
Declare @Totalrows int
Declare @ReasonForChangeId int
Declare @Calculation int 

Select @ReasonForChangeId= ReasonForChangeId from AW_src.[Vault].ReasonsForChange_Topside where ReasonForChange=@ReasonForChange and ActiveFlag=1
select @Calculation= Calculation from AW_src.[Vault].ReasonsForChange_Topside where ReasonForChange=@ReasonForChange and ReasonForChangeId=@ReasonForChangeId and ActiveFlag=1



BEGIN TRY
BEGIN TRANSACTION

/*Create temp table to load the transactions*/
IF OBJECT_ID('tempdb..#Update_TransactionCorrections') IS NOT NULL
BEGIN
DROP TABLE #Update_TransactionCorrections
END

create table  #Update_TransactionCorrections
(
ID int identity(1,1),
TransactionId bigint
)

/*Insert distinct transactions from TransactionCorrections_History table*/
Insert into #Update_TransactionCorrections
select TransactionId from  [Vault].TransactionCorrections_History 
where  [ConcatenatedSourceValue] is null 
		and StringNewTransactionIdHash is null 
	    and [ExpirationDate]='9999-12-31 00:00:00:000'
	    and ReasonForChangeId=@ReasonForChangeId

/*Store the number of rows inserted into temp table*/	
Select @Totalrows= @@ROWCOUNT

set @TransactionCount=1

While (@TransactionCount<=@Totalrows)
Begin

declare @TransactionIDValue bigint

Select @TransactionIDValue= TransactionId from #Update_TransactionCorrections where ID=@TransactionCount

/*Set up for TransactionIdForHash in [Vault].TransactionCorrections_History table */
declare @TransactionIdForHash varchar(21)
Select @TransactionIdForHash=(@TransactionIDValue*@Calculation)

/* Assign values to Variables*/
DECLARE @StringNewTransactionIdHash varbinary(max) = hashbytes('SHA1', cast(@TransactionIdForHash as varchar(21)))
Declare @BigIntNewTransactionIdHash bigint = ABS(cast(@TransactionIdForHash as BIGINT))

/*Update values in [Vault].[TransactionCorrections_History]*/
Update [Vault].[TransactionCorrections_History] set NewTransactionId=@TransactionIdForHash
													,ConcatenatedSourceValue=cast(@TransactionIDValue as varchar)+'_'+cast(@ReasonForChangeId as varchar)+'_'+cast(@ReasonForChange as varchar)+'_'+cast([InsertedDate] as varchar)
													,StringNewTransactionIdHash=@StringNewTransactionIdHash
													
where TransactionId=@TransactionIDValue 
		and [ConcatenatedSourceValue] is null 
		and StringNewTransactionIdHash is null 
	    and [ExpirationDate]='9999-12-31 00:00:00:000'

Set @TransactionCount=@TransactionCount+1

END

/*Exec stored proc to retrieve transactions to be corrected*/
Exec vault.usp_Retrieve_Transactions  @ReasonForChange 

SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	SET @v_process_end_datetime = CURRENT_TIMESTAMP

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter=''

COMMIT TRANSACTION
	END TRY
	BEGIN CATCH
			IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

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
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter=''
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH

