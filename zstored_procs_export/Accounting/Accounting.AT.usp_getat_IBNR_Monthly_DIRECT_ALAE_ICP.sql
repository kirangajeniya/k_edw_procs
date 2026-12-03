-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_IBNR_Monthly_DIRECT_ALAE_ICP


create     proc [AT].[usp_getat_IBNR_Monthly_DIRECT_ALAE_ICP]
as
SET NOCOUNT ON;
SET ANSI_WARNINGS OFF;

DECLARE @vs_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @v_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @vs_object_name VARCHAR(50),
        @Period DATETIME = AT.get_accounting_period();

SET @v_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @v_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;


begin try

    BEGIN TRANSACTION;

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
               ((CONVERT(DECIMAL(15, 3), s.GROSS_ALAE_AMT)) * s.TransactionICP) * c.Multiplier AS Amount,
               CASE
                   WHEN (s.GROSS_ALAE_AMT) > 0 THEN
                       c.CreditDebit
                   ELSE
                       c.ContraCreditDebit
               END AS CreditDebit,
               'USD' AS ConversionCode,     -- IBNR Is alwasy in USD, hard code
               '1.0' AS ConversionRate,     -- INBR Is always in USD, hard code
               ((CONVERT(DECIMAL(15, 3), s.GROSS_ALAE_AMT)) * s.TransactionICP) * c.Multiplier AS OtherAmount,
               CASE
                   WHEN SUBSTRING(s.Period, 5, 3) = '012' THEN
                       z.JournalTypeYE
                   ELSE
                       z.JournalType
               END AS JournalType,          -- Otherwise do th standard                                                    
               z.JournalSource,
                                            --z.[Description]+ '-'+ CASE WHEN z.SourceSystem ='DRAGON' THEN 'IVOS'  else   z.SourceSystem END AS Description ,  
               z.[Description],
               CASE
                   WHEN s.L01 IN ( 'DCI', 'DCS', 'DPR' )
                        AND s.TransactionICP = 0.70 THEN
                       'USC'
                   ELSE
                       s.MBU 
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
                                   s.PolicySource  in ( 'DRAGON', 'IVOS' )
                                   AND
                                   (
                                       s.L01 IN ( 'USL' )
                                       AND s.TransactionICP = 0.63
                                   )
                               )
                               OR
                               (
                                   s.PolicySource  in ( 'DRAGON', 'IVOS' )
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
               ISNULL(L06, '') L06,
               ISNULL(L07, '') L07,
               ISNULL(L08, '') L08,
               ISNULL(L09, '') L09,
                                            --ISNULL(L10,'') L10,
               CASE
                   WHEN s.L01 IN ( 'DCI', 'DCS', 'DPR' ) THEN
                       LEFT(ISNULL(L10, ''), 3)
                   ELSE
                       ISNULL(L10, '')
               END AS L10,
               CASE
                   WHEN z.SourceSystem = 'DRAGON' THEN
                       'IVOS'
                   ELSE
                       z.SourceSystem
               END AS GeneralDesc,
               '' GD9,
               GD1
        FROM IBNR.dbo.ALAE_Monthly_SunGL_Staging s
            INNER JOIN AT.AccountingTreatmentControl c -- Account Codes
                ON c.AccountingTreatmentID = 900203 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as this isn't using SubLedger
            INNER JOIN AT.AccountingTreatmentCustomizations z -- Journal Entry Customizations
                ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
                   AND s.MBU = z.LegalEntity -- Match on the source transactions Legal Entity
                   AND s.PolicySource  = z.SourceSystem
        WHERE Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
              AND s.GROSS_ALAE_AMT <> 0
              AND s.L01 NOT IN ( 'AHK', 'BDA' )
			  union all 
			select 
			c.AccountingTreatmentID,     -- This is the ICP AccountTreatmentID, not the source
               s.Period,
               c.AccountCode,
               z.TransactionReference,
               CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate,
               ((CONVERT(DECIMAL(15, 3), s.GROSS_ALAE_AMT)) * s.TransactionICP) * c.Multiplier AS Amount,
               CASE
                   WHEN (s.GROSS_ALAE_AMT) > 0 THEN
                       c.CreditDebit
                   ELSE
                       c.ContraCreditDebit
               END AS CreditDebit,
               'USD' AS ConversionCode,     -- IBNR Is alwasy in USD, hard code
               '1.0' AS ConversionRate,     -- INBR Is always in USD, hard code
               ((CONVERT(DECIMAL(15, 3), s.GROSS_ALAE_AMT)) * s.TransactionICP) * c.Multiplier AS OtherAmount,
               CASE
                   WHEN SUBSTRING(s.Period, 5, 3) = '012' THEN
                       z.JournalTypeYE
                   ELSE
                       z.JournalType
               END AS JournalType,          -- Otherwise do th standard                                                    
               z.JournalSource ,
                                            --z.[Description]+ '-'+ CASE WHEN z.SourceSystem ='DRAGON' THEN 'IVOS'  else   z.SourceSystem END AS Description ,  
               z.[Description]  ,
               CASE
                   WHEN s.L01 IN ( 'DCI', 'DCS', 'DPR' )
                        AND s.TransactionICP = 0.70 THEN
                       'USC'
                   ELSE
                       s.MBU collate SQL_Latin1_General_CP1_CI_AS
               end  AS LegalEntity,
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
                       c.LegalEntity collate SQL_Latin1_General_CP1_CI_AS
               END  as L01,
				--'' as L01,
               ISNULL(L02, '') collate SQL_Latin1_General_CP1_CI_AS L02,
               ISNULL(L03, '') collate SQL_Latin1_General_CP1_CI_AS L03,
               ISNULL(L04, '') collate SQL_Latin1_General_CP1_CI_AS L04,
               ISNULL(L05, '') collate SQL_Latin1_General_CP1_CI_AS L05,
               ISNULL(L06, '') collate SQL_Latin1_General_CP1_CI_AS L06,
               ISNULL(L07, '') collate SQL_Latin1_General_CP1_CI_AS L07,
               ISNULL(L08, '') collate SQL_Latin1_General_CP1_CI_AS L08,
               ISNULL(L09, '') collate SQL_Latin1_General_CP1_CI_AS L09,
               CASE
                   WHEN s.L01 in ( 'DCI', 'DCS', 'DPR' ) THEN
                       LEFT(ISNULL(L10 , ''), 3)
                   ELSE
                       ISNULL(L10 , '')
               END collate SQL_Latin1_General_CP1_CI_AS as L10,
               CASE
                   WHEN z.SourceSystem = 'DRAGON' THEN
                       'IVOS'
                   ELSE
                       z.SourceSystem
               END AS GeneralDesc,
               '' GD9,
               GD1 collate SQL_Latin1_General_CP1_CI_AS GD1
        FROM IBNR.dbo.ALAE_Monthly_SunGL_Staging_RI s
            INNER JOIN AT.AccountingTreatmentControl c -- Account Codes
                ON c.AccountingTreatmentID = 900203 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as this isn't using SubLedger
            INNER JOIN AT.AccountingTreatmentCustomizations z -- Journal Entry Customizations
                ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
                   AND s.MBU collate SQL_Latin1_General_CP1_CI_AS  = z.LegalEntity  -- Match on the source transactions Legal Entity
                   AND s.PolicySource collate SQL_Latin1_General_CP1_CI_AS  = z.SourceSystem 
        WHERE Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
              AND s.GROSS_ALAE_AMT <> 0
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
               ((CONVERT(DECIMAL(15, 3), s.CEDED_ALAE_AMT)) * s.TransactionICP) * c.Multiplier AS Amount,
               CASE
                   WHEN (s.CEDED_ALAE_AMT) > 0 THEN
                       c.CreditDebit
                   ELSE
                       c.ContraCreditDebit
               END AS CreditDebit,
               'USD' AS ConversionCode,     -- IBNR Is alwasy in USD, hard code
               '1.0' AS ConversionRate,     -- INBR Is always in USD, hard code
               ((CONVERT(DECIMAL(15, 3), s.CEDED_ALAE_AMT)) * s.TransactionICP) * c.Multiplier AS OtherAmount,
               CASE
                   WHEN SUBSTRING(s.Period, 5, 3) = '012' THEN
                       z.JournalTypeYE
                   ELSE
                       z.JournalType
               END AS JournalType,          -- Otherwise do th standard                                                    
               z.JournalSource,
                                            --z.[Description]+ '-'+ CASE WHEN z.SourceSystem ='DRAGON' THEN 'IVOS'  else   z.SourceSystem END AS Description ,  
               z.[Description],
               CASE
                   WHEN s.L01 IN ( 'DCI', 'DCS', 'DPR' )
                        AND s.TransactionICP = 0.70 THEN
                       'USC'
                   ELSE
                       s.MBU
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
               ISNULL(L06, '') L06,
               ISNULL(L07, '') L07,
               ISNULL(L08, '') L08,
               ISNULL(L09, '') L09,
                                            --ISNULL(L10,'') L10,
               CASE
                   WHEN s.L01 IN ( 'DCI', 'DCS', 'DPR' ) THEN
                       LEFT(ISNULL(L10, ''), 3)
                   ELSE
                       ISNULL(L10, '')
               END AS L10,
               CASE
                   WHEN z.SourceSystem = 'DRAGON' THEN
                       'IVOS'
                   ELSE
                       z.SourceSystem
               END AS GeneralDesc,
               '' AS GD9,
               GD1
        FROM IBNR.dbo.ALAE_Monthly_SunGL_Staging s
            INNER JOIN AT.AccountingTreatmentControl c -- Account Codes
                ON c.AccountingTreatmentID = 900204 -- Hard coding to ICP Treatments for IBNR. Can't use self-ref table as thi isn't using SubLedger
            INNER JOIN AT.AccountingTreatmentCustomizations z -- Journal Entry Customizations
                ON c.AccountingTreatmentID = z.AccountingTreatmentID -- Match on ICP Treatment's IDs
                   AND s.MBU = z.LegalEntity -- Match on the source transactions Legal Entity
                   AND s.PolicySource = z.SourceSystem
        WHERE Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
              AND s.CEDED_ALAE_AMT <> 0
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
    HAVING SUM(Amount) <> 0;



    SET @v_rows_processed = ROWCOUNT_BIG();
    SET @v_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @v_max_event_id = ISNULL(@v_last_processed_event_id, @v_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/

    exec ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @v_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @v_error,
                                       @ps_comment = null,
                                       @pn_max_processed_event_id = @v_max_event_id;

    commit transaction;
end try
begin catch

    if @@trancount > 0
    begin
        rollback transaction;
    end;

    set @vdt_process_end_datetime = current_timestamp;

    set @vs_user_message
        = 'Error: Loading destination_table_name between ' + cast(@v_last_processed_event_id + 1 as varchar) + ' and '
          + cast(@v_max_event_id as varchar) + '.';

    /*Update etl_controller:*/

    exec ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @v_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @v_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @v_max_event_id,
                                       @ps_parameter = 'Monthly IBNR ALAE ICP';

    /*Log error in error_log table */

    exec ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/

    set @vs_user_message = error_message();
    set @v_error_severity = error_severity();
    set @v_error_state = error_state();

    raiserror(@vs_user_message, @v_error_severity, @v_error_state);

end catch;



