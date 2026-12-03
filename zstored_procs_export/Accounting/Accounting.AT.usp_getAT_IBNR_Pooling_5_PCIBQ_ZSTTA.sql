-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getAT_IBNR_Pooling_5_PCIBQ_ZSTTA






------------------------------------------------------------------------------
---- Author: 	    Sean Johnson
---- Date: 		    1st-December-2020
---- Description:   Geneate DRAGON Poolling Records for 100243
---- Version	    1.0
------------------------------------------------------------------------------'

CREATE      PROCEDURE [AT].[usp_getAT_IBNR_Pooling_5_PCIBQ_ZSTTA]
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
        @Period DATETIME = AT.get_accounting_period(),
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
    DECLARE @AccountingTreatmentID INT = 900243;
    --  This is hardcoded to the exact accouting treatment because we can't look it up via the "Pooling" field 
    --   in admin.AccountingTreatment as the source treatment 95 is already pooled by another treatment.
    --   This treatment specifically moves the data into a ZSTTA accounts for PCIBQ (see JournalType)


    INSERT INTO [AT].[SubLedger_Details]
    (
        AccountingTreatmentID,
        Period,
        AccountCode,
        TransactionReference,
        TransactionDate,
        Amount,
        DebitCredit,
        ConversionCode,
        ConversionRate,
        OtherAmount,
        JournalType,
        JournalSource,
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
        DueDate,
        SourceSystem,
        [ReportingAmount_3],
        [ReportingAmount_4],
        GeneralDesc,
        GD9,AUDIT_NBR,AT_RECON_ID
    )
    SELECT
        --src.PoolingAccountingTreatmentID,
        @AccountingTreatmentID AS AccountingTreatmentID,
        s.Period,
        CONT.AccountCode,
        s.TransactionReference,
        s.TransactionDate,
                               --SUM(s.Amount * cont.Multiplier),
        SUM(ROUND(CAST(s.Amount AS DECIMAL(15, 3)) * CONT.Multiplier, 2)) AS Amount,
        CASE
            WHEN SUM(s.Amount) > 0 THEN
                CONT.CreditDebit
            ELSE
                CONT.ContraCreditDebit
        END AS CreditDebit,
        s.ConversionCode,
        s.ConversionRate,
        SUM(ROUND(CAST(OtherAmount AS DECIMAL(15, 3)) * CONT.Multiplier, 2)) AS OtherAmount,
        CASE
            WHEN RIGHT(s.Period, 3) = '012' THEN
                CUST.JournalTypeYE
            ELSE
                CUST.JournalType
        END JournalType,
        CUST.JournalSource,
        CUST.[Description],
        CUST.LegalEntity,
        CONT.LegalEntity AS L_01,
        L_02,
        L_03,
        L_04,
        L_05,
        L_06,
        L_07,
        L_08,
        L_09,
        L_10,
        0 AS SubjectToPooling, -- Because this is pooling, we hard code to 0, can't ever be subject to
		 
		   0 AS SubjectToICP,
		   0 AS SubjectToICPAssumption, 
        s.DueDate,
        CUST.SourceSystem,
        SUM(ROUND(CAST(ISNULL(s.ReportingAmount_3, 0) AS DECIMAL(15, 3)) * CONT.Multiplier, 2)) AS reportingamount_3,
        SUM(ROUND(CAST(ISNULL(s.ReportingAmount_4, 0) AS DECIMAL(15, 3)) * CONT.Multiplier, 2)) AS reportingamount_4,
        s.GeneralDesc,
        s.GD9, 0 AS AUDIT_NBR,0 AS AT_RECON_ID
    FROM [AT].[SubLedger_Details] s -- Holds our source data
        JOIN [AT].[AccountingTreatmentControl] [CONT] -- Accounts for our destination
            ON [CONT].[AccountingTreatmentID] = @AccountingTreatmentID
        --aND cont.LegalEntity = s.LegalEntity
        JOIN [AT].[AccountingTreatmentCustomizations] [CUST] -- Customizations for our destination
            ON [CUST].[AccountingTreatmentID] = @AccountingTreatmentID -- Load Account Customoizations for ALAE IBNR (ATID = 163)
    --AND cust.LegalEntity = cont.LegalEntity
    WHERE Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                   + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
          AND s.AccountingTreatmentID = 900135 -- Only load subledger data to be pooled for ALAE Monthly Pooling
          AND s.LegalEntity = 'USC'
          AND L_01 = 'USL' -- Pooling is only subject to DSI Data (Which is dragon only)    
          AND s.AccountCode = '57803' -- Only load one side of the transaction, specifically Chg in IBNR Res Ceded – DNA
    --AND s.JournalSource ='PCIBQ'
    --And cont.AccountCode = '747284'
    GROUP BY s.AccountingTreatmentID,
             s.Period,
             CONT.AccountCode,
             s.TransactionReference,
             s.TransactionDate,
             CONT.CreditDebit,
             CONT.ContraCreditDebit,
             s.ConversionCode,
             s.ConversionRate,
             CUST.JournalType,
             CUST.JournalTypeYE,
             CUST.JournalSource,
             CUST.[Description],
             s.LegalEntity,
             CUST.LegalEntity,
             CONT.LegalEntity,
             L_02,
             L_03,
             L_04,
             L_05,
             L_06,
             L_07,
             L_08,
             L_09,
             L_10,
             s.DueDate,
             CUST.SourceSystem,
             s.GeneralDesc,
             s.GD9, AUDIT_NBR,AT_RECON_ID;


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
                                       @ps_parameter = 'DRAGON Poolling Records for 100243';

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
                                       @ps_parameter = 'DRAGON Poolling Records for 100243';
    EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                                  @user_message = @v_user_message,
                                  @status = 0,
                                  @remedy = 'Contact DB-DW';
    SET @v_user_message = @v_user_message + ERROR_MESSAGE();
    RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

END CATCH;
