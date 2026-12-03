-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_IBNR_Quarterly_Direct


CREATE PROCEDURE [AT].[usp_getat_IBNR_Quarterly_Direct] 



as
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
		--SELECT GETDATE()
SET @v_error = 0;
SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);

SET @v_rows_processed = 0;
SET @v_process_start_datetime = CURRENT_TIMESTAMP;

SELECT @v_data_datetime = data_datetime,
       @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
       @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
FROM ETL.dbo.etl_controller
WHERE process_name = @v_process_name;

begin try
    BEGIN TRANSACTION;

    INSERT INTO AT.SubLedger_Details
    (
        AccountingTreatmentID,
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
        Policy_Number,
        -- PaymentMethod ,
        ICPPercentage,
        CommissionICPPercent,
        FETICPPercent,
        ReportingAmount_3,
        ReportingAmount_4,
        GeneralDesc,
        AUDIT_NBR,
        AT_RECON_ID,
        GD9,
        GD8
    )
    SELECT AccountingTreatmentID,
           Period,
           AccountCode,
           TransactionDate,
           SUM(sub.Amount) AS Amount,
           CASE
               WHEN SUM(sub.Amount) > 0 THEN
                   'D'
               WHEN SUM(sub.Amount) = 0 THEN
                   CASE
                       WHEN SUM(sub.OtherAmount) > 0 THEN
                           'D'
                       WHEN SUM(sub.OtherAmount) = 0 THEN
                           CASE
                               WHEN SUM(ReportingAmount_3) > 0 THEN
                                   'D'
                               WHEN SUM(ISNULL(ReportingAmount_3, 0)) = 0 THEN
                                   CASE
                                       WHEN SUM(ISNULL(ReportingAmount_4, 0)) > 0 THEN
                                           'D'
                                       ELSE
                                           'C'
                                   END
                               ELSE
                                   'C'
                           END
                       ELSE
                           'C'
                   END
               ELSE
                   'C'
           END AS DebitCredit,
           ConversionCode AS ConversionCode,
           NULL AS ConversionRate,
           SUM(sub.OtherAmount) AS OtherAmount,
           JournalType,
           JournalSource,
           TransactionReference,
           [Description],
           LegalEntity,
           sub.L01,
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
           sub.DateAdded,
           SourceSystem,
           sub.PLCY_NBR,
           sub.TRANSACTIONICP,
           sub.CommissionICP,
           sub.FetICP,
           SUM(ISNULL(sub.ReportingAmount_3, 0)) AS ReportingAmount_3,
           SUM(ISNULL(sub.ReportingAmount_4, 0)) AS ReportingAmount_4,
           GeneralDesc,
           sub.AUDIT_NBR,
           CAST(sub.AccountingTreatmentID AS VARCHAR(26)) + '_'
           + CAST(DENSE_RANK() OVER (ORDER BY AccountingTreatmentID,
                                              Period,
                                              TransactionReference,
                                              TransactionDate,
                                              ConversionCode,
                                              ConversionRate,
                                              JournalType,
                                              JournalSource,
                                              [Description],
                                              LegalEntity,
                                              SubjectToPooling,
                                              SubjectToICP,
                                              SourceSystem,
                                              sub.L01,
                                              L02,
                                              L03,
                                              L04,
                                              L05,
                                              L06,
                                              L07,
                                              L08,
                                              L09,
                                              L10,
                                              GeneralDesc,
                                              sub.GD9,
                                              sub.GD8,
                                              sub.DateAdded,
                                              sub.TRANSACTIONICP,
                                              sub.CommissionICP,
                                              sub.FetICP,
                                              SubjectToICPAssumption,
                                              sub.DebitCredit
                                    ) AS VARCHAR(25)) + '_' + sub.LegalEntity + '_' + RIGHT(sub.Period, 2) AT_RECON_ID,
           sub.GD9,
           GD8
    FROM
    (
        SELECT AM.AccountingTreatmentID,
               CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
               + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10)) AS Period,
               AM.AccountCode,
               CONVERT(VARCHAR(8), @Period, 112) AS TransactionDate,
               (ROUND(ibnr.GrossIBNRChange_Total * AM.Multiplier, 2)) AS Amount,
               AM.CreditDebit AS DebitCredit,
               AM.ContraCreditDebit AS ContraCreditDebit,
               NULL AS ConversionRate,
               CONVERT(VARCHAR(5), UPPER(ibnr.OrigCurCode)) AS ConversionCode,
               (ROUND(ibnr.GrossIBNRChange_Total_OrigCur * AM.Multiplier, 2)) AS OtherAmount,
               CASE
                   WHEN DATEPART(MM, @Period) = 12 THEN
                       AM.JournalTypeYE
                   ELSE
                       AM.JournalType
               END AS JournalType,
               AM.JournalSource,
					 Case when IBNR.L01 in ('DPR','DCI','DCS') and AM.AccountCode='20301'   then '20125'   
					       when IBNR.L01 in ('DPR','DCI','DCS') and AM.AccountCode='50901'   then '50125'                    
							Else   AM.TransactionReference  collate Latin1_General_CI_AI
					  End as TransactionReference,  
					 Case when IBNR.L01 in ('DPR','DCI','DCS')    then   ibnr.Description                   
							Else AM.[Description] collate Latin1_General_CI_AI
					 End as [Description] ,
               ibnr.MBU AS LegalEntity,
               ISNULL(L01, '') AS L01,
               ISNULL(L02, '') AS L02,
               ISNULL(L03, '') AS L03,
               ISNULL(L04, '') AS L04,
               ISNULL(L05, '') AS L05,
               ISNULL(L06, '') AS L06,
               ISNULL(L07, '') AS L07,
               ISNULL(L08, '') AS L08,
               ISNULL(L09, '') AS L09,
               ISNULL(L10, '') AS L10,
               CASE WHEN ibnr.L01 = 'USL'  and ibnr.PolicyYear < 2010 and ibnr.PolicySource ='DRAGON'
							THEN 1 
							ELSE  0
						END	 as SubjectToPooling,
               0 AS SubjectToICP,
               0 AS SubjectToICPAssumption,
               GETDATE() AS DateAdded,
               AM.PolicySource AS SourceSystem,
               '' AS PLCY_NBR,
               0 AS TRANSACTIONICP,
               0 AS CommissionICP,
               0 AS FetICP,
               CASE WHEN ibnr.MBU IN ('LYC') THEN 
                 (ROUND(ibnr.GrossIBNRChange_Total_Rpt1 * AM.Multiplier, 2)) 
			   WHEN ibnr.MBU IN ('ASC','AHC','APC','AUC') --AND IBNR.L02 IN ('GLA','GLD') 
			   THEN 
			      (ROUND(ibnr.GrossIBNRChange_Total_Rpt1 * AM.Multiplier, 2)) 
			   ELSE 0 END   AS ReportingAmount_3,

			   CASE WHEN ibnr.MBU IN ('LYC') THEN 
                 (ROUND(ibnr.GrossIBNRChange_Total_Rpt2 * AM.Multiplier, 2)) 
			   WHEN ibnr.MBU IN ('ASC','AHC','APC','AUC') --AND IBNR.L02 IN ('GLA','GLD') --TO FILTER OUT aww --Rochamberlain: Removed filter on L02 to include aww
			   THEN 
			      (ROUND(ibnr.GrossIBNRChange_Total_Rpt2 * AM.Multiplier, 2)) 
			   ELSE 0 END   AS ReportingAmount_4,			  
               ibnr.GD1 AS GeneralDesc,
               0 AS AUDIT_NBR,
               ISNULL(GD8, '') AS GD8,
               NULL AS GD9
        FROM
        (
            SELECT Period,
                   PolicySource,
                   s.MBU AS LegalEntity,
                   LegalEntity AS SourceLegalEntity,
                   FinProdGroup AS Description,
                   AccidentYear,
                   AssumedDirectFlag,
                   StateCode,
                   TransactionASLOB,
                   GrossIBNRChange_Total,
                   GrossIBNRChange_Total_OrigCur,
                   OrigCurCode,
                   PolicyYear,
                   s.MBU,
                   ISNULL(L01, '') L01,
                   ISNULL(L02, '') L02,
                   ISNULL(L03, '') L03,
                   ISNULL(L04, '') L04,
                   ISNULL(L05, '') L05,
                   ISNULL(L06, '') L06,
                   ISNULL(L07, '') L07,
                   ISNULL(L08, '') L08,
                   ISNULL(L09, '') L09,
                   ISNULL(L10, '') L10,
                   ISNULL(GD1, '') GD1,
                   ISNULL(GD8, '') GD8,
				   GrossIBNRChange_Total_Rpt1,
				   GrossIBNRChange_Total_Rpt2
            FROM IBNR.dbo.IBNR_Quarterly_SunGL_Staging s
            WHERE 
                   Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                               + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
                  AND
                  (
                      GrossIBNRChange_Total <> 0
                      OR GrossIBNRChange_Total_OrigCur <> 0
					  OR GrossIBNRChange_Total_Rpt1 <> 0
                  )
        ) ibnr
            INNER JOIN AT.UTF_Get_AT_Meta_AllSources(900037) AM 
                ON AM.LegalEntity COLLATE Latin1_General_CI_AI = ibnr.MBU AND
				 AM.PolicySource COLLATE Latin1_General_CI_AI = ibnr.PolicySource
				 WHERE AM.JournalSource IN ('IBQGR','PROIQ')

    ) AS sub
    GROUP BY AccountingTreatmentID,
             Period,
             AccountCode,
             TransactionReference,
             TransactionDate,
             DebitCredit,
             ConversionCode,
             ConversionRate,
             JournalType,
             JournalSource,
             [Description],
             LegalEntity,
             SubjectToPooling,
             SubjectToICP,
             SourceSystem,
             sub.L01,
             L02,
             L03,
             L04,
             L05,
             L06,
             L07,
             L08,
             L09,
             L10,
             GeneralDesc,
             sub.GD9,
             sub.AUDIT_NBR,
             sub.PLCY_NBR,
             sub.TRANSACTIONICP,
             sub.CommissionICP,
             sub.FetICP,
             sub.ContraCreditDebit,
             SubjectToICPAssumption,
             sub.DateAdded,
             sub.GD8
	UNION ALL 
	 SELECT AccountingTreatmentID,
           Period,
           AccountCode,
           TransactionDate,
           SUM(sub.Amount) AS Amount,
           CASE
               WHEN SUM(sub.Amount) > 0 THEN
                   'D'
               WHEN SUM(sub.Amount) = 0 THEN
                   CASE
                       WHEN SUM(sub.OtherAmount) > 0 THEN
                           'D'
                       WHEN SUM(sub.OtherAmount) = 0 THEN
                           CASE
                               WHEN SUM(ReportingAmount_3) > 0 THEN
                                   'D'
                               WHEN SUM(ISNULL(ReportingAmount_3, 0)) = 0 THEN
                                   CASE
                                       WHEN SUM(ISNULL(ReportingAmount_4, 0)) > 0 THEN
                                           'D'
                                       ELSE
                                           'C'
                                   END
                               ELSE
                                   'C'
                           END
                       ELSE
                           'C'
                   END
               ELSE
                   'C'
           END AS DebitCredit,
           ConversionCode AS ConversionCode,
           NULL AS ConversionRate,
           SUM(sub.OtherAmount) AS OtherAmount,
           JournalType,
           JournalSource,
           TransactionReference,
           [Description],
           LegalEntity,
           sub.L01,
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
           sub.DateAdded,
           SourceSystem,
           sub.PLCY_NBR,
           sub.TRANSACTIONICP,
           sub.CommissionICP,
           sub.FetICP,
           SUM(ISNULL(sub.ReportingAmount_3, 0)) AS ReportingAmount_3,
           SUM(ISNULL(sub.ReportingAmount_4, 0)) AS ReportingAmount_4,
           GeneralDesc,
           sub.AUDIT_NBR,
           CAST(sub.AccountingTreatmentID AS VARCHAR(26)) + '_'
           + CAST(DENSE_RANK() OVER (ORDER BY AccountingTreatmentID,
                                              Period,
                                              TransactionReference,
                                              TransactionDate,
                                              ConversionCode,
                                              ConversionRate,
                                              JournalType,
                                              JournalSource,
                                              [Description],
                                              LegalEntity,
                                              SubjectToPooling,
                                              SubjectToICP,
                                              SourceSystem,
                                              sub.L01,
                                              L02,
                                              L03,
                                              L04,
                                              L05,
                                              L06,
                                              L07,
                                              L08,
                                              L09,
                                              L10,
                                              GeneralDesc,
                                              sub.GD9,
                                              sub.GD8,
                                              sub.DateAdded,
                                              sub.TRANSACTIONICP,
                                              sub.CommissionICP,
                                              sub.FetICP,
                                              SubjectToICPAssumption,
                                              sub.DebitCredit
                                    ) AS VARCHAR(25)) + '_' + sub.LegalEntity + '_' + RIGHT(sub.Period, 2) AT_RECON_ID,
           sub.GD9,
           GD8
    FROM
    (
        SELECT AM.AccountingTreatmentID,
               CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
               + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10)) AS Period,
               AM.AccountCode,
               CONVERT(VARCHAR(8), @Period, 112) AS TransactionDate,
               (ROUND(ibnr.CededIBNRChange_Total * AM.Multiplier, 2)) AS Amount,
               AM.CreditDebit AS DebitCredit,
               AM.ContraCreditDebit AS ContraCreditDebit,
               NULL AS ConversionRate,
               CONVERT(VARCHAR(5), UPPER(ibnr.OrigCurCode)) AS ConversionCode,
               (ROUND(ibnr.CededIBNRChange_Total_OrigCur * AM.Multiplier, 2)) AS OtherAmount,
               CASE
                   WHEN DATEPART(MM, @Period) = 12 THEN
                       AM.JournalTypeYE
                   ELSE
                       AM.JournalType
               END AS JournalType,
               AM.JournalSource,
               AM.TransactionReference,
               AM.[Description],
               ibnr.MBU AS LegalEntity,
               ISNULL(L01, '') AS L01,
               ISNULL(L02, '') AS L02,
               ISNULL(L03, '') AS L03,
               ISNULL(L04, '') AS L04,
               ISNULL(L05, '') AS L05,
               ISNULL(L06, '') AS L06,
               ISNULL(L07, '') AS L07,
               ISNULL(L08, '') AS L08,
               ISNULL(L09, '') AS L09,
               ISNULL(L10, '') AS L10,
               CASE WHEN ibnr.L01 = 'USL'  and ibnr.PolicyYear < 2010 and ibnr.PolicySource ='DRAGON'
							THEN 1 
							ELSE  0
						END	 as SubjectToPooling,
               0 AS SubjectToICP,
               0 AS SubjectToICPAssumption,
               GETDATE() AS DateAdded,
               AM.PolicySource AS SourceSystem,
               '' AS PLCY_NBR,
               0 AS TRANSACTIONICP,
               0 AS CommissionICP,
               0 AS FetICP,
               CASE WHEN ibnr.MBU IN ('LYC')   THEN 
                 (ROUND(ibnr.CededIBNRChange_Total_Rpt1  * AM.Multiplier, 2))
			   WHEN ibnr.MBU IN ('ASC','AHC','APC','AUC') --AND IBNR.L02 IN ('GLA','GLD') 
			   THEN 
			    (ROUND(ibnr.CededIBNRChange_Total_Rpt1  * AM.Multiplier, 2))
			   ELSE 0 END   AS ReportingAmount_3,

			    CASE WHEN ibnr.MBU IN ('LYC')   THEN 
                 (ROUND(ibnr.CededIBNRChange_Total_Rpt2  * AM.Multiplier, 2))
			   WHEN ibnr.MBU IN ('ASC','AHC','APC','AUC') --AND IBNR.L02 IN ('GLA','GLD') 
			   THEN 
			    (ROUND(ibnr.CededIBNRChange_Total_Rpt2  * AM.Multiplier, 2))
			   ELSE 0 END   AS ReportingAmount_4,			
               ibnr.GD1 AS GeneralDesc,
               0 AS AUDIT_NBR,
               ISNULL(GD8, '') AS GD8,
               NULL AS GD9
        FROM
        (
            SELECT Period,
                   PolicySource,
                   s.MBU AS LegalEntity,
                   LegalEntity AS SourceLegalEntity,
                   FinProdGroup AS Description,
                   AccidentYear,
                   AssumedDirectFlag,
                   StateCode,
                   TransactionASLOB,
                   CededIBNRChange_Total,
                   CededIBNRChange_Total_OrigCur,
                   OrigCurCode,
                   PolicyYear,
                   s.MBU,
                   ISNULL(L01, '') L01,
                   ISNULL(L02, '') L02,
                   ISNULL(L03, '') L03,
                   ISNULL(L04, '') L04,
                   ISNULL(L05, '') L05,
                   ISNULL(L06, '') L06,
                   ISNULL(L07, '') L07,
                   ISNULL(L08, '') L08,
                   ISNULL(L09, '') L09,
                   ISNULL(L10, '') L10,
                   ISNULL(GD1, '') GD1,
                   ISNULL(GD8, '') GD8,
				   CededIBNRChange_Total_Rpt1,
				   CededIBNRChange_Total_Rpt2
            FROM IBNR.dbo.IBNR_Quarterly_SunGL_Staging s
            WHERE 
                   Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                               + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
                  AND
                  (
                      CededIBNRChange_Total <> 0
                      OR CededIBNRChange_Total_OrigCur <> 0
					  OR CededIBNRChange_Total_Rpt1 <> 0
                  )
        ) ibnr
            INNER JOIN AT.UTF_Get_AT_Meta_AllSources(900039) AM -- SJ 20 Oct 2020 [AT].[UTF_Get_AT_Meta]
-- SELECT AccountingTreatmentID, PolicySource, COUNT(*) FROM AT.UTF_Get_AT_Meta_AllSources(900037) GROUP BY AccountingTreatmentID, PolicySource
                ON AM.LegalEntity COLLATE Latin1_General_CI_AI = ibnr.MBU AND
				 AM.PolicySource COLLATE Latin1_General_CI_AI = ibnr.PolicySource
				 WHERE AM.JournalSource IN ('IBQGR','PROIQ')
    ) AS sub
    GROUP BY AccountingTreatmentID,
             Period,
             AccountCode,
             TransactionReference,
             TransactionDate,
             DebitCredit,
             ConversionCode,
             ConversionRate,
             JournalType,
             JournalSource,
             [Description],
             LegalEntity,
             SubjectToPooling,
             SubjectToICP,
             SourceSystem,
             sub.L01,
             L02,
             L03,
             L04,
             L05,
             L06,
             L07,
             L08,
             L09,
             L10,
             GeneralDesc,
             sub.GD9,
             sub.AUDIT_NBR,
             sub.PLCY_NBR,
             sub.TRANSACTIONICP,
             sub.CommissionICP,
             sub.FetICP,
             sub.ContraCreditDebit,
             SubjectToICPAssumption,
             sub.DateAdded,
			 sub.GD8;
    SET @v_rows_processed = ROWCOUNT_BIG();
    set @v_last_processed_audit_key = scope_identity();
    set @v_max_audit_key = isnull(@v_last_processed_audit_key, @v_max_audit_key);

    set @v_process_end_datetime = current_timestamp;

    exec ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                                       @pn_rows_processed = @v_rows_processed,
                                       @pn_max_external_event_id = @v_max_external_event_id,
                                       @pdt_data_datetime = @v_data_datetime,
                                       @pdt_process_start_datetime = @v_process_start_datetime,
                                       @pdt_process_end_datetime = @v_process_end_datetime,
                                       @pn_error_number = @v_error,
                                       @ps_comment = null,
                                       @pn_max_processed_event_id = @v_max_audit_key,
                                       @ps_parameter = 'IBNR Quarterly Direct';

    commit transaction;
end try
begin catch
    if @@trancount > 0
        rollback transaction;

    set @v_process_end_datetime = current_timestamp;
    set @v_error = error_number();
    set @v_error_severity = error_severity();
    set @v_error_state = error_state();

    set @v_user_message
        = 'Error: Loading ' + @v_process_name + ' data between event range ' + isnull(cast(@v_from as varchar), 'NULL')
          + ' and ' + isnull(cast(@v_to as varchar), 'NULL') + ' .';

    exec ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                                       @pn_rows_processed = @v_rows_processed,
                                       @pdt_process_start_datetime = @v_process_start_datetime,
                                       @pdt_data_datetime = @v_data_datetime,
                                       @pdt_process_end_datetime = @v_process_end_datetime,
                                       @pn_error_number = @v_error,
                                       @ps_comment = @v_user_message,
                                       @pn_max_processed_event_id = @v_max_audit_key,
                                       @ps_parameter = 'IBNR Quarterly Direct';
    exec ETL.dbo.insert_error_log @process_name = @v_process_name,
                                  @user_message = @v_user_message,
                                  @status = 0,
                                  @remedy = 'Contact DB-DW';
    set @v_user_message = @v_user_message + error_message();
    raiserror(@v_user_message, @v_error_severity, @v_error_state);

end catch;

