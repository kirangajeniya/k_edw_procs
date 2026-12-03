-- Database: Accounting
-- Schema: AT
-- Procedure: USP_ATDATAROLLUP_IBNR




CREATE proc [AT].[USP_ATDATAROLLUP_IBNR] @Period varchar(7),--@SOURCESYSTEM VARCHAR(25),
@FREQUENCY int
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
	@qry VARCHAR(MAX), 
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

begin try

UPDATE STATISTICS Accounting.At.SubLedger_Details; 
UPDATE STATISTICS Accounting.At.SubLedger_Details  Nindx_atsdsC; 
UPDATE STATISTICS Accounting.At.SubLedger_Details PK_SubLedger_Details_V6; 
UPDATE STATISTICS Accounting.At.SubLedger_Details [At.subledgerdetailsPeriodSS]
UPDATE STATISTICS Accounting.At.SubLedger; 
UPDATE STATISTICS Accounting.At.SubLedger_Sign;


 IF OBJECT_ID('tempdb..#ATCUSTOMIZATIONS') IS NOT NULL
BEGIN
DROP TABLE #ATCUSTOMIZATIONS
END

SELECT   ACCOUNTINGTREATMENTID,
SOURCESYSTEM  INTO #ATCUSTOMIZATIONS  FROM at.ACCOUNTINGTREATMENTCUSTOMIZATIONS

WHERE FREQUENCY = @FREQUENCY --AND SOURCESYSTEM = @SOURCESYSTEM
GROUP BY  ACCOUNTINGTREATMENTID ,SOURCESYSTEM

update a  set   SubjectToPooling = 1
from Accounting.at.Subledger_details a

   where period =  @Period
		  and L_01 = 'UDV'


DELETE S FROM At.SUBLEDGER S INNER JOIN   #ATCUSTOMIZATIONS  C
ON C.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID AND C.SOURCESYSTEM = S.SOURCESYSTEM WHERE    Period = @Period--CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),@Period , 112),5,2)AS  VARCHAR(10))

    insert into AT.SubLedger (AccountingTreatmentID,
                                   Period,
                                   AccountCode,
                                   TransactionDate,
                                   Amount,
                                   DebitCredit,
                                   ConversionCode,
                                   ConversionRate,
                                   OtherAmount,
                                   JournalType,
                                   JournalSource,
                                   TransactionReference,
                                   Description,
                                   LegalEntity,
                                   L_01,
                                   L_02,
                                   L_03,
                                   L_04,
                                   L_05,
                                   L_06,
                                   L_07,
                                   L_08,
                                   L_09,
                                   L_10,
                                   SubjectToPooling,
                                   SubjectToICP,
                                   SubjectToICPAssumption,
                                   --DueDate ,
                                   DateAdded,
                                   -- CATA_LOB ,
                                   SourceSystem,
                                   -- Policy_Number ,
                                   -- PaymentMethod ,
                                   ICPPercentage,
                                   CommissionICPPercent,
                                   FETICPPercent,
                                   ReportingAmount_3,
                                   ReportingAmount_4,
                                   GeneralDesc,
                                   AT_RECON_ID,
                                   GD9,
			  GD8)
    select S.AccountingTreatmentID,
           Period,
           AccountCode,
           TransactionDate,
           sum(Amount),
           DebitCredit,
           ConversionCode,
           ConversionRate,
           sum(OtherAmount),
           JournalType,
           JournalSource,
           TransactionReference,
           Description,
           LegalEntity,
           L_01,
           L_02,
           L_03,
           L_04,
           L_05,
           L_06,
           L_07,
           L_08,
           L_09,
           L_10,
           SubjectToPooling,
           SubjectToICP,
           SubjectToICPAssumption,
           --DueDate ,
           DateAdded,
           -- CATA_LOB ,
           S.SourceSystem,

           -- PaymentMethod ,
           ICPPercentage,
           CommissionICPPercent,
           FETICPPercent,
           sum(ReportingAmount_3),
           sum(ReportingAmount_4),
           GeneralDesc,
           AT_RECON_ID,
           GD9,
		   GD8
      from AT.SubLedger_Details S inner join  #ATCUSTOMIZATIONS C
on C.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID and C.SOURCESYSTEM = S.SOURCESYSTEM where     Period = @Period--CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),@Period , 112),5,2)AS  VARCHAR(10))
     group by S.AccountingTreatmentID,
              Period,
              AccountCode,
              TransactionDate,
              DebitCredit,
              ConversionCode,
              ConversionRate,
              JournalType,
              JournalSource,
              TransactionReference,
              Description,
              LegalEntity,
              L_01,
              L_02,
              L_03,
              L_04,
              L_05,
              L_06,
              L_07,
              L_08,
              L_09,
              L_10,
              SubjectToPooling,
              SubjectToICP,
              SubjectToICPAssumption,
              --DueDate ,
              DateAdded,
              -- CATA_LOB ,
              S.SourceSystem,
              -- PaymentMethod ,
              ICPPercentage,
              CommissionICPPercent,
              FETICPPercent,
              GeneralDesc,
              AT_RECON_ID,
              GD9,
			  GD8;

	set @v_rows_processed = rowcount_big()
	set @v_last_processed_audit_key = scope_identity()
	set @v_max_audit_key = isnull(@v_last_processed_audit_key,@v_max_audit_key)

	set @v_process_end_datetime = current_timestamp

	exec etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = null,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter='IBNR'

	end try
	begin catch

		set @v_process_end_datetime = current_timestamp
		set @v_error = error_number()
		set @v_error_severity = error_severity() ;
		set @v_error_state = error_state() ;

	set @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ isnull(cast(@v_from as varchar), 'NULL') + ' and '
		+ isnull(cast(@v_to as varchar), 'NULL') + ' .'

	exec etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter='IBNR'
		exec etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		set @v_user_message = @v_user_message + error_message() ;
		raiserror ( @v_user_message, @v_error_severity, @v_error_state )

	end catch

