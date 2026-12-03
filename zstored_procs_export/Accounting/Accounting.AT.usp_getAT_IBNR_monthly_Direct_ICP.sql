-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getAT_IBNR_monthly_Direct_ICP






------------------------------------------------------------------------------
---- Author: 	    Sean Johnson
---- Date: 		    07-November-2020
---- Description: 	Monthly Gross & Ceded IBNR ICP 

--- 900017	IBNR Monthly Gross
--- 900045	IBNR Monthly Ceded

---- Revision: 
------------------------------------------------------------------------------'

CREATE     PROC [AT].[usp_getAT_IBNR_monthly_Direct_ICP]
AS

SET NOCOUNT ON;
SET ANSI_WARNINGS OFF;

DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50),
        @Period DATETIME = AT.get_accounting_period();

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY

    BEGIN TRANSACTION;

    /*
		* Step 1 - Calculate ICP Monthly IBNR Gross for DNA and all the Legal Entities it assumes
		*/

    --declare @Period VARCHAR(7)  ='2015009'


    INSERT INTO [AT].[SubLedger_Details]
    (
        [AccountingTreatmentID],
        [Period],
        [AccountCode],
        [TransactionReference],
        [TransactionDate],
        [Amount],
        [DebitCredit],
        [ConversionCode],
        [ConversionRate],
        [OtherAmount],
        [JournalType],
        [JournalSource],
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
        [SourceSystem],
        [GeneralDesc],
        GD9,
        AUDIT_NBR,
        AT_RECON_ID
    )
    SELECT AccountingTreatmentID,
           Period,
           AccountCode,
           TransactionReference,
           TransactionDate,
           SUM(Amount) AS Amount,
           CreditDebit,
           ConversionCode,
           ConversionRate,
           SUM(OtherAmount) AS OtherAmount,
           JournalType,
           JournalSource,
           [Description],
           LegalEntity,
           L01,
           L02,
           L03,
           L04,
           L05,
           L06,
           L07,
           L08,
           L09,
           L10,
           SubjectToPooling,
           SubjectToICP,
           SubjectToICPAssumption,
           DueDate,
           SourceSystem,
           GD1,
           GD9,
           '999999' AS AUDIT_NBR,
           '999999' AS AT_RECON_ID
    FROM
    (
        SELECT c.AccountingTreatmentID,     -- This is the ICP AccountTreatmentID, not the source
               s.Period,
               c.AccountCode,
               z.TransactionReference,
               CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
              -- GrossIBNRChange_Total Amount,
                                                        ((CONVERT(DECIMAL(15, 3), s.GrossIBNRChange_Total)) * s.TransactionICP) * c.Multiplier AS Amount,
               CASE
                   WHEN (s.GrossIBNRChange_Total) > 0 THEN
                       c.CreditDebit
                   ELSE
                       c.ContraCreditDebit
               END AS CreditDebit,
               'USD' AS ConversionCode,     -- IBNR Is alwasy in USD, hard code
               '1.0' AS ConversionRate,     -- INBR Is always in USD, hard code
              -- GrossIBNRChange_Total OtherAmount,
                                                        ((CONVERT(DECIMAL(15, 3), s.GrossIBNRChange_Total)) * s.TransactionICP) * c.Multiplier AS OtherAmount,
               CASE
                   WHEN SUBSTRING(s.Period, 5, 3) = '012' THEN
                       z.JournalTypeYE
                   ELSE
                       z.JournalType
               END AS JournalType,          -- Otherwise do th standard				
               z.JournalSource,
               z.[Description] + '-' + CASE
                                           WHEN z.SourceSystem = 'DRAGON' THEN
                                               'IVOS'
                                           ELSE
                                               z.SourceSystem
                                       END AS Description,
               CASE
                   WHEN c.LegalEntity = '' THEN
                       CASE
                           WHEN s.L01 IN ( 'DCI', 'DCS', 'DPR' )
                                AND s.TransactionICP = 0.70 THEN
                               'USC'
                           ELSE
                               s.MBU
                       END
                   ELSE
                       c.LegalEntity
               END AS LegalEntity,
               0 AS SubjectToPooling,       -- Because this is ICP, we hard code to 0, can't ever be subject to
               0 AS SubjectToICP,           -- Because this is ICP, we hard code to 0, can't ever be subject to
               0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
               NULL AS DueDate,
               z.SourceSystem AS SourceSystem,
               CASE
                   WHEN c.LegalEntity = '' THEN
                       CASE
                           WHEN
                           (
                               (
                                   s.PolicySource IN ( 'DRAGON', 'IVOS' )
                                   AND
                                   (
                                       s.L01 IN ( 'USL' )
                                       AND s.TransactionICP = 0.63
                                   )
                               )
                               OR
                               (
                                   s.PolicySource IN ( 'DRAGON', 'IVOS' )
                                   AND
                                   (
                                       s.L01 IN ( 'DCI', 'DCS', 'DPR' )
                                       AND s.TransactionICP = 0.70
                                   )
                               )
                           ) THEN
                               'USP'
                           ELSE
                               ISNULL(s.L01, '')
                       END
                   ELSE
                       c.LegalEntity
               END AS L01,
               ISNULL(L02, '') L02,
               ISNULL(L03, '') L03,
               ISNULL(L04, '') L04,
               ISNULL(L05, '') L05,
               CASE
                   WHEN c.LegalEntity = '' THEN
                       ISNULL(s.L06, '')
                   ELSE
                       'BBDA'
               END AS L06,
               ISNULL(L07, '') L07,
               ISNULL(L08, '') L08,
               ISNULL(L09, '') L09,
               ISNULL(L10, '') L10,
               CASE
                   WHEN z.SourceSystem = 'DRAGON' THEN
                       'IVOS'
                   ELSE
                       z.SourceSystem
               END AS GeneralDesc,
               CASE
                   WHEN
                   (
                       (
                           s.PolicySource IN ( 'DRAGON', 'IVOS' )
                           AND
                           (
                               s.L01 IN ( 'USL' )
                               AND s.TransactionICP = 0.63
                           )
                       )
                       OR
                       (
                           s.PolicySource IN ( 'DRAGON', 'IVOS' )
                           AND
                           (
                               s.L01 IN ( 'DCI', 'DCS', 'DPR' )
                               AND s.TransactionICP = 0.70
                           )
                       )
                   ) THEN
                       'USP'
                   ELSE
                       ISNULL(s.L01, '')
               END AS GD9,
               GD1
        FROM IBNR.dbo.IBNR_Monthly_SunGL_Staging s
            INNER JOIN AT.AccountingTreatmentControl c -- Account Codes
                ON c.AccountingTreatmentID = 900017 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
            INNER JOIN AT.AccountingTreatmentCustomizations z -- Journal Entry Customizations
                ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
                   AND s.MBU = z.LegalEntity -- Match on the source transactions Legal Entity
                   AND s.PolicySource = z.SourceSystem
        WHERE Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
              AND s.GrossIBNRChange_Total <> 0
              AND s.L01 NOT IN ( 'AHK', 'BDA' )
    ) sub
    GROUP BY AccountingTreatmentID,
             SubjectToICPAssumption,
             Period,
             AccountCode,
             TransactionReference,
             TransactionDate,
             CreditDebit,
             ConversionCode,
             ConversionRate,
             JournalType,
             JournalSource,
             [Description],
             LegalEntity,
             SubjectToPooling,
             SubjectToICP,
             SubjectToICPAssumption,
             DueDate,
             SourceSystem,
             L01,
             L02,
             L03,
             L04,
             L05,
             L06,
             L07,
             L08,
             L09,
             L10,
             GD9,
             GD1
    HAVING SUM(Amount) <> 0
    UNION ALL


    /*
		* Step 2 - Calculate ICP Monthly IBNR CEDED for DNA and all the Legal Entities it assumes
		*/



    SELECT AccountingTreatmentID,
           Period,
           AccountCode,
           TransactionReference,
           TransactionDate,
           SUM(Amount) AS Amount,
           CreditDebit,
           ConversionCode,
           ConversionRate,
           SUM(OtherAmount) AS OtherAmount,
           JournalType,
           JournalSource,
           [Description],
           LegalEntity,
           L01,
           L02,
           L03,
           L04,
           L05,
           L06,
           L07,
           L08,
           L09,
           L10,
           SubjectToPooling,
           SubjectToICP,
           SubjectToICPAssumption,
           DueDate,
           SourceSystem,
           GD1,
           GD9,
           AUDIT_NBR,
           AT_RECON_ID
    FROM
    (
        SELECT c.AccountingTreatmentID,     -- This is the ICP AccountTreatmentID, not the source
               s.Period,
               c.AccountCode,
               z.TransactionReference,
               CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
			   --CededIBNRChange_Total Amount,
               ((CONVERT(DECIMAL(15, 3), s.CededIBNRChange_Total) * -1) * s.TransactionICP) * c.Multiplier AS Amount,
               CASE
                   WHEN (s.CededIBNRChange_Total * -1) > 0 THEN
                       c.CreditDebit
                   ELSE
                       c.ContraCreditDebit
               END AS CreditDebit,
               'USD' AS ConversionCode,     -- IBNR Is alwasy in USD, hard code
               '1.0' AS ConversionRate,     -- INBR Is always in USD, hard code
			  -- CededIBNRChange_Total Otheramount,
               ((CONVERT(DECIMAL(15, 3), s.CededIBNRChange_Total) * -1) * s.TransactionICP) * c.Multiplier AS OtherAmount,
               CASE
                   WHEN SUBSTRING(s.Period, 5, 3) = '012' THEN
                       z.JournalTypeYE
                   ELSE
                       z.JournalType
               END AS JournalType,          -- Otherwise do th standard		 
               z.JournalSource,
               z.[Description] + '-' + CASE
                                           WHEN z.SourceSystem = 'DRAGON' THEN
                                               'IVOS'
                                           ELSE
                                               z.SourceSystem
                                       END AS Description,
               0 AS SubjectToPooling,       -- Because this is ICP, we hard code to 0, can't ever be subject to
               0 AS SubjectToICP,           -- Because this is ICP, we hard code to 0, can't ever be subject to
               0 AS SubjectToICPAssumption, -- Because this is ICP, we hard code to 0, can't ever be subject to
               NULL AS DueDate,
               z.SourceSystem,
               CASE
                   WHEN c.LegalEntity = '' THEN
                       CASE
                           WHEN s.L01 IN ( 'DCI', 'DCS', 'DPR' )
                                AND s.TransactionICP = 0.70 THEN
                               'USC'
                           ELSE
                               s.MBU
                       END
                   ELSE
                       c.LegalEntity
               END AS LegalEntity,
               CASE
                   WHEN c.LegalEntity = '' THEN
                       CASE
                           WHEN
                           (
                               (
                                   s.PolicySource IN ( 'DRAGON', 'IVOS' )
                                   AND
                                   (
                                       s.L01 IN ( 'USL' )
                                       AND s.TransactionICP = 0.63
                                   )
                               )
                               OR
                               (
                                   s.PolicySource IN ( 'DRAGON', 'IVOS' )
                                   AND
                                   (
                                       s.L01 IN ( 'DCI', 'DCS', 'DPR' )
                                       AND s.TransactionICP = 0.70
                                   )
                               )
                           ) THEN
                               'USP'
                           ELSE
                               ISNULL(s.L01, '')
                       END
                   ELSE
                       c.LegalEntity
               END AS L01,
               ISNULL(L02, '') L02,
               ISNULL(L03, '') L03,
               ISNULL(L04, '') L04,
               ISNULL(L05, '') L05,
               CASE
                   WHEN c.LegalEntity = '' THEN
                       ISNULL(s.L06, '')
                   ELSE
                       'BBDA'
               END AS L06,
               ISNULL(L07, '') L07,
               ISNULL(L08, '') L08,
               ISNULL(L09, '') L09,
               ISNULL(L10, '') L10,
               CASE
                   WHEN z.SourceSystem = 'DRAGON' THEN
                       'IVOS'
                   ELSE
                       z.SourceSystem
               END AS GeneralDesc,
               CASE
                   WHEN
                   (
                       (
                           s.PolicySource IN ( 'DRAGON', 'IVOS' )
                           AND
                           (
                               s.L01 IN ( 'USL' )
                               AND s.TransactionICP = 0.63
                           )
                       )
                       OR
                       (
                           s.PolicySource IN ( 'DRAGON', 'IVOS' )
                           AND
                           (
                               s.L01 IN ( 'DCI', 'DCS', 'DPR' )
                               AND s.TransactionICP = 0.70
                           )
                       )
                   ) THEN
                       'USP'
                   ELSE
                       ISNULL(s.L01, '')
               END AS GD9,
               GD1,
               '999999' AS AUDIT_NBR,
               '999999' AS AT_RECON_ID
        FROM IBNR.dbo.IBNR_Monthly_SunGL_Staging s
            INNER JOIN AT.AccountingTreatmentControl c -- Account Codes
                ON c.AccountingTreatmentID = 900045 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
            INNER JOIN AT.AccountingTreatmentCustomizations z -- Journal Entry Customizations
                ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
                   AND s.MBU = z.LegalEntity -- Match on the source transactions Legal Entity
                   AND s.PolicySource = z.SourceSystem
        WHERE Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
              AND s.CededIBNRChange_Total <> 0
              AND s.L01 NOT IN ( 'AHK', 'BDA' )
    ) sub
    GROUP BY AccountingTreatmentID,
             SubjectToICPAssumption,
             Period,
             AccountCode,
             TransactionReference,
             TransactionDate,
             CreditDebit,
             ConversionCode,
             ConversionRate,
             JournalType,
             JournalSource,
             [Description],
             LegalEntity,
             L01,
             L02,
             L03,
             L04,
             L05,
             L06,
             L07,
             L08,
             L09,
             L10,
             SubjectToPooling,
             SubjectToICP,
             SubjectToICPAssumption,
             DueDate,
             SourceSystem,
             GD1,
             GD9,
             AUDIT_NBR,
             AT_RECON_ID
    HAVING SUM(Amount) <> 0;




    SET @vn_rows_processed = ROWCOUNT_BIG();
    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id,
                                       @ps_parameter = 'IBNR Monthly Direct ICP';

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message
        = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */

    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;



