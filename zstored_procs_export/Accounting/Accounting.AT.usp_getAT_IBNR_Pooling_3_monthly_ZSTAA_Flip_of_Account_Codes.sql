-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getAT_IBNR_Pooling_3_monthly_ZSTAA_Flip_of_Account_Codes







------------------------------------------------------------------------------
---- Author: 	    Sean Johnson
---- Date: 		    1st-December-2020
---- Description:   DRAGON Poolling - Flip Account Codes
---- Version	    1.0
------------------------------------------------------------------------------'

CREATE      PROCEDURE [AT].[usp_getAT_IBNR_Pooling_3_monthly_ZSTAA_Flip_of_Account_Codes] -- EXEC [AT].[usp_getAT_IBNR_Pooling_3_monthly_ZSTAA_Flip_of_Account_Codes]
AS
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @v_process_name VARCHAR(100),       -- sproc/process doing the work
        @v_source_name VARCHAR(75),         -- source of data
        @v_last_processed_audit_key BIGINT,
        @v_max_audit_key BIGINT,
        @v_max_external_event_id BIGINT,
        @v_checkpoint BIGINT,
        @v_process_start_datetime DATETIME, -- run start time
        @v_process_end_datetime DATETIME,   -- run end time
        @v_rows_processed BIGINT,           -- rows inserted
        @v_data_datetime DATETIME,          -- data processed up to
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @Period DATETIME =  [AT].get_accounting_period(),
        @v_error_state INT,
        @qry VARCHAR(MAX),
        @v_from VARCHAR(21),
        @v_to VARCHAR(21);

SET @v_error = 0;
SET @v_process_name = OBJECT_SCHEMA_NAME(@@procid) + '.' + OBJECT_NAME(@@procid);

SET @v_rows_processed = 0;
SET @v_process_start_datetime = CURRENT_TIMESTAMP;

SELECT @v_data_datetime = data_datetime,
       @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
       @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
FROM ETL.dbo.etl_controller
WHERE process_name = @v_process_name;

BEGIN TRY
    BEGIN TRANSACTION;

INSERT INTO [AT].[SubLedger_Details]
(
    [AccountingTreatmentID],
    [Period],
    [AccountCode],
    [TransactionDate],
    [Amount],
    [DebitCredit],
    [ConversionCode],
    [ConversionRate],
    [OtherAmount],
    [JournalType],
    [JournalSource],
    [TransactionReference],
    [Description],
    [LegalEntity],
    [L_01],
    [L_02],
    [L_03],
    [L_04],
    [L_05],
    [L_06],
    [L_07],
    [L_08],
    [L_09],
    [L_10],
    [SubjectToPooling],
    [SubjectToICP],
    [SubjectToICPAssumption],
    [DueDate],
    [DateAdded],
    [CATA_LOB],
    [SourceSystem],
    [Policy_Number],
    [PaymentMethod],
    [ICPPercentage],
    [CommissionICPPercent],
    [FETICPPercent],
    [ReportingAmount_3],
    [ReportingAmount_4],
    [GeneralDesc],
    [GD9],
    [GD8],AUDIT_NBR,AT_RECON_ID
)
SELECT [AccountingTreatmentID],
       [Period],
     
	 CASE
           WHEN LegalEntity = 'USC'
                AND L_01 IN ( 'USL', 'UDV' ) THEN
               CASE
                   WHEN AccountCode = '17454' THEN
                       '17402'
                   WHEN AccountCode = '17402' THEN
                       '17454'
                   WHEN AccountCode = '57854' THEN
                       '57803'
                   WHEN AccountCode = '57803' THEN
                       '57854'
               END
           WHEN LegalEntity = 'USC'
                AND L_01 IN ( 'USP', 'UAI' ) THEN
               CASE
                   WHEN AccountCode = '27554' THEN
                       '27502'
                   WHEN AccountCode = '27502' THEN
                       '27554'
                   WHEN AccountCode = '57954' THEN
                       '57902'
                   WHEN AccountCode = '57902' THEN
                       '57954'
               END
       END AS [AccountCode],

       [TransactionDate],
       CASE
           WHEN AccountingTreatmentID = 900092 THEN
       (Amount * -1)
           ELSE
       (Amount * -1)
       END AS [Amount],
     
	 CASE
           WHEN AccountingTreatmentID = 900092 THEN
               CASE
                   WHEN DebitCredit = 'D' THEN
                       'C'
                   WHEN DebitCredit = 'C' THEN
                       'D'
               END
           ELSE
               CASE
                   WHEN DebitCredit = 'D' THEN
                       'C'
                   WHEN DebitCredit = 'C' THEN
                       'D'
               END
       END AS DebitCredit,
 
       [ConversionCode],
       [ConversionRate],

       CASE
           WHEN AccountingTreatmentID = 900092 THEN
       (OtherAmount * -1)
           ELSE
       (OtherAmount * -1)
       END AS [OtherAmount],
 
       [JournalType],
       [JournalSource],
       [TransactionReference],
       [Description],
       [LegalEntity],
       [L_01],
       [L_02],
       [L_03],
       [L_04],
       [L_05],
       [L_06],
       [L_07],
       [L_08],
       [L_09],
       [L_10],
       [SubjectToPooling],
       [SubjectToICP],
       [SubjectToICPAssumption],
       [DueDate],
       [DateAdded],
       [CATA_LOB],
       [SourceSystem],
       [Policy_Number],
       [PaymentMethod],
       [ICPPercentage],
       [CommissionICPPercent],
       [FETICPPercent],
       [ReportingAmount_3],
       [ReportingAmount_4],
       [GeneralDesc],
       [GD9],
       [GD8],
		   0 AS AUDIT_NBR,0 AS AT_RECON_ID

FROM [AT].[SubLedger_Details]
WHERE AccountingTreatmentID IN ( 900111, 900092 )
      AND Period = cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))


    SET @v_rows_processed = ROWCOUNT_BIG();
    SET @v_last_processed_audit_key = SCOPE_IDENTITY();
    SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key, @v_max_audit_key);

    SET @v_process_end_datetime = CURRENT_TIMESTAMP;

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                                       @pn_rows_processed = @v_rows_processed,
                                       @pn_max_external_event_id = @v_max_external_event_id,
                                       @pdt_data_datetime = @v_data_datetime,
                                       @pdt_process_start_datetime = @v_process_start_datetime,
                                       @pdt_process_end_datetime = @v_process_end_datetime,
                                       @pn_error_number = @v_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @v_max_audit_key,
                                       @ps_parameter = 'DRAGON Pooling Flip Account Codes';

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@trancount > 0
        ROLLBACK TRANSACTION;

    SET @v_process_end_datetime = CURRENT_TIMESTAMP;
    SET @v_error = ERROR_NUMBER();
    SET @v_error_severity = ERROR_SEVERITY();
    SET @v_error_state = ERROR_STATE();

    SET @v_user_message
        = 'Error: Loading ' + @v_process_name + ' data between event range ' + ISNULL(CAST(@v_from AS VARCHAR), 'NULL')
          + ' and ' + ISNULL(CAST(@v_to AS VARCHAR), 'NULL') + ' .';

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                                       @pn_rows_processed = @v_rows_processed,
                                       @pdt_process_start_datetime = @v_process_start_datetime,
                                       @pdt_data_datetime = @v_data_datetime,
                                       @pdt_process_end_datetime = @v_process_end_datetime,
                                       @pn_error_number = @v_error,
                                       @ps_comment = @v_user_message,
                                       @pn_max_processed_event_id = @v_max_audit_key,
                                       @ps_parameter = 'DRAGON Pooling Flip Account Codes';
    EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                                  @user_message = @v_user_message,
                                  @status = 0,
                                  @remedy = 'Contact DB-DW';
    SET @v_user_message = @v_user_message + ERROR_MESSAGE();
    RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

END CATCH;
