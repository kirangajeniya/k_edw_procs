-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Load_Premium_Data



 
CREATE    PROC [VAULT].[usp_Load_Premium_Data] 
 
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
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY
BEGIN TRANSACTION
 
 
         DECLARE @FileID as INT;
         
         
          DECLARE @XMLCursor as CURSOR;
         
          SET @XMLCursor = CURSOR FOR
                           SELECT FileId
                          FROM  vault.Message  WHERE  Type ='Vault EDW PolicyTrx''s - Cron'   
                            AND   Pickupdate IS NULL -- and Processed=0 ;
         
          OPEN @XMLCursor;
          FETCH  FROM @XMLCursor INTO @FileID;
         
          WHILE @@FETCH_STATUS = 0
          BEGIN

	IF OBJECT_ID('tempdb..##Vault_Message') IS NOT NULL
	BEGIN
	DROP TABLE ##Vault_Message
	END
		  SELECT * INTO ##Vault_Message
							   FROM  vault.Message
								Where  Pickupdate IS NULL  AND Type ='Vault EDW PolicyTrx''s - Cron'  AND FileId =@FileID

							
	ALTER TABLE  ##Vault_Message ADD  CONSTRAINT [PK_Message_temp] PRIMARY KEY CLUSTERED 
	(
		[FileId] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 95) ON [PRIMARY]


	/****** Object:  Index [IX_vault_policy]    Script Date: 3/12/2019 2:35:37 PM ******/
	CREATE PRIMARY XML INDEX [IX_vault_policy_temp] ON ##Vault_Message
	(
	[Data]
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)

	 CREATE XML INDEX [IX_vault_policy_temp_Node] ON ##Vault_Message
 (
 [Data]
 
 )  USING XML INDEX [IX_vault_policy_temp] FOR PATH;
        
     CREATE XML INDEX [IX_vault_policy_temp_value] ON ##Vault_Message
 (
 [Data]
 
 )  USING XML INDEX [IX_vault_policy_temp] FOR VALUE;
        


	





---------------------------------------Load Vault Data-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	
	--******************** Update BatchID in Message Table for all files****************************************
	
	UPDATE Vault.Message
	SET BatchID=b.EDW_BATCH_ID
	from Vault.Message A
	inner join (SELECT   x.n.value('(//BATCH_ID)[1]','varchar(250)') EDW_BATCH_ID,Filename 
                         FROM ##Vault_Message t
                        CROSS APPLY t.data.nodes('//CDXFTransactionSet') AS X(n) WHERE T.FileId =@FileId ) b
	on a.filename=b.filename and a.fileid=@FileId 


	--******************** Update Record_Count in Message Table for all files****************************************

		UPDATE Vault.Message
	SET RecordCount=b.cnt
	from Vault.Message A
	inner join (SELECT X.n.value('(RecordCount)[1]', 'varchar(250)') CNT,filename
                       FROM ##Vault_Message t
                        CROSS APPLY t.data.nodes('/EDW_Feed') AS X(n) WHERE T.FileId =@FileId ) b
	on a.filename=b.filename and PickupDate IS NULL AND a.fileId=@FileId 


		UPDATE Vault.Message 
	SET PickupDate=Getdate()
	   ,Status='EDW Failure'
	   ,StatusMessage='No data in File'
	   ,Processed=1                   
	   where RecordCount=0
	   AND fileId=@FileId 


---************************************** Failing files not matching record counts*******************************************

;WITH cte1 AS(
SELECT X.n.value('(RecordCount)[1]', 'varchar(250)') CNT,filename
                       FROM ##Vault_Message t
                        CROSS APPLY t.data.nodes('/EDW_Feed') AS X(n) where PickupDate IS NULL  AND fileId=@FileId 
                        )
				

,cte2 AS(
select Count(X.n.value('(CDXFTransaction/CDXFPolicyTransaction/TransactionID)[1]', 'varchar(250)')) CNT,filename,PickupDate
						 FROM ##Vault_Message t
CROSS APPLY t.data.nodes('//CDXFTransactionSet') AS X(n)  WHERE  fileId=@FileId
Group by filename,PickupDate
Having PickupDate IS NULL
)



UPDATE  Vault.Message
SET Status='EDW Failure'
   ,StatusMessage='Mismatch in file record count'
   ,PickupDate=GETDATE()
   ,Processed=1
WHERE FileName IN (SELECT cte1.filename from cte1 inner join cte2 On cte1.filename=cte2.filename and cte1.cnt<>cte2.cnt)
      AND fileId=@FileId 


-----------------------------------Data load Stored Proc------------------------------------------

EXEC [Vault].[usp_Account] @FileId 
EXEC [Vault].[usp_Producer] @FileId 
EXEC [Vault].[usp_Producer_CONTACT] @FileId 
EXEC [Vault].[usp_Submission] @FileId 
EXEC [Vault].[usp_Transaction] @FileId 
EXEC [VAULT].[USP_load_Coveragetrx] @FileId
EXEC [Vault].[USP_load_vltAdditionalFields] @FileId
Exec [VAULT].[usp_Update_ThinFile_Data] @FileId
EXEC [VAULT].[usp_Load_Error_Master] @Fileid	




		  IF OBJECT_ID('tempdb..#FailedRecord') IS NOT NULL
BEGIN
DROP TABLE #FailedRecord
END

;WITH CTE AS (
		select fileId,GenericTransactionid,Error_Message,Row_Status from vault.account where row_status='Failed'  AND FileId = @FileId
		UNION
		select fileId,GenericTransactionid,Error_Message,Row_Status from vault.Submission where row_status='Failed' AND FileId = @FileId
		UNION
		select fileId,GenericTransactionid,Error_Message,Row_Status from vault.transactions where row_status='Failed' AND FileId = @FileId
		UNION
		select fileId,GenericTransactionid,Error_Message,Row_Status from vault.Producer where row_status='Failed' AND FileId = @FileId
		UNION
		select fileId,GenericTransactionid,Error_Message,Row_Status from vault.Producer_Contact where row_status='Failed' AND FileId = @FileId
		)
		select * into #FailedRecord from cte

			UPDATE B
		 SET B.Error_Message=A.Error_Message
			,B.Row_Status=A.Row_Status
		  FROM #FailedRecord A
		 INNER JOIN VAULT.Coveragetrx B
		 ON A.GenericTransactionid=B.Transactionid
		 WHERE B.Fileid=A.FileId 


		   
		  IF OBJECT_ID('tempdb..##Vault_Message') IS NOT NULL 
		 BEGIN
            DROP TABLE ##Vault_Message
           END
         

           FETCH NEXT FROM @XMLCursor INTO @FileID;
         
         
          END
         
          CLOSE @XMLCursor;
          DEALLOCATE @XMLCursor;       
         
		 
		 
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------          
       
         
      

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
		
			Update [vault].[Message]
			set [Status]='EDW Failure'
			   ,[StatusMessage]='Data load SP Failed'
			   ,[PickupDate]=GETDATE()
			   ,[LastModifiedDate]=GETDATE()
			   ,[Processed]=0 
			  WHERE  StatusMessage NOT IN ('Success')            
             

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

  




