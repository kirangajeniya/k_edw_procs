-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Update_ThinFile_Data



 
CREATE   PROC [VAULT].[usp_Update_ThinFile_Data] 
@FileId bigint
/*Exec [VAULT].[usp_Update_ThinFile_Data] @FileId=1960*/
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

/* get current_partition_date*/

declare @current_partition_date datetime 
set @current_partition_date= (SELECT TOP 1   current_partition_date FROM EDW_PREPROD.dbo.partition_manager)

BEGIN TRY
BEGIN TRANSACTION

/*Update StateCode in AdditionalFields*/
Update af
set af.StateCode=sl.code

from [Vault].[AdditionalFields]  af 
 join (select distinct StateProvince,TransactionID from  [Vault].[Coveragetrx]) cov on af.TransactionId=cov.TransactionID
 join [DM_DataStandard].[VAULT].[StateLookup] sl on sl.Description= cov.StateProvince
 where af.FileId=@FileId 

 /* Update TIV in  AdditionalFields*/

 Update af
set TIV=ISNULL(CAST(Dwelling AS DECIMAL(18,3)),0) +  ISNULL(CAST(Contents AS DECIMAL(18,3)),0) +ISNULL(CAST(OtherPermanentstruc AS DECIMAL(18,3)),0) 
 + ISNULL(CAST(LossOfUse AS DECIMAL(18,3)),0) + ISNULL(CAST(UninsuredUnderinsuredLiability AS DECIMAL(18,3)),0) 
  + ISNULL(CAST( EmploymentPracticesLiability AS DECIMAL(18,3)),0) 
 + ISNULL(CAST( DirectorsAndOfficersLiability AS DECIMAL(18,3)),0) 
  + ISNULL(CAST(  ExcessLiabilityCoverage AS DECIMAL(18,3)),0) 

FROM Vault.TRANSACTIONS  T  INNER JOIN Vault.AdditionalFields af  ON af.FileId = T.FileId AND af.TransactionId = T.TransactionId
 where t.[Productcode] in ('Vault Home complete') 
  and af.FileId=@FileId

 
 /*Update SumpPumpSewersDrains in AdditionalFields*/

 Update af
 Set SumpPumpSewersDrains=CASE WHEN HouseType='Homeowner'
	THEN
	COALESCE(Dwelling,0)
	 WHEN HouseType IN ('Condo/Co-op','Tenant ')
	THEN
	COALESCE(Contents,0)
	ELSE SumpPumpSewersDrains END 
from Vault.TRANSACTIONS  T  INNER JOIN Vault.AdditionalFields af  ON af.FileId = T.FileId AND af.TransactionId = T.TransactionId
 where  --t.PolicyNumber not like '9%'
 t.FileName not like  'VaultThinFile_%'
  and af.FileId=@FileId

 /*Update SublineCode  in AdditionalFields*/

 Update af
 set af.sublinecode=
 CASE WHEN t.Productcode ='Vault Excess Liability'  THEN 399
  WHEN t.Productcode ='Vault Home Complete' THEN 2
	ELSE  NULL END   
FROM Vault.TRANSACTIONS  T  INNER JOIN Vault.AdditionalFields af  ON af.FileId = T.FileId AND af.TransactionId = T.TransactionId
 where af.FileId=@FileId


 /*Update ConstructionFlag in AdditionalFields*/

 Update af
 set ConstructionFlag='N'
 from Vault.TRANSACTIONS  T  INNER JOIN Vault.AdditionalFields af  ON af.FileId = T.FileId AND af.TransactionId = T.TransactionId
 where  t.[Productcode]<>'Vault Excess Liability'
  and af.FileId=@FileId

 /*Update UnderwriterLastName,UnderwriterFirstName in Submission*/

  ;with submission_cte as
(
select distinct  LTRIM(RTRIM(COALESCE(UnderwriterLastName,''))) as UnderwriterLastName
,LTRIM(RTRIM(COALESCE(UnderwriterFirstName,''))) as UnderwriterFirstName
,UPPER(LEFT(LTRIM(RTRIM(COALESCE(UnderwriterFirstName,''))), 2)
					    + LEFT(LTRIM(RTRIM(COALESCE(UnderwriterLastName,''))), 2)
					   + RIGHT(LTRIM(RTRIM(COALESCE(UnderwriterLastName,''))), 2)
					     ) AS u_a_code
from [Vault].[Submission]
where FORMAT(inserted_date, 'yyyy-MM-dd HH:00:00')<(select distinct FORMAT(inserted_date, 'yyyy-MM-dd HH:00:00') from [Vault].[Submission] where fileid=@FileId)
)

Update sub
set sub.UnderwriterLastName=subold.UnderwriterLastName,
    sub.UnderwriterFirstName=subold.UnderwriterFirstName
from [Vault].[Submission] sub
join submission_cte subold on 
					subold.u_a_code=UPPER(LEFT(LTRIM(RTRIM(COALESCE(sub.UnderwriterFirstName,''))), 2)
					    + LEFT(LTRIM(RTRIM(COALESCE(sub.UnderwriterLastName,''))), 2)
					   + RIGHT(LTRIM(RTRIM(COALESCE(sub.UnderwriterLastName,''))), 2)
					   )
where fileid=@FileID


 /*Update HouseType to Homeowners for all Policies starting with 'HO'*/

 Update af
 set HouseType='HomeOwners'
 from Vault.TRANSACTIONS  T  INNER JOIN Vault.AdditionalFields af  ON af.FileId = T.FileId AND af.TransactionId = T.TransactionId
 where  t.policynumber like 'HO%'
 and af.FileId=@FileId

 /*Update  TransactionIssueDate to the following month's  first starting date if it is below than that*/

Update Vault.TRANSACTIONS set TransactionIssueDate= @current_partition_date
 where TransactionIssueDate<@current_partition_date and --PolicyNumber like '9%'
  FileName like  'VaultThinFile_%'
 and FileId=@FileId


 /*Update TransactionIssueDate for OneShield*/

 IF OBJECT_ID('tempdb..#accounting_periods') IS NOT NULL
drop table #accounting_periods

SELECT P2.accounting_period_date as reg_date
, isnull(P1.accounting_period_close_date+1,'') Accounting_Start_Date
, P2.accounting_period_close_date as Accounting_End_Date 
        into #accounting_periods 
		FROM Insight.dbo.accounting_periods P2 left join
        Insight.dbo.accounting_periods P1 on P2.accounting_period_key =P1.accounting_period_key+1;

DECLARE @CURRENT_REG_DATE DATETIME;

 SELECT @CURRENT_REG_DATE=   reg_date
        FROM  #accounting_periods P 
        where getdate() between   
        DATEADD(dd, DATEDIFF(dd, 0,Accounting_Start_Date), 0) and DATEADD(dd, DATEDIFF(dd, 0,Accounting_End_Date), 0)

INSERT INTO [Vault].[TrasactionDateUpdate]
           ([FileId]
           ,[TransactionID]
           ,[PolicyNumber]
           ,[TransactionIssueDate]
		   ,[TransactionEffectiveDate]
           ,[UpdatedTransactionIssueDate]
           ,[Inserted_date])

select t.fileid as fileid
,t.Transactionid as Transactionid
,t.policynumber as PolicyNumber 
,t.TransactionIssueDate
,t.[TransactionEffectiveDate]
,@CURRENT_REG_DATE  as  newTransactionIssueDate
,getdate() as Inserted_date
from AW_src.vault.Transactions t 
		CROSS APPLY AW_STG.dbo.get_transaction_date (CAST((CAST(t.TransactionIssueDate  AS DATE)) AS DATETIME),CAST((CAST(t.PolicyEffectiveDate AS DATE)) AS DATETIME))
where  FileName not like  'VaultThinFile_%' and new_transaction_date<@CURRENT_REG_DATE
 and t.row_status='Processed' and FileId=@FileId


 Update t
 set t.TransactionIssueDate=@CURRENT_REG_DATE
 from AW_src.vault.Transactions t 
		CROSS APPLY AW_STG.dbo.get_transaction_date (CAST((CAST(t.TransactionIssueDate  AS DATE)) AS DATETIME),CAST((CAST(t.PolicyEffectiveDate AS DATE)) AS DATETIME))
where  FileName not like  'VaultThinFile_%' and new_transaction_date<@CURRENT_REG_DATE
 and t.row_status='Processed' and FileId=@FileId
 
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

