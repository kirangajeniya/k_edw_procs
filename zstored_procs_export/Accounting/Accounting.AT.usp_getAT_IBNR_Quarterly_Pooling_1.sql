-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getAT_IBNR_Quarterly_Pooling_1


 
CREATE     PROCEDURE [AT].[usp_getAT_IBNR_Quarterly_Pooling_1]  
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

select @v_data_datetime = data_datetime
     , @v_from          = convert(varchar(19), data_datetime, 120)
     , @v_to            = convert(varchar(19), getdate(), 120)
from ETL.dbo.etl_controller
where process_name = @v_process_name;

BEGIN TRY
    begin transaction;

update a  set   SubjectToPooling = 1
from Accounting.at.Subledger_details a

   where period =  cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
		  and L_01 = 'UDV'

update a  set   SubjectToPooling = 1
from Accounting.at.Subledger a

   where period =  cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
		  and L_01 = 'UDV'
INSERT INTO AT.SubLedger_Details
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
    DueDate,
    SourceSystem,
    [ReportingAmount_3],
    [ReportingAmount_4],
    GeneralDesc,
    GD9,
    [SubjectToICP],
    [SubjectToICPAssumption],
    AUDIT_NBR,
    AT_RECON_ID
)


SELECT 
SRC.POOLINGACCOUNTINGTREATMENTID, 
    
S.PERIOD,     
CONT.ACCOUNTCODE,
S.TRANSACTIONREFERENCE,    
S.TRANSACTIONDATE,
SUM(ROUND(CAST(S.AMOUNT * (PoolingPercentage/100) AS DECIMAL(15,3)) * CONT.MULTIPLIER,2)) AS AMOUNT,      
CASE WHEN SUM(S.AMOUNT) > 0 THEN CONT.CREDITDEBIT ELSE CONT.CONTRACREDITDEBIT END AS CREDITDEBIT,
S.CONVERSIONCODE,    S.CONVERSIONRATE,
SUM(ROUND(CAST(OTHERAMOUNT  * (PoolingPercentage/100) AS DECIMAL(15,3)) * CONT.MULTIPLIER,2)) AS OTHERAMOUNT,    
CASE
WHEN RIGHT(S.PERIOD,2) = '12' THEN CUST.JOURNALTYPEYE 
ELSE CUST.JOURNALTYPE
END JOURNALTYPE,
CUST.JOURNALSOURCE,  
CUST.[DESCRIPTION],     
CUST.LEGALENTITY,
CONT.LEGALENTITY AS L_01, S.L_02, S.L_03, S.L_04,S.L_05,S.L_06,S.L_07,S.L_08,S.L_09,S.L_10,    
0 AS SUBJECTTOPOOLING, -- BECAUSE THIS IS POOLING, WE HARD CODE TO 0, CAN'T EVER BE SUBJECT TO
S.DUEDATE,
CUST.SOURCESYSTEM,
SUM(ROUND(CAST(ISNULL(S.REPORTINGAMOUNT_3,0) AS DECIMAL(15,3)) * CONT.MULTIPLIER ,2)) AS REPORTINGAMOUNT_3,
SUM(ROUND(CAST(ISNULL(S.REPORTINGAMOUNT_4,0) AS DECIMAL(15,3)) * CONT.MULTIPLIER ,2)) AS REPORTINGAMOUNT_4,
S.GENERALDESC,
S.GD9,
'0' AS SubjectToICP,
'0' AS SubjectToICPAssumption,
'999999' AS AUDIT_NBR,
'999999' AS AT_RECON_ID

FROM
at.AccountingTreatment SRC -- DEFINES OUR SOURCE DATA SELECTION
INNER JOIN
at.SubLedger_Details S -- HOLDS OUR SOURCE DATA
ON S.ACCOUNTINGTREATMENTID = SRC.ACCOUNTINGTREATMENTID -- LIMIT SUBLEDGER TO DATA THAT IS TO BE POOLED

LEFT JOIN
at.AccountingTreatmentControl CONT -- ACCOUNTS FOR OUR DESTINATION
ON CONT.ACCOUNTINGTREATMENTID = SRC.POOLINGACCOUNTINGTREATMENTID -- LOAD ACCOUNT DATA FOR THE POOLING ACCOUNTING TREATMENTS
AND CONT.LegalEntity in ('USL','USP')
INNER JOIN
at.AccountingTreatmentCustomizations CUST -- CUSTOMIZATIONS FOR OUR DESTINATION
ON CUST.ACCOUNTINGTREATMENTID = SRC.POOLINGACCOUNTINGTREATMENTID -- LOAD ACCOUNT CUSTOMOIZATIONS FOR THE POOLING ACCOUNTING TREATMENTS

--  AND CUST.LEGALENTITY = CONT.LEGALENTITY
JOIN admin.AT_PoolingLookup ap
ON S.[L_01]  = ap.[From_L01]  and [Category] = 'PREM'
and ap.Active=1
and S.TransactionDate between Convert(int,CONVERT(VARCHAR(10), [EntryDate], 112)) and  Convert(int,CONVERT(VARCHAR(10), [ExpireDate], 112))  	  


WHERE
PERIOD = cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
AND SRC.SUBJECTAREA = 'IBNR' -- THIS IS POOLING FOR IBNR
AND SRC.POOLINGACCOUNTINGTREATMENTID IS NOT NULL -- ONLY LOAD SUBLEDGER DATA TO BE POOLED
AND S.LEGALENTITY = 'USC' 
AND S.L_01 = 'USL'-- POOLING IS ONLY SUBJECT TO DSI DATA (WHICH IS DRAGON ONLY).MBU IS 'USC' AND L_01 IS 'USL'
AND S.SUBJECTTOPOOLING = 1 -- ONLY LOAD SOURCE DATA THAT IS ACTAULLY SUBJECT TO POOLING
AND LEFT(S.ACCOUNTCODE,1) = '5' -- ONLY LOAD ONE SIDE OF THE TRANSACTION (DON'T LOAD THE CONTRA ENTRY)
AND CONT.ACTIVE = 1  -- ADDED THIS TO NOT LOAD TREATMENTS WHICH ARE DISABLED IN ADMIN TABLES -- VB - 07/11
AND cust.Frequency =7 -- run only for Quarterly


GROUP BY
SRC.POOLINGACCOUNTINGTREATMENTID,
S.PERIOD,     
CONT.ACCOUNTCODE,
S.TRANSACTIONREFERENCE,    
S.TRANSACTIONDATE,
CONT.CREDITDEBIT,
CONT.CONTRACREDITDEBIT,
S.CONVERSIONCODE,
S.CONVERSIONRATE,
CUST.JOURNALTYPE,
CUST.JOURNALTYPEYE,
CUST.JOURNALSOURCE,  
CUST.[DESCRIPTION],     
S.LEGALENTITY,
CUST.LEGALENTITY,
CONT.LEGALENTITY, S.L_02, S.L_03, S.L_04,S.L_05,S.L_06,S.L_07,S.L_08,S.L_09,S.L_10,    
S.DUEDATE,CUST.SOURCESYSTEM,
S.GENERALDESC,
S.GD9 
 
UNION ALL 


SELECT 
SRC.POOLINGACCOUNTINGTREATMENTID, 
S.PERIOD,     
CONT.ACCOUNTCODE,
S.TRANSACTIONREFERENCE,    
S.TRANSACTIONDATE,
SUM(ROUND(CAST(S.AMOUNT * (PoolingPercentage/100) AS DECIMAL(15,3)) * CONT.MULTIPLIER,2)) AS AMOUNT,      
CASE WHEN SUM(S.AMOUNT) > 0 THEN CONT.CREDITDEBIT ELSE CONT.CONTRACREDITDEBIT END AS CREDITDEBIT,
S.CONVERSIONCODE,    S.CONVERSIONRATE,
SUM(ROUND(CAST(OTHERAMOUNT  * (PoolingPercentage/100) AS DECIMAL(15,3)) * CONT.MULTIPLIER,2)) AS OTHERAMOUNT,    
CASE
WHEN RIGHT(S.PERIOD,2) = '12' THEN CUST.JOURNALTYPEYE 
ELSE CUST.JOURNALTYPE
END JOURNALTYPE,
CUST.JOURNALSOURCE,  
CUST.[DESCRIPTION],     
CUST.LEGALENTITY,
CONT.LEGALENTITY AS L_01, S.L_02, S.L_03, S.L_04,S.L_05,S.L_06,S.L_07,S.L_08,S.L_09,S.L_10,    
0 AS SUBJECTTOPOOLING, -- BECAUSE THIS IS POOLING, WE HARD CODE TO 0, CAN'T EVER BE SUBJECT TO
S.DUEDATE,
CUST.SOURCESYSTEM,
SUM(ROUND(CAST(ISNULL(S.REPORTINGAMOUNT_3,0) AS DECIMAL(15,3)) * CONT.MULTIPLIER ,2)) AS REPORTINGAMOUNT_3,
SUM(ROUND(CAST(ISNULL(S.REPORTINGAMOUNT_4,0) AS DECIMAL(15,3)) * CONT.MULTIPLIER ,2)) AS REPORTINGAMOUNT_4,
S.GENERALDESC,
S.GD9,
'0' AS SubjectToICP,
       '0' AS SubjectToICPAssumption,
       '999999' AS AUDIT_NBR,
       '999999' AS AT_RECON_ID
FROM
at.AccountingTreatment SRC -- DEFINES OUR SOURCE DATA SELECTION
INNER JOIN
at.SubLedger_Details S -- HOLDS OUR SOURCE DATA
ON S.ACCOUNTINGTREATMENTID = SRC.ACCOUNTINGTREATMENTID -- LIMIT SUBLEDGER TO DATA THAT IS TO BE POOLED

LEFT JOIN
at.AccountingTreatmentControl CONT -- ACCOUNTS FOR OUR DESTINATION
ON CONT.ACCOUNTINGTREATMENTID = SRC.POOLINGACCOUNTINGTREATMENTID -- LOAD ACCOUNT DATA FOR THE POOLING ACCOUNTING TREATMENTS
AND CONT.LegalEntity in ('UDV','UAI')
INNER JOIN
at.AccountingTreatmentCustomizations CUST -- CUSTOMIZATIONS FOR OUR DESTINATION
ON CUST.ACCOUNTINGTREATMENTID = SRC.POOLINGACCOUNTINGTREATMENTID -- LOAD ACCOUNT CUSTOMOIZATIONS FOR THE POOLING ACCOUNTING TREATMENTS
--  AND CUST.LEGALENTITY = CONT.LEGALENTITY
JOIN admin.AT_PoolingLookup ap
ON S.[L_01]  = ap.[From_L01]  and [Category] = 'PREM'
and ap.Active=1
and S.TransactionDate between Convert(int,CONVERT(VARCHAR(10), [EntryDate], 112)) and  Convert(int,CONVERT(VARCHAR(10), [ExpireDate], 112))  	  


WHERE
PERIOD = cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
AND SRC.SUBJECTAREA = 'IBNR' -- THIS IS POOLING FOR IBNR
AND SRC.POOLINGACCOUNTINGTREATMENTID IS NOT NULL -- ONLY LOAD SUBLEDGER DATA TO BE POOLED
AND S.LEGALENTITY = 'USC' 
AND S.L_01 = 'UDV'-- POOLING IS ONLY SUBJECT TO DSI DATA (WHICH IS DRAGON ONLY).MBU IS 'USC' AND L_01 IS 'USL'
AND S.SUBJECTTOPOOLING = 1 -- ONLY LOAD SOURCE DATA THAT IS ACTAULLY SUBJECT TO POOLING
AND LEFT(S.ACCOUNTCODE,1) = '5' -- ONLY LOAD ONE SIDE OF THE TRANSACTION (DON'T LOAD THE CONTRA ENTRY)
AND CONT.ACTIVE = 1  -- ADDED THIS TO NOT LOAD TREATMENTS WHICH ARE DISABLED IN ADMIN TABLES -- VB - 07/11
AND cust.Frequency =7 -- run only for Quarterly

GROUP BY
SRC.POOLINGACCOUNTINGTREATMENTID,
S.PERIOD,     
CONT.ACCOUNTCODE,
S.TRANSACTIONREFERENCE,    
S.TRANSACTIONDATE,
CONT.CREDITDEBIT,
CONT.CONTRACREDITDEBIT,
S.CONVERSIONCODE,
S.CONVERSIONRATE,
CUST.JOURNALTYPE,
CUST.JOURNALTYPEYE,
CUST.JOURNALSOURCE,  
CUST.[DESCRIPTION],     
S.LEGALENTITY,
CUST.LEGALENTITY,
CONT.LEGALENTITY, S.L_02, S.L_03, S.L_04,S.L_05,S.L_06,S.L_07,S.L_08,S.L_09,S.L_10,    
S.DUEDATE,CUST.SOURCESYSTEM,
S.GENERALDESC,
S.GD9 
 
  


set @v_rows_processed = rowcount_big();
SET @v_last_processed_audit_key = SCOPE_IDENTITY();
SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key, @v_max_audit_key);

SET @v_process_end_datetime = CURRENT_TIMESTAMP;

EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name
                                 , @pn_rows_processed = @v_rows_processed
                                 , @pn_max_external_event_id = @v_max_external_event_id
                                 , @pdt_data_datetime = @v_data_datetime
                                 , @pdt_process_start_datetime = @v_process_start_datetime
                                 , @pdt_process_end_datetime = @v_process_end_datetime
                                 , @pn_error_number = @v_error
                                 , @ps_comment = NULL
                                 , @pn_max_processed_event_id = @v_max_audit_key
                                 , @ps_parameter =  'DRAGON Pooling USL, USP';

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

EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name
                                 , @pn_rows_processed = @v_rows_processed
                                 , @pdt_process_start_datetime = @v_process_start_datetime
                                 , @pdt_data_datetime = @v_data_datetime
                                 , @pdt_process_end_datetime = @v_process_end_datetime
                                 , @pn_error_number = @v_error
                                 , @ps_comment = @v_user_message
                                 , @pn_max_processed_event_id = @v_max_audit_key
                                 , @ps_parameter = 'DRAGON Pooling USL, USP';
EXEC ETL.dbo.insert_error_log @process_name = @v_process_name
                            , @user_message = @v_user_message
                            , @status = 0
                            , @remedy = 'Contact DB-DW';
SET @v_user_message = @v_user_message + ERROR_MESSAGE();
RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

END CATCH;
 

