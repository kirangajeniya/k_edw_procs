-- Database: Accounting
-- Schema: AT
-- Procedure: usp_Archive_ATdata


 

CREATE   PROCEDURE  [AT].[usp_Archive_ATdata]


AS 



	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@SrcSystem VARCHAR(75) , -- source of data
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
	@Period datetime = at.get_accounting_period(),
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) ,
	@Number_offdaystokeep SMALLINT
 
SET @v_error = 0
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name
	SELECT @Number_offdaystokeep = 65

BEGIN TRY
	BEGIN TRANSACTION
	BEGIN 

		INSERT AT.SubLedger_Details_History
		(SubLedgerID, AccountingTreatmentID, Period, AccountCode, TransactionDate, Amount, DebitCredit, ConversionCode, ConversionRate,
		OtherAmount, JournalType, JournalSource, TransactionReference, Description, LegalEntity, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10, SubjectToPooling, SubjectToICP, 
		SubjectToICPAssumption, DueDate, DateAdded, CATA_LOB, SourceSystem, Policy_Number, PaymentMethod, ICPPercentage, CommissionICPPercent, FETICPPercent, ReportingAmount_3,
		ReportingAmount_4, GeneralDesc, AUDIT_NBR, AT_RECON_ID, GD9, GD8, GD7)
		SELECT  [SubLedgerID], AccountingTreatmentID, Period, AccountCode, TransactionDate, Amount, DebitCredit, ConversionCode, ConversionRate, OtherAmount, JournalType, JournalSource, TransactionReference, Description, 
		LegalEntity, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, DueDate, DateAdded, CATA_LOB, SourceSystem, Policy_Number, PaymentMethod, 
		ICPPercentage, CommissionICPPercent, FETICPPercent, ReportingAmount_3, ReportingAmount_4, GeneralDesc, AUDIT_NBR, AT_RECON_ID, GD9, GD8, GD7
		FROM AT.SubLedger_Details
		WHERE  DateAdded  <= GETDATE()-@Number_offdaystokeep   ;

		DELETE FROM AT.SubLedger_Details WHERE  DateAdded  <= GETDATE()-@Number_offdaystokeep   ;


		INSERT AT.SubLedger_History
		(SubLedgerID,   AccountingTreatmentID, Period, AccountCode, TransactionDate, Amount, DebitCredit, ConversionCode, ConversionRate, OtherAmount, JournalType, JournalSource, TransactionReference, Description, 
		LegalEntity, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, DueDate, DateAdded, CATA_LOB, SourceSystem, Policy_Number, PaymentMethod, 
		ICPPercentage, CommissionICPPercent, FETICPPercent, ReportingAmount_3, ReportingAmount_4, GeneralDesc, GD9, GD8, GD7, AT_RECON_ID)
		SELECT		SubLedgerID,  AccountingTreatmentID, Period, AccountCode, TransactionDate, Amount, DebitCredit, ConversionCode, ConversionRate, OtherAmount, JournalType, JournalSource, TransactionReference, 
		Description, LegalEntity, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, DueDate, DateAdded, CATA_LOB, SourceSystem, Policy_Number, PaymentMethod, 
		ICPPercentage, CommissionICPPercent, FETICPPercent, ReportingAmount_3, ReportingAmount_4, GeneralDesc, GD9, GD8, GD7, AT_RECON_ID 
		FROM AT.SubLedger WHERE  DateAdded  < GETDATE()-@Number_offdaystokeep   ;

		DELETE FROM AT.SubLedger WHERE  DateAdded  <  GETDATE()-@Number_offdaystokeep  ;


		INSERT AT.SubLedger_Sign_History
		(SubLedgerID,OrigSubLedgerID, AccountingTreatmentID, Period, AccountCode, TransactionDate, Amount, DebitCredit, ConversionCode, ConversionRate, OtherAmount, JournalType, JournalSource, TransactionReference, Description, 
		LegalEntity, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, DueDate, DateAdded, CATA_LOB, SourceSystem, Policy_Number, PaymentMethod, 
		ICPPercentage, CommissionICPPercent, FETICPPercent, ReportingAmount_3, ReportingAmount_4, GeneralDesc, GD9, Frequency, GD8, GD7, AT_RECON_ID)
		SELECT SubLedgerID, OrigSubLedgerID, AccountingTreatmentID, Period, AccountCode, TransactionDate, Amount, DebitCredit, ConversionCode, ConversionRate, OtherAmount, JournalType, JournalSource, TransactionReference, Description, 
		LegalEntity, L_01, L_02, L_03, L_04, L_05, L_06, L_07, L_08, L_09, L_10, SubjectToPooling, SubjectToICP, SubjectToICPAssumption, DueDate, DateAdded, CATA_LOB, SourceSystem, Policy_Number, PaymentMethod, 
		ICPPercentage, CommissionICPPercent, FETICPPercent, ReportingAmount_3, ReportingAmount_4, GeneralDesc, GD9, Frequency, GD8, GD7, AT_RECON_ID 
		FROM  AT.SubLedger_Sign  WHERE  DateAdded  <= GETDATE()-@Number_offdaystokeep   ;

		DELETE FROM AT.SubLedger_Sign  WHERE  DateAdded  <= GETDATE()-@Number_offdaystokeep   ;
	END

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
	@ps_parameter=@SrcSystem
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH