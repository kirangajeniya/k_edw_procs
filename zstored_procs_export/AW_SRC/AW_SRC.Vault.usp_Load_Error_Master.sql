-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Load_Error_Master

CREATE  PROC [Vault].[usp_Load_Error_Master] @FileID BigINT
 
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
 
 





---------------------------------------Load Vault Data-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------





------------------------------------------------Duplicate Transaction Validation (START)-------------------------------------------

---1) 

		Update vault.Account
		SET Row_Status='Failed'
		,Error_Message='Dup TRX'
		 from vault.Account 
		where Fileid=@fileid 
		AND GenericTransactionID  IN ( Select GenericTransactionID 
		                                 From Vault.Account 
		                                 where Row_Status='Processed' and Fileid<@Fileid
										 )

-----2) Submission

		Update vault.Submission
		SET Row_Status='Failed'
		,Error_Message='Dup TRX'
		from vault.Submission 
		where Fileid=@fileid 
		AND GenericTransactionID IN ( Select GenericTransactionID 
		                                 From Vault.Account 
		                                 where Row_Status='Processed' and Fileid<@Fileid
										 )

----3) Transactions

		Update vault.TRANSACTIONS
		SET Row_Status='Failed'
		,Error_Message='Dup TRX'
		from vault.TRANSACTIONS 
		where Fileid=@fileid 
		AND GenericTransactionID  IN ( Select GenericTransactionID 
		                                 From Vault.Account 
		                                 where Row_Status='Processed' and Fileid<@Fileid
										 )


---4) Producer

		Update vault.Producer
		SET Row_Status='Failed'
		,Error_Message='Dup TRX'
		from vault.Producer 
		where Fileid=@fileid 
		AND GenericTransactionID  IN ( Select GenericTransactionID 
		                                 From Vault.Account 
		                                 where Row_Status='Processed' and Fileid<@Fileid
										 )


---5) Producer Contact

		Update vault.Producer_Contact
		SET Row_Status='Failed'
		,Error_Message='Dup TRX'
		from vault.Producer_Contact 
		where Fileid=@fileid 
		AND GenericTransactionID  IN ( Select GenericTransactionID 
		                                 From Vault.Account 
		                                 where Row_Status='Processed' and Fileid<@Fileid
										 )

--6) Coveragetrx

Declare @TransCount int
select @TransCount= count(*)  from vault.Coveragetrx
					where  Fileid=@fileid and GenericTransactionID is null

if (@TransCount>0)
	begin
	Update vault.Coveragetrx
		set Row_Status='Failed'
		,Error_Message='NULL Trans'
	from vault.Coveragetrx
	where  Fileid=@fileid  and GenericTransactionID is null
	end
else
	begin
	Update cov
		SET Row_Status='Failed'
		,Error_Message='Dup TRX'
		 from vault.Coveragetrx cov join 
		 (
		 select CoverageName,GenericTransactionID,LocationCoverageID_new,Luxpropertyid from vault.Coveragetrx
		 /*Modifying the code to filter for fileid's before the current fileid --from ST*/
		where Row_Status='Processed' and Fileid<@Fileid
		 )cov1 on cov1.CoverageName=cov.CoverageName 
											and cov1.GenericTransactionID=cov.GenericTransactionID 
											and isnull(cov1.LocationCoverageID_New,0)=isnull(cov.LocationCoverageID_New,0) 
											and isnull(cov1.LuxPropertyid,1)=isnull(cov.LuxPropertyid,1)
		 where cov.Fileid=@fileid
	end



/*fail all the Transactions for corresponding fileid whose genericTransactionid is null*/

------------------------------------------------account Data Validation-------------------------------
		

		UPDATE  vault.Account
		SET Row_Status='Failed'
		,[Error_Message]=ISNULL([Error_Message],'')+'/InsuredId missing'
		where InsuredId IS NULL 
		and FileId =@FileId
		AND Row_Status<>'Failed'


---------------------------------------------------Submission Data Validation-------------------------------

		UPDATE  vault.Submission
		SET Row_Status='Failed'
		,[Error_Message]=ISNULL([Error_Message],'')+'/SubmissionId missing'
		where SubmissionId IS NULL 
		and FileId =@FileId
		AND Row_Status<>'Failed'


		

		UPDATE  vault.Submission
		SET Row_Status='Failed'
		,[Error_Message]=ISNULL([Error_Message],'')+'/AccountId missing' 
		where AccountId IS NULL 
		and FileId =@FileId
		AND Row_Status<>'Failed'



		UPDATE vault.Submission
		SET Row_Status='Failed'
		,[Error_Message]=ISNULL([Error_Message],'')+'/PolicyNumber missing'
		where PolicyNumber IS NULL 
		and FileId =@FileId
		AND Row_Status<>'Failed'


		UPDATE vault.Submission
		SET Row_Status='Failed'
		,[Error_Message]=ISNULL([Error_Message],'')+'/Invalid ProdCode'
		where   (Productcode IS NULL OR Productcode NOT IN ('Vault Excess Liability','Vault Home Complete','Vault Lux Collection'))
		and FileId =@FileId
		AND Row_Status<>'Failed'

		/*Added by Satish*/
		UPDATE  vault.Submission 
        SET Row_Status='Failed'
        ,[Error_Message]=ISNULL([Error_Message],'')+'/BillingFrequency missing'
        where BillingFrequency  IS NULL
        and FileId =@FileId
        AND Row_Status<>'Failed'


		-------------------------------Producer Data Validation-------------------------------


		UPDATE vault.Producer
		SET Row_Status='Failed'
		,[Error_Message]=ISNULL([Error_Message],'')+'/ProducerId missing'
		where ProducerId IS NULL 
		and FileId =@FileId
		AND Row_Status<>'Failed'


		UPDATE vault.Producer
		SET Row_Status='Failed'
		,[Error_Message]=ISNULL([Error_Message],'')+'/ProducerName ProdCode'
		where ProducerName IS NULL
		and FileId =@FileId 
		AND Row_Status<>'Failed'

		-------------------------------Transaction Data Validation-------------------------------
		
		UPDATE vault.TRANSACTIONS 
		SET Row_Status='Failed'
		,[Error_Message]=ISNULL([Error_Message],'')+'/TransactionProcessedDate  missing'
		where TransactionProcessedDate IS NULL 
		and FileId =@FileId
		AND Row_Status<>'Failed'

		UPDATE vault.TRANSACTIONS 
		SET Row_Status='Failed'
		,[Error_Message]=ISNULL([Error_Message],'')+'/TransactionIssueDate  missing'
		where TransactionIssueDate  IS NULL 
		and FileId =@FileId
		AND Row_Status<>'Failed'

		UPDATE  vault.TRANSACTIONS 
        SET Row_Status='Failed'
        ,[Error_Message]=ISNULL([Error_Message],'')+'/BillingFrequency missing'
        where BillingFrequency  IS NULL
        and FileId =@FileId
        AND Row_Status<>'Failed'


----------------------------------------------Fail Transactions which are not in Account table -------------------------------------------------
IF OBJECT_ID('tempdb..#Account') IS NOT NULL
    Drop TABLE #Account

Select Distinct GenericTransactionID
into #Account
from AW_src.vault.Account 
where Fileid=@fileid and Row_Status='Processed'


----- Submission

		Update vault.Submission
		SET Row_Status='Failed'
		,Error_Message='Not in Account table'
		from vault.Submission 
		where Fileid=@fileid 
		AND GenericTransactionID not IN ( Select GenericTransactionID 
		                                 From #Account
										 )


----------------------------------------------Fail Transactions which are not in Producer table -------------------------------------------------
IF OBJECT_ID('tempdb..#Producer') IS NOT NULL
    Drop TABLE #Producer

Select Distinct GenericTransactionID
into #Producer
from AW_src.vault.producer 
where Fileid=@fileid and Row_Status='Processed'


----- Submission

		Update vault.Submission
		SET Row_Status='Failed'
		,Error_Message='Not in Producer table'
		from vault.Submission 
		where Fileid=@fileid 
		AND GenericTransactionID not IN ( Select GenericTransactionID 
		                                 From #Producer
										 )

-----------------------------------------------Data Validation End-------------------------------------------------------------------------

---------TransactionType Validations

UPDATE  vault.transactions
	   SET Row_Status='Failed'
	     ,[Error_Message]='Invld TransType'
      where transactiontype NOT IN ('Cancellation - Insured','Cancellation','Endorsement','New Business','New Business Rewrite','Reinstatement','Rewrite','Renewal','Rollback')
	  AND FileId=@Fileid





------------------------------------------------Duplicate Transaction Validation (END)-------------------------------------------------
------------------------------------- ----------------------> fail trx missing in producer contact in trx table--------------------------------------

  --;WITH Fail_Trx AS (
  --            Select 
  --                  Trx.GenericTransactionID,trx.FileName
  --                  from vault.TRANSACTIONS TRX
  --                 where TRX.GenericTransactionID NOT  IN ( Select GenericTransactionID from vault.Producer_Contact where Proccessed_Flag=0)
		--	         and TRX.Proccessed_Flag=0 )

		--	   UPDATE TRA
		--	   set TRA.Row_Status='Failed'
		--	   ,Error_Message='Producer Rep missing ProdCon'
			   
		--	   from vault.TRANSACTIONS TRA
		--	   inner join Fail_Trx b 
		--	         on TRA.GenericTransactionID=b.GenericTransactionID
		--			and TRA.FileName=b.FileName
		--	   Where TRA.Proccessed_Flag=0


--------------------------------------------Success TRX Count  ------------------------------



;WITH Total_Cnt AS (
        Select  
               TRX.GenericTransactionID,TRX.filename
             from vault.Account ACCT
       INNER JOIN vault.Submission SUB
           ON ACCT.GenericTransactionID=SUB.GenericTransactionID
       INNER JOIN vault.TRANSACTIONS TRX
           ON SUB.GenericTransactionID=TRX.GenericTransactionID
       INNER JOIN vault.Producer PRD
           ON TRX.GenericTransactionID=PRD.GenericTransactionID 
       INNER  JOIN vault.Producer_Contact PRD_Con
           ON PRD.GenericTransactionID=PRD_Con.GenericTransactionID
           Where ACCT.Row_Status='Processed' AND ACCT.Proccessed_Flag=0
             AND SUB.Row_Status='Processed'  AND SUB.Proccessed_Flag=0
             AND TRX.Row_Status='Processed'  AND TRX.Proccessed_Flag=0
             AND PRD.Row_Status='Processed'  AND PRD.Proccessed_Flag=0
             AND PRD_Con.Row_Status='Processed'AND PRD_Con.Proccessed_Flag=0
            )
            --Select COUNT(1),filename  from CTE group by filename
            
      UPDATE Msg
         SET SuccessCount= Tmp.CNT
             from vault.Message Msg
       inner join (select COUNT(GenericTransactionID)CNT,FileName from Total_Cnt group by filename)Tmp
               on Msg.FileName=Tmp.FileName
               WHERE Msg.Processed=0 AND FileId = @fileid 





------------------------------Entry in Error Master Table---------------------------------------------
;with cte as (
   Select 
                        SUB.FileId
                       ,SUB.FileName
                       ,SUB.EDW_BatchID
                       ,trx.GenericTransactionID
					   ,ISNULL(ACT.[error_message],'')+ISNULL(SUB.[error_message],'')+ISNULL(TRX.[error_message],'')++ISNULL(PRD.[error_message],'')+ISNULL(PC.[error_message],'') [error_message]
                       ,SUB.Inserted_Date
					   ,Case 
					        WHEN (ACT.Row_Status='Failed' OR SUB.Row_Status='Failed' or TRX.Row_Status='Failed' or PRD.Row_Status='Failed' or PC.Row_Status='Failed') THEN 'Failed'
							ELSE 'Success'
							END status
                       from vault.Account ACT

				
              FULL OUTER JOIN vault.Submission SUB On ACT.GenericTransactionID=Sub.GenericTransactionID And Act.FileId=Sub.FileId
             FULL OUTER JOIN vault.transactions TRX On SUB.GenericTransactionID=TRX.GenericTransactionID  And Sub.FileId=TRX.FileId
              FULL OUTER JOIN vault.producer PRD On TRX.GenericTransactionID=PRD.GenericTransactionID  And TRX.FileId=PRD.FileId
             FULL OUTER JOIN vault.producer_contact  PC On TRX.GenericTransactionID=PC.GenericTransactionID  And PRD.FileId=PC.FileId
			  FULL OUTER JOIN vault.Coveragetrx cov on cov.GenericTransactionID=TRX.GenericTransactionID and cov.FILEID=trx.FileId
			 WHERE    (ACT.FILEID=@fileid
			     OR SUB.FILEID=@fileid 
			     OR TRX.FILEID=@fileid 
			     OR PRD.FILEID=@fileid
				 OR PC.FILEID=@fileid
				  OR cov.FILEID=@fileid
				 ))
       Insert Into vault.Error_Master( fileid,XMLFILE_name,BatchID,transactionid,TransError_Message,File_Date,Status)

				 select * from cte where fileid is not null

              

------------------------------------------------------Failed Record Count---------------------------------------------------
;With CTE AS (
     Select count(1)CNT ,FileName from vault.Error_Master a
	 Inner Join Vault.Message B On A.BatchID=B.BatchID and A.XMLFILE_name=B.FileName and B.Processed=0 and a.Status='Failed'
	 WHERE a.FileId =@fileid 
	 group by filename
	 )

	 Update A
	 Set FailureCount=CTE.CNT
	 From Vault.Message a inner join cte on a.FileName=cte.FileName WHERE a.FileId =@fileid 





 UPDATE vault.Error_Master
 SET Status='3'
 Where status='Success' And fileId=@FileID


  UPDATE vault.Error_Master
 SET Status='4'
 Where status='Failed' And fileId=@FileID


 
---------------------------Test to update row status for all fails in all tables and procflg=1

		Update Act
		SET Act.Proccessed_Flag=1
		   ,Row_status = CASE WHEN status='4' THEN 'Failed' Else 'Processed' ENd
		   ,Error_Message=Err.TransError_Message

		FROM VAULT.Account Act
		INNER JOIN Vault.Error_Master Err
		ON Act.GenericTransactionID=Err.TransactionId
		Where Act.FileId=@FileID and err.fileid=@FileID


		Update Sub
		SET Sub.Proccessed_Flag=1
		   ,Row_status = CASE WHEN status='4' THEN 'Failed' Else 'Processed' ENd
		   ,Error_Message=Err.TransError_Message

		FROM VAULT.Submission Sub
		INNER JOIN Vault.Error_Master Err
		ON Sub.GenericTransactionID=Err.TransactionId
		Where Sub.FileId=@FileID and err.fileid=@FileID




		Update Trx
		SET Trx.Proccessed_Flag=1
		   ,Row_status = CASE WHEN status='4' THEN 'Failed' Else 'Processed' ENd
		   ,Error_Message=Err.TransError_Message

		FROM VAULT.TRANSACTIONS Trx
		INNER JOIN Vault.Error_Master Err
		ON Trx.GenericTransactionID=Err.TransactionId
		Where Trx.FileId=@FileID and err.fileid=@FileID




		Update Prd
		SET Prd.Proccessed_Flag=1
		   ,Row_status = CASE WHEN status='4' THEN 'Failed' Else 'Processed' ENd
		   ,Error_Message=Err.TransError_Message

		FROM VAULT.Producer Prd
		INNER JOIN Vault.Error_Master Err
		ON Prd.GenericTransactionID=Err.TransactionId
		Where Prd.FileId=@FileID and err.fileid=@FileID




		Update PC
		SET PC.Proccessed_Flag=1
		   ,Row_status = CASE WHEN status='4' THEN 'Failed' Else 'Processed' ENd
		   ,Error_Message=Err.TransError_Message

		FROM VAULT.Producer_Contact PC
		INNER JOIN Vault.Error_Master Err
		ON PC.GenericTransactionID=Err.TransactionId
		Where PC.FileId=@FileID and err.fileid=@FileID




---------------------------Update status and Processed flag in Message Table-----------------

Update [vault].[Message]
set [Status]='Processed'
   ,[PickupDate]= GETDATE()
   ,[StatusMessage]='Success'
   ,[LastModifiedDate]=GETDATE()
   ,[Processed]=1  
   Where Processed=0
     AND FileID=@FileID


      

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
			set [Status]='Failed'
			   ,[StatusMessage]='Failure'
			   ,[PickupDate]=GETDATE()
			   ,[LastModifiedDate]=GETDATE()
			   ,[Processed]=0 
			       
             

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

  




