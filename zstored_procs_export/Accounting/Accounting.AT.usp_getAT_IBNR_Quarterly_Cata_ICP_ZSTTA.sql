-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getAT_IBNR_Quarterly_Cata_ICP_ZSTTA






CREATE    PROCEDURE [AT].[usp_getAT_IBNR_Quarterly_Cata_ICP_ZSTTA]
AS
SET NOCOUNT ON;
SET XACT_ABORT ON;


----------------------------------------------------------------------------
-- Author: 			P Modem
-- Date: 		11/27/2020 
-- Description: 	[usp_getAT_IBNR_Quarterly_Cata_ICP_ZSTTA] to load the IBNR Direct data in to Subledger staging table 
--					AT_ID 900263 	----                  Currently this is only for USC/UDN for Dragon
--Branch : feature/MEI-248-JF-Integrate-IBNR-AT	
-- ICCIQ Desc, Transref update
----------------------------------------------------------------------------'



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
    DECLARE @AccountingTreatmentID INT = 900263;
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
		SubjectToICP,
		SubjectToICPAssumption,
        SubjectToPooling,
        DueDate,
        SourceSystem,
        [ReportingAmount_3],
        [ReportingAmount_4],
        GeneralDesc,
        GD9,
		AUDIT_NBR,
		AT_RECON_ID
    )
    SELECT
        --src.PoolingAccountingTreatmentID,
        @AccountingTreatmentID AS AccountingTreatmentID,
        s.Period,
        b.AccountCode,
		 Case when L_01 in ('DCI', 'DCS', 'DPR') THEN
							CASE WHEN b.AccountCode =  '17402' THEN '20334'
								WHEN b.AccountCode =  '17454' THEN '21324'
								WHEN b.AccountCode =  '57854' THEN '51324'
								WHEN b.AccountCode =  '57803' THEN '50334'
							END
							Else  'IBNR'
					  End as TransactionReference,
--        s.TransactionReference,
        s.TransactionDate,
                               --SUM(s.Amount * cont.Multiplier),
        SUM(ROUND(CAST(s.Amount AS DECIMAL(15, 3)) * b.Multiplier, 2)*.34) AS Amount,
        CASE
            WHEN SUM(s.Amount) > 0 THEN
               b.ContraCreditDebit  
            ELSE
                b.CreditDebit
        END AS CreditDebit,
        s.ConversionCode,
        s.ConversionRate,
        SUM(ROUND(CAST(OtherAmount AS DECIMAL(15, 3)) * b.Multiplier, 2)*.34) AS OtherAmount,
        CASE
            WHEN RIGHT(s.Period, 3) = '012' THEN
                b.JournalTypeYE
            ELSE
                b.JournalType
        END JournalType,
        b.JournalSource,
        s.[Description],
        b.LegalEntity,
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
		0 SubjectToICP,
		0 as SubjectToICPAssumption,
        0 AS SubjectToPooling, -- Because this is pooling, we hard code to 0, can't ever be subject to
        s.DueDate,
        B.PolicySource,
        SUM(ROUND(CAST(ISNULL(s.ReportingAmount_3, 0) AS DECIMAL(15, 3)) * B.Multiplier, 2)) AS reportingamount_3,
        SUM(ROUND(CAST(ISNULL(s.ReportingAmount_4, 0) AS DECIMAL(15, 3)) * B.Multiplier, 2)) AS reportingamount_4,
        s.GeneralDesc,
        s.GD9,
		'9999' AUDIT_NBR,
		'9999' AT_RECON_ID
    FROM [AT].[SubLedger_Details] s -- Holds our source data
				JOIN (SELECT DISTINCT
						acct.AccountingTreatmentID,
						cont.AccountCode,
						cont.SunGardAccountCode, 
						cont.CreditDebit, 
						cont.ContraCreditDebit, 
						cont.Multiplier,
						Substring(cust.LegalEntity,1,15) as LegalEntity, 
						upper(cust.SourceSystem) PolicySource, 
						cust.JournalType, 
						cust.JournalSource,
						cust.JournalTypeYE,
						Description,
						TransactionReference 
					FROM at.AccountingTreatmentCustomizations cust    with(nolock)                        
						INNER JOIN at.AccountingTreatment acct with(nolock)                                                     
								ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
						INNER JOIN at.AccountingTreatmentControl cont with(nolock)                                       
								ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
					WHERE acct.SubjectArea = 'IBNR'
					AND cont.Active = 1 
					AND acct.AccountingTreatmentID=900263
					AND cont.LegalEntity = 'CATA'
					AND cust.LegalEntity = 'UDN') b ON 
					b.AccountingTreatmentID = @AccountingTreatmentID

    WHERE Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                   + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
        			AND L_01 IN ('DCI','DCS','DPR')
			AND LEFT(s.AccountCode,1) IN ('5') 
			AND SourceSystem  in ( 'DRAGON' , 'IVOS')         
			--And s.JournalSource = 'ICCIB'
			And s.AccountingTreatmentID = 900103


    GROUP BY s.AccountingTreatmentID,
             s.Period,
             b.AccountCode,
             s.TransactionReference,
             s.TransactionDate,
             b.CreditDebit,
             b.ContraCreditDebit,
             s.ConversionCode,
             s.ConversionRate,
             b.JournalType,
             b.JournalTypeYE,
             b.JournalSource,
             s.[Description],
             s.LegalEntity,
             b.LegalEntity,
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
             s.DueDate,
             b.PolicySource,
             s.GeneralDesc,
             s.GD9
 
UNION ALL 
      SELECT
        --src.PoolingAccountingTreatmentID,
        @AccountingTreatmentID AS AccountingTreatmentID,
        s.Period,
        b.AccountCode,
        s.TransactionReference,
        s.TransactionDate,
                               --SUM(s.Amount * cont.Multiplier),
        SUM(ROUND(CAST(s.Amount AS DECIMAL(15, 3)) * b.Multiplier, 2) *.34) AS Amount,
        CASE
            WHEN SUM(s.Amount) > 0 THEN
                 b.ContraCreditDebit
            ELSE
               b.CreditDebit
        END AS CreditDebit,
        s.ConversionCode,
        s.ConversionRate,
        SUM(ROUND(CAST(OtherAmount AS DECIMAL(15, 3)) * b.Multiplier, 2) *.34) AS OtherAmount,
        CASE
            WHEN RIGHT(s.Period, 3) = '012' THEN
                b.JournalTypeYE
            ELSE
                b.JournalType
        END JournalType,
        b.JournalSource,
        s.[Description],
        'USC',
        'USP',
        L_02,
        L_03,
        L_04,
        L_05,
        L_06,
        L_07,
        L_08,
        L_09,
        L_10,
		0 SubjectToICP,
		0 as SubjectToICPAssumption,
        0 AS SubjectToPooling, -- Because this is pooling, we hard code to 0, can't ever be subject to
        s.DueDate,
        B.PolicySource,
        SUM(ROUND(CAST(ISNULL(s.ReportingAmount_3, 0) AS DECIMAL(15, 3)) * B.Multiplier, 2) ) AS reportingamount_3,
        SUM(ROUND(CAST(ISNULL(s.ReportingAmount_4, 0) AS DECIMAL(15, 3)) * B.Multiplier, 2) ) AS reportingamount_4,
        s.GeneralDesc,
        s.GD9,
		'9999' AUDIT_NBR,
		'9999' AT_RECON_ID
    FROM [AT].[SubLedger_Details] s -- Holds our source data
				JOIN (SELECT DISTINCT
						acct.AccountingTreatmentID,
						cont.AccountCode,
						cont.SunGardAccountCode, 
						cont.CreditDebit, 
						cont.ContraCreditDebit, 
						cont.Multiplier,
						Substring(cust.LegalEntity,1,15) as LegalEntity, 
						upper(cust.SourceSystem) PolicySource, 
						cust.JournalType, 
						cust.JournalSource,
						cust.JournalTypeYE,
						Description,
						TransactionReference 
					FROM at.AccountingTreatmentCustomizations cust    with(nolock)                        
						INNER JOIN at.AccountingTreatment acct with(nolock)                                                     
								ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
						INNER JOIN at.AccountingTreatmentControl cont with(nolock)                                       
								ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
					WHERE acct.SubjectArea = 'IBNR'
					AND cont.Active = 1 
					AND acct.AccountingTreatmentID=900263
					AND cont.LegalEntity = 'DNA'
					AND cust.LegalEntity = 'UDN') b ON 
					b.AccountingTreatmentID = @AccountingTreatmentID

    WHERE Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                   + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
        			AND L_01 IN ('DCI','DCS','DPR')
			AND LEFT(s.AccountCode,1) IN ('5') 
			AND SourceSystem  in ( 'DRAGON' , 'IVOS')         
			--And s.JournalSource = 'ICCIB'
			And s.AccountingTreatmentID = 900103


    GROUP BY s.AccountingTreatmentID,
             s.Period,
             b.AccountCode,
             s.TransactionReference,
             s.TransactionDate,
             b.CreditDebit,
             b.ContraCreditDebit,
             s.ConversionCode,
             s.ConversionRate,
             b.JournalType,
             b.JournalTypeYE,
             b.JournalSource,
             s.[Description],
             s.LegalEntity,
             b.LegalEntity,
             b.LegalEntity,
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
             b.PolicySource,
             s.GeneralDesc,
             s.GD9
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
