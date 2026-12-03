-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Purge_Message_Table


CREATE procedure vault.usp_Purge_Message_Table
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


Declare @OneMonthOldDate date

Set @OneMonthOldDate= DateAdd(month, -1, Convert(date, GetDate()));


/*For Using in While lopp*/
Declare @TransactionCount int
Declare @Totalrows int


/*Purge data where type='EDW Audit'*/
IF EXISTS(select top 1 fileid from AW_Src.vault.Message(nolock) where InsertedDate<@OneMonthOldDate and Type='EDW Audit')
begin 
delete  from Vault.Message where Type='EDW Audit' and InsertedDate<@OneMonthOldDate
end

/*create temp table  and insert records*/

BEGIN TRY
BEGIN TRANSACTION

IF OBJECT_ID('tempdb..#PurgeMessageFileids') IS NOT NULL 
DROP TABLE #PurgeMessageFileids
create table #PurgeMessageFileids 
(
ID int identity(1,1),
	[FileId] [bigint] NOT NULL,
	[Data] [xml] NOT NULL,
	[FileName] [nvarchar](200) NOT NULL,
	[BatchID] [nvarchar](200) NULL,
	[Type] [nvarchar](100) NOT NULL,
	[InsertedDate] [datetime] NULL,
	[PickupDate] [datetime] NULL,
	[Status] [nvarchar](50) NOT NULL,
	[LastModifiedDate] [datetime] NOT NULL,
	[StatusMessage] [nvarchar](500) NULL,
	[ReceivedNotifyDate] [datetime] NULL,
	[Processed] [bit] NOT NULL,
	[ProcessedNotifyDate] [datetime] NULL,
	[RecordCount] [bigint] NULL,
	[SuccessCount] [bigint] NULL,
	[FailureCount] [bigint] NULL
)

Insert into #PurgeMessageFileids
Select  top 50 	[FileId]
      ,[Data]
      ,[FileName]
      ,[BatchID]
      ,[Type]
      ,[InsertedDate]
      ,[PickupDate]
      ,[Status]
      ,[LastModifiedDate]
      ,[StatusMessage]
      ,[ReceivedNotifyDate]
      ,[Processed]
      ,[ProcessedNotifyDate]
      ,[RecordCount]
      ,[SuccessCount]
      ,[FailureCount] from AW_Src.vault.Message(nolock) 
	  where InsertedDate<@OneMonthOldDate 
	  and Type<>'EDW Audit'

/*Store the number of rows inserted into temp table*/	

Select @Totalrows= @@ROWCOUNT

/*Delete Inserted records from Message table */

--delete m 
--from vault.Message m 
--join #PurgeMessageFileids p on m.fileid=p.FileId


set @TransactionCount=1

While (@TransactionCount<=@Totalrows)
Begin


declare @FileIDValue bigint

Select @FileIDValue= FileId from #PurgeMessageFileids where ID=@TransactionCount 


/*Insert data from Message table into Message_Archive table */

INSERT INTO [Vault].[Message_archive]
           ([FileId]
           ,[Data]
           ,[FileName]
           ,[BatchID]
           ,[Type]
           ,[InsertedDate]
           ,[PickupDate]
           ,[Status]
           ,[LastModifiedDate]
           ,[StatusMessage]
           ,[ReceivedNotifyDate]
           ,[Processed]
           ,[ProcessedNotifyDate]
           ,[RecordCount]
           ,[SuccessCount]
           ,[FailureCount])
Select 
[FileId]
           ,[Data]
           ,[FileName]
           ,[BatchID]
           ,[Type]
           ,[InsertedDate]
           ,[PickupDate]
           ,[Status]
           ,[LastModifiedDate]
           ,[StatusMessage]
           ,[ReceivedNotifyDate]
           ,[Processed]
           ,[ProcessedNotifyDate]
           ,[RecordCount]
           ,[SuccessCount]
           ,[FailureCount]
from #PurgeMessageFileids where fileid=@FileIDValue and type<>'EDW Audit'

/*Delete data from [Vault].[Message] for that fileid*/

delete from [Vault].[Message] where FileId=@FileIDValue and type<>'EDW Audit'


Set @TransactionCount=@TransactionCount+1

END

SET @v_rows_processed = @Totalrows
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

	/*check to see if we still have records to delete in Message table*/
IF EXISTS(select top 1 fileid from AW_Src.vault.Message(nolock) where InsertedDate<@OneMonthOldDate and Type<>'EDW Audit')
begin 
exec vault.usp_Purge_Message_Table
end


