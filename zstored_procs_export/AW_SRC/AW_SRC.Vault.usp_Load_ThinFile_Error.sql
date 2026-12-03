-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Load_ThinFile_Error


CREATE  PROC [Vault].[usp_Load_ThinFile_Error] @FileID BigINT
 /*Comment:Exec [Vault].[usp_Load_ThinFile_Error] @FileID=100011*/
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
 
--------------------------------------------Delete dups from [Vault].[ThinFileStag] table for current FileId-----------------------------------------
--;with cte as (
--Select [PolicyNumber]
--      ,[TransactionId]
--	  ,[Trans] 
--	  ,Row_number() over (partition by [PolicyNumber],[TransactionId],[Trans] order by [PolicyNumber]) as ROWNUMBER
--	  from Vault.ThinFileStag
--  where [FileId]=@FileID
--	  )

--delete from cte where ROWNUMBER>1

-------------------------------------------Premium Amounts Validation-----------------------------------------------------------

;with PremiumAmounts
as
(
		select a.TransactionId,a.FileName,a.FILEid
		from
		(
		select  TransactionID,FileName,FILEid,sum(cast(TotalPremium as decimal)) as SourceCoverageNetChangeAmount
		from  AW_SRC.[Vault].[ThinFileStag]
		where  FILEid=  @FileID  group by TransactionID,FileName,FILEid
		) a 
		Full outer join
		(
		select TransactionID,FileName,FILEid,sum([CoverageCurrentTermAmount]) as TargetCoverageNetChangeAmount
		from 
		 AW_SRC.[Vault].[Coveragetrx]
		 where
		FILEid= @FileID
		 and 
		 CoverageName in 
		 (
		 'VTFinalHurricanePremium'
		,'VTBaseOtherWindPremium'	
		,'VTWindPremiumPolicy'
		,'VTAOPPremium'
		,'VTBasePremium1Location'
		,'VTOptionalCoveragePremium'
		,'VTLUXPolicyPremium'
		,'VTPersonalLiability'
		,'OptionalCoverages'
		,'PolicyPremium'
		,'VT HomeWorks'
		,'VT Home Cyber Protection Coverage'
		)
		 group by TransactionID,FileName,FILEid
		 ) b on a.TransactionID=b.TransactionID and a.FileName=b.FileName and a.FILEid=b.FILEid
		 where abs((isnull(a.SourceCoverageNetChangeAmount,0)-isnull(b.TargetCoverageNetChangeAmount,0)))>1
		 )

Update tfs
set Row_Status='Failed'  
,tfs.Error_Message=ISNULL([Error_Message],'')+'/PremiumAmount Mismtach'
from Vault.ThinFileStag tfs
join PremiumAmounts etf on tfs.FileId=etf.fileid and tfs.TransactionId=etf.TransactionId and etf.FileName=tfs.filename
where tfs.FileId=@FileID

-------------------------------------------Grand Total Amounts Validation-----------------------------------------------------------
;With GrandTotalAmounts
as
(
select a.TransactionId,a.FileName,a.FILEid
			from
			(
			select  TransactionID,FileName,FILEid,sum(cast(GrandTotalProceeds as decimal)) as SourceCoverageNetChangeAmount
			from  AW_SRC.[Vault].[ThinFileStag]
			where FILEid=  @FileID  group by TransactionID,FileName,FILEid
			) a 
			Full outer join
			(
			select TransactionID,FileName,FILEid,sum([CoverageCurrentTermAmount]) as TargetCoverageNetChangeAmount
			from 
			 AW_SRC.[Vault].[Coveragetrx]
			 where
			FILEid= @FileID
			 and 
			 CoverageName in 
			 (
			 'VTFinalHurricanePremium'
			,'VTBaseOtherWindPremium'
			,'VTWindPremiumPolicy'
			,'VTAOPPremium'
			,'VTBasePremium1Location'
			,'VTOptionalCoveragePremium'
			,'VTLUXPolicyPremium'
			,'VTPersonalLiability'		
			,'VT HomeWorks'
			,'VT Home Cyber Protection Coverage'
			,'OptionalCoverages'
			,'PolicyPremium'
			,'SurplusContribution'
			,'MgaFee'
			,'InspectionFee'
			,'StateFees'
			,'SurplusLinesTax'
			)
			 group by TransactionID,FileName,FILEid
			 ) b on a.TransactionID=b.TransactionID and a.FileName=b.FileName and a.FILEid=b.FILEid
			 where abs((isnull(a.SourceCoverageNetChangeAmount,0)-isnull(b.TargetCoverageNetChangeAmount,0)))>1
)


Update tfs
set Row_Status='Failed'  
,tfs.Error_Message=ISNULL([Error_Message],'')+'/GrandTotalAmount Mismtach'
from Vault.ThinFileStag tfs
join GrandTotalAmounts etf on tfs.FileId=etf.fileid and tfs.TransactionId=etf.TransactionId and etf.FileName=tfs.filename
where tfs.FileId=@FileID

------------------------------------------------Duplicate Transaction Validation (START)-------------------------------------------
---1) Accounts
		Update vault.Account
		SET Row_Status='Failed'
		,Error_Message='Dup TRX'
		 from vault.Account 
		where Fileid=@fileid 
		AND GenericTransactionID  IN (
		 Select GenericTransactionID 
		 from(
		 Select GenericTransactionID,count(1) as count1
		                                 From Vault.Account 
		                                 where Row_Status='Processed'  and Fileid<=@Fileid
										 group by GenericTransactionID
										 having count(1)>1) a
									 )




-----2) Submission
		Update vault.Submission
		SET Row_Status='Failed'
		,Error_Message='Dup TRX'
		 from vault.Submission 
		where Fileid=@fileid 
		AND GenericTransactionID  IN (
		 Select GenericTransactionID 
		 from(
		 Select GenericTransactionID,count(1) as count1
		                                 From Vault.Submission 
		                                 where Row_Status='Processed'  and Fileid<=@Fileid
										 group by GenericTransactionID
										 having count(1)>1) a
									)

																		

----3) Transactions

		Update vault.Transactions
		SET Row_Status='Failed'
		,Error_Message='Dup TRX'
		 from vault.Transactions 
		where Fileid=@fileid 
		AND GenericTransactionID  IN (
		 Select GenericTransactionID 
		 from(
		 Select GenericTransactionID,count(1) as count1
		                                 From Vault.Transactions 
		                                 where Row_Status='Processed'  and Fileid<=@Fileid
										 group by GenericTransactionID
										 having count(1)>1) a
									)


---4) Producer

		Update vault.Producer
		SET Row_Status='Failed'
		,Error_Message='Dup TRX'
		 from vault.Producer 
		where Fileid=@fileid 
		AND GenericTransactionID  IN (
		 Select GenericTransactionID 
		 from(
		 Select GenericTransactionID,count(1) as count1
		                                 From Vault.Producer 
		                                 where Row_Status='Processed'  and Fileid<=@Fileid
										 group by GenericTransactionID
										 having count(1)>1) a
									)


---5) Producer Contact

		Update vault.Producer_Contact
		SET Row_Status='Failed'
		,Error_Message='Dup TRX'
		 from vault.Producer_Contact
		where Fileid=@fileid 
		AND GenericTransactionID  IN (
		 Select GenericTransactionID 
		 from(
		 Select GenericTransactionID,count(1) as count1
		                                 From Vault.Producer_Contact 
		                                 where Row_Status='Processed'  and Fileid<=@Fileid
										 group by GenericTransactionID
										 having count(1)>1) a
									)


---6) Coveragetrx
		;with cte
		as(
		select CoverageName,GenericTransactionID,LocationCoverageID_new,Luxpropertyid,count(1) as count1 from vault.Coveragetrx
		where Row_Status='Processed' and Fileid<=@Fileid
		group by CoverageName,GenericTransactionID,LocationCoverageID_new,Luxpropertyid
		having count(1)>1
		)

	
		Update cov
		SET Row_Status='Failed'
		,Error_Message='Dup TRX'
		 from vault.Coveragetrx cov join cte on cte.CoverageName=cov.CoverageName 
											and cte.GenericTransactionID=cov.GenericTransactionID 
											and isnull(cte.LocationCoverageID_New,0)=isnull(cov.LocationCoverageID_New,0) 
											and isnull(cte.LuxPropertyid,1)=isnull(cov.LuxPropertyid,1)
		 where cov.Fileid=@fileid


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


		UPDATE  vault.TRANSACTIONS 
        SET Row_Status='Failed'
        ,[Error_Message]=ISNULL([Error_Message],'')+'/PremiumSubdivision missing'
        where PremiumSubdivision  IS NULL
        and FileId =@FileId
        AND Row_Status<>'Failed'


----------------------------------------------AmountsValidation------------------------------------------------------------------------
--Account
		Update a
		SET Row_Status='Failed'
		,Error_Message=ISNULL(a.[Error_Message],'')+ISNULL(tfs.[Error_Message],'')
		from Vault.ThinFileStag tfs
		join vault.Account a on tfs.TransactionId=a.GenericTransactionID and tfs.FileId=a.FileId
		where a.Fileid=@fileid and tfs.Row_Status='Failed' and tfs.[Error_Message] is not null
		
		
--Submission		

		Update s
		SET Row_Status='Failed'
		,Error_Message=ISNULL(s.[Error_Message],'')+ISNULL(tfs.[Error_Message],'')
		from Vault.ThinFileStag tfs
		join vault.Submission s on tfs.TransactionId=s.GenericTransactionID  and tfs.FileId=s.FileId
		where s.Fileid=@fileid   and tfs.Row_Status='Failed' and tfs.[Error_Message] is not null

--Transactions

		Update t
		SET Row_Status='Failed'
		,Error_Message=ISNULL(t.[Error_Message],'')+ISNULL(tfs.[Error_Message],'')
		from Vault.ThinFileStag tfs
		join vault.Transactions t on tfs.TransactionId=t.TransactionID  and tfs.FileId=t.FileId
		where t.Fileid=@fileid  and tfs.Row_Status='Failed' and tfs.[Error_Message] is not null

--Producer

		Update p
		SET Row_Status='Failed'
		,Error_Message=ISNULL(p.[Error_Message],'')+ISNULL(tfs.[Error_Message],'')
		from Vault.ThinFileStag tfs
		join vault.Producer p on tfs.TransactionId=p.genericTransactionID  and tfs.FileId=p.FileId
		where p.Fileid=@fileid  and tfs.Row_Status='Failed' and tfs.[Error_Message] is not null

--Producer_Contact

		Update pc
		SET Row_Status='Failed'
		,Error_Message=ISNULL(pc.[Error_Message],'')+ISNULL(tfs.[Error_Message],'')
		from Vault.ThinFileStag tfs
		join vault.Producer_Contact pc on tfs.TransactionId=pc.genericTransactionID  and tfs.FileId=pc.FileId
		where pc.Fileid=@fileid  and tfs.Row_Status='Failed' and tfs.[Error_Message] is not null

--Coveragetrx

		 Update cov
		SET Row_Status='Failed'
		,Error_Message=ISNULL(cov.[Error_Message],'')+ISNULL(tfs.[Error_Message],'')
		from Vault.ThinFileStag tfs
		join vault.Coveragetrx cov on tfs.TransactionId=cov.genericTransactionID  and tfs.FileId=cov.FileId
		where cov.Fileid=@fileid   and tfs.Row_Status='Failed' and tfs.[Error_Message] is not null


-----------------------------------------------Data Validation End-------------------------------------------------------------------------

---------TransactionType Validations

UPDATE  vault.transactions
	   SET Row_Status='Failed'
	     ,[Error_Message]='Invld TransType'
      where transactiontype NOT IN ('Cancellation - Insured','Cancellation','Endorsement','New Business','New Business Rewrite','Reinstatement','Rewrite','Renewal','Rollback')
	  AND FileId=@Fileid


--------------------------------------Update row_status for ThinFileStag processed records---------------------------------------------



;with cte as (
   Select 
                        SUB.FileId
                       ,SUB.FileName
                       ,SUB.EDW_BatchID
                       ,SUB.GenericTransactionID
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

/*Update file status to 'failed' or 'Processed'*/

Update tfs
set Row_Status=case when etf.status='Failed' then 'Failed' when etf.status='Success' then 'Processed' else tfs.Row_Status end 
,tfs.Error_Message=etf.[error_message]
from Vault.ThinFileStag tfs
join cte etf on tfs.FileId=etf.fileid and tfs.TransactionId=etf.GenericTransactionID and etf.FileName=tfs.filename
where tfs.FileId=@FileID and Row_Status<>'Failed'


/*Update Proccessed_Flag to 1 for all current fileid records*/ 
update tfs
set Proccessed_Flag=1
from Vault.ThinFileStag tfs
where tfs.FileId=@FileID
----------------------------------------------------------------------------------------------------------------------------------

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

