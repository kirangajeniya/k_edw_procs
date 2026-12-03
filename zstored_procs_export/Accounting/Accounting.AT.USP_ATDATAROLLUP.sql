-- Database: Accounting
-- Schema: AT
-- Procedure: USP_ATDATAROLLUP


CREATE  PROC at.USP_ATDATAROLLUP @Period VARCHAR(7),@SOURCESYSTEM VARCHAR(25),@FREQUENCY INT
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

BEGIN TRY

---SD-SD-208420
--CDPAPAC-1002
--IF (@SOURCESYSTEM = 'PREMIUM' AND @FREQUENCY = 2)
--BEGIN 
--EXEC Accounting.[AT].[usp_getat_payables_eBao] @SOURCESYSTEM
--END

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

WHERE FREQUENCY = @FREQUENCY AND SOURCESYSTEM = @SOURCESYSTEM
GROUP BY  ACCOUNTINGTREATMENTID ,SOURCESYSTEM




DELETE S FROM At.SUBLEDGER S INNER JOIN   #ATCUSTOMIZATIONS  C
ON C.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID AND C.SOURCESYSTEM = S.SOURCESYSTEM WHERE    Period = @Period--CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),@Period , 112),5,2)AS  VARCHAR(10))
AND s.SOURCESYSTEM = @SOURCESYSTEM
    INSERT INTO AT.SubLedger (AccountingTreatmentID,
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
			  GD8,
			  GD7)
    SELECT S.AccountingTreatmentID,
           Period,
           AccountCode,
           TransactionDate,
           SUM(Amount),
           DebitCredit,
           ConversionCode,
           ConversionRate,
           SUM(OtherAmount),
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
           SUM(ReportingAmount_3),
           SUM(ReportingAmount_4),
           GeneralDesc,
           AT_RECON_ID,
           GD9,
		   GD8,
		   GD7
      FROM AT.SubLedger_Details S INNER JOIN  #ATCUSTOMIZATIONS C
ON C.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID AND C.SOURCESYSTEM = S.SOURCESYSTEM WHERE     s.Period = @Period--CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),@Period , 112),5,2)AS  VARCHAR(10))
AND  s.SOURCESYSTEM = @SOURCESYSTEM
     GROUP BY S.AccountingTreatmentID,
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
			  GD8,
			  GD7;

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
	@ps_parameter=@SourceSystem

	END TRY
	BEGIN CATCH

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
	@ps_parameter=@SourceSystem
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH

