-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_IBNR_Monthly_Direct_ALAE




CREATE    PROCEDURE [AT].[usp_getat_IBNR_Monthly_Direct_ALAE] 
AS

------------------------------------------------------------------------------
---- Author: 	    Sean Johnson
---- Date: 		    07-November-2020
---- Description: 	
--
-- 900034 - Monthly Gross IBNR ALAE
-- 900060 - Monthly IBNR CEDED ALAE
-- 900061 - Monthly IBNR ALAE
-- 900062 - Monthly Ceded ALAE
--
---- Revision: 
------------------------------------------------------------------------------'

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
	    @Period datetime = at.get_accounting_period();
		
SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY

    BEGIN TRANSACTION;
    

    INSERT INTO [Accounting].[AT].[SubLedger_Details]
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
        [SubjectToPooling],
        [DueDate],
        [DateAdded],
        [CATA_LOB],
        [SourceSystem],
        [Policy_Number],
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
        GeneralDesc,
        [SubjectToICP],
        [SubjectToICPAssumption],
        AUDIT_NBR,
        AT_RECON_ID
    )
    SELECT AM.AccountingTreatmentID,
           Period,
           AM.AccountCode AS ACCOUNTCODE,
           CONVERT(VARCHAR(10), GETDATE(), 112),   -- YYYYMMDD OF CURRENT DATE
	--	   GROSS_ALAE_AMT AMOUNT,
          ROUND(GROSS_ALAE_AMT * AM.Multiplier, 2) AS AMOUNT,
           CASE
               WHEN GROSS_ALAE_AMT > 0 THEN
                   CreditDebit
               ELSE
                   ContraCreditDebit
           END AS CREDITDEBIT,
           IBNR.OrigCurCode AS CURRENCYCODE,                                                        -- THIS WILL ALWAYS BE USD FOR IBNR
           NULL AS CONVERSTIONRATE, -- THIS WILL ALWAYS BE 1 FOR IBNR
		   -- GROSS_ALAE_AMT_OrigCur  AS OTHERAMOUNT,
           ROUND(CAST(GROSS_ALAE_AMT_OrigCur AS DECIMAL(19, 2)) * AM.Multiplier, 2) AS OTHERAMOUNT, -- SAME AS ABOVE, NO NEED TO CALCULATE CURRENCY EXCHANGE
           CASE
               WHEN SUBSTRING(IBNR.Period, 5, 3) = '012' THEN
                   AM.JournalTypeYE
               ELSE
                   AM.JournalType
           END AS JOURNALTYPE,
           AM.JournalSource,
           CASE
               WHEN IBNR.L01 IN ( 'DCI', 'DCS', 'DPR' ) THEN --'21125' --CATA COMPANIES
                   CASE AM.AccountCode
                       WHEN '20352' THEN '21125'
					   WHEN '50952' THEN '51125'
                   END
               ELSE
                   'IBNR'
           END AS TRANSACTIONREFERENCE,
           CASE
               WHEN IBNR.L01 IN ( 'DCI', 'DCS', 'DPR' ) THEN -- 'CATA COMPANIES'
                   IBNR.DESCRIPTION
               ELSE
                   'MONTHLY IBNR ALAE - IBNR'
           END AS DESCRIPTION,
           IBNR.MBU AS LEGALENTITY,                                                                 -- LEGAL ENTITY IS A KEY FIELD WHEN CREATING THE EXTRACT FILES, IT DETERMINS THE FILES NAME
           CASE
               WHEN IBNR.L01 = 'USL'
                    AND IBNR.PolicyYear < 2010 --Pooling for DSI data
           THEN
                   1
               ELSE
                   0
           END AS SUBJECTTOPOOLING,
           NULL AS DUEDATE,                                                                         -- WE DON'T USE DUE DATE FOR PREMIUM, WILL USE IT FOR CLAIMS
           GETDATE() AS DATEADDED,
           IBNR.ANAL_T2 AS CATA_LOB,
           AM.PolicySource AS SOURCESYSTEM,
           CAST(' ' AS VARCHAR(75)) AS POLICY_NUMBER,
           IBNR.L01,
           IBNR.L02,
           IBNR.L03,
           IBNR.L04,
           IBNR.L05,
           IBNR.L06,
           IBNR.L07,
           IBNR.L08,
           IBNR.L09,
           IBNR.L10,
           IBNR.GD1,
           '999999' AS SubjectToICP,
           '999999' AS SubjectToICPAssumption,
           '999999' AS AUDIT_NBR,
           '999999' AS AT_RECON_ID
    FROM
    (
        SELECT Period,
               PolicySource,
               FinProdGroup AS DESCRIPTION,
               ANAL_T2,
               GROSS_ALAE_AMT,
               GROSS_ALAE_AMT_OrigCur,
               PolicyYear,
               RiskLocationCountry,
               OrigCurCode,
               MBU,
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
               ISNULL(GD1, '') GD1
        FROM IBNR.dbo.ALAE_Monthly_SunGL_Staging -- FACT TABLE


                   where Period = cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
            AND
            (
                GROSS_ALAE_AMT <> 0
                OR GROSS_ALAE_AMT_OrigCur <> 0
            )
    ) IBNR -- THIS REMOVES ANY $0 ENTRIES, WE ONLY PROCESS MOVEMENTS) AS  IBNR 


        INNER JOIN AT.UTF_Get_AT_Meta_AllSources(900034) AM 
            ON AM.LegalEntity COLLATE Latin1_General_CI_AI = IBNR.MBU
               AND AM.PolicySource COLLATE Latin1_General_CI_AI = IBNR.PolicySource;


    ----------------------------------------  Insert 'Monthly IBNR CEDED ALAE - Treatment ID 60 ------------------------------------------



    INSERT INTO [Accounting].[AT].[SubLedger_Details]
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
        [DueDate],
        [DateAdded],
        [CATA_LOB],
        [SourceSystem],
        [Policy_Number],
        [ReportingAmount_3],
        [ReportingAmount_4],
        [GeneralDesc],
        [SubjectToICP],
        [SubjectToICPAssumption],
        AUDIT_NBR,
        AT_RECON_ID
    )
    SELECT AM.AccountingTreatmentID,
           Period,
           AM.AccountCode AS AccountCode,
           CONVERT(VARCHAR(10), GETDATE(), 112),                                                    -- YYYYMMDD of current date
           ROUND(CEDED_ALAE_AMT * AM.Multiplier, 2) AS Amount,
           CASE
               WHEN CEDED_ALAE_AMT > 0 THEN
                   CreditDebit
               ELSE
                   ContraCreditDebit
           END AS CreditDebit,
           ibnr.OrigCurCode AS CurrencyCode,                                                        -- This will always be USD for IBNR
           NULL AS ConverstionRate,                                                                 -- This will always be 1 for IBNR
           ROUND(CAST(CEDED_ALAE_AMT_OrigCur AS DECIMAL(19, 2)) * AM.Multiplier, 2) AS OtherAmount, -- Same as above, no need to calculate currency exchange
           CASE
               WHEN SUBSTRING(ibnr.Period, 5, 3) = '012' THEN
                   AM.JournalTypeYE
               ELSE
                   AM.JournalType
           END AS JournalType,
           AM.JournalSource,
           'IBNR' AS TransactionReference,
           CASE
               WHEN AM.PolicySource = 'DRAGON' THEN
                   ibnr.Description
               ELSE
                   RIGHT(Period, 2) + '.' + RIGHT(LEFT(Period, 4), 2) + ' IBNR'
           END AS Description,
           ibnr.MBU AS LegalEntity,                                                                 -- Legal Entity is a key field when creating the extract files, it determins the files name
           L01 AS [L_01],
           L02 AS [L_02],
           L03 AS [L_03],
           L04 AS [L_04],
           L05 AS [L_05],
           L06 AS [L_06],
           L07 AS [L_07],
           L08 AS [L_08],
           L09 AS [L_09],
           L10 AS [L_10],
           CASE
               WHEN  IBNR.L01 = 'USL'
                    AND ibnr.PolicyYear < 2010 THEN
                   1
               ELSE
                   0
           END AS SubjectToPooling,
           NULL AS DueDate,                                                                         -- We don't use Due Date for Premium, will use it for claims
           GETDATE() AS DateAdded,
           ibnr.ANAL_T2 AS CATA_LOB,
           AM.PolicySource AS SourceSystem,
           CAST(' ' AS VARCHAR(75)) AS Policy_Number,
           NULL AS [ReportingAmount_3],
           NULL AS [ReportingAmount_4],
           GD1 AS [GeneralDesc],
           '999999' AS SubjectToICP,
           '999999' AS SubjectToICPAssumption,
           '999999' AS AUDIT_NBR,
           '999999' AS AT_RECON_ID
    FROM
    (
        SELECT Period,
               PolicySource,
               legal.ALAELegalEntityCode AS LegalEntity,
               LegalEntity AS SourceLegalEntity,
               FinProdGroup AS Description,
               ANAL_T1,
               ANAL_T2,
               AccidentYear,
               AssumedDirectFlag,
               StateCode,
               TransactionASLOB,
               '' /*BM.BranchCode*/  AS ANAL_T7,
               CEDED_ALAE_AMT,
               CEDED_ALAE_AMT_OrigCur,
               PolicyYear,
               RiskLocationCountry,
               OrigCurCode,
               MBU,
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
               GD1
        FROM IBNR.dbo.ALAE_Monthly_SunGL_Staging -- Fact table
            JOIN DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
                ON legal.EdwLegalEntityCode = LegalEntity

            where Period = cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
            AND
            (
                CEDED_ALAE_AMT <> 0
                OR CEDED_ALAE_AMT_OrigCur <> 0
            )
    ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 


        INNER JOIN AT.UTF_Get_AT_Meta_AllSources(900060) AM 
            ON AM.LegalEntity COLLATE Latin1_General_CI_AI = ibnr.MBU
               AND AM.PolicySource COLLATE Latin1_General_CI_AI = ibnr.PolicySource;





    ----------------------------------------  Insert Monthly IBNR ALEA Payments ----Accounting Treatment 61 ---------------------------------------

    INSERT INTO [Accounting].[AT].[SubLedger_Details]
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
        [DueDate],
        [DateAdded],
        [CATA_LOB],
        [SourceSystem],
        [Policy_Number],
        [ReportingAmount_3],
        [ReportingAmount_4],
        [GeneralDesc],
        [SubjectToICP],
        [SubjectToICPAssumption],
        AUDIT_NBR,
        AT_RECON_ID
    )
    SELECT AM.AccountingTreatmentID,
           Period,
           AM.AccountCode AS ACCOUNTCODE,
           CONVERT(VARCHAR(10), GETDATE(), 112),                                                    -- YYYYMMDD OF CURRENT DATE
 --GROSS_ALAE_AMT AMOUNT,
        ROUND(GROSS_ALAE_AMT * AM.Multiplier, 2) AS AMOUNT,
           CASE
               WHEN GROSS_ALAE_AMT > 0 THEN
                   CreditDebit
               ELSE
                   ContraCreditDebit
           END AS CREDITDEBIT,
           IBNR.OrigCurCode AS CURRENCYCODE,                                                        -- THIS WILL ALWAYS BE USD FOR IBNR
           NULL AS CONVERSTIONRATE,  
	--	   GROSS_ALAE_AMT_OrigCur OtheAmount,
           ROUND(CAST(GROSS_ALAE_AMT_OrigCur AS DECIMAL(19, 2)) * AM.Multiplier, 2) AS OTHERAMOUNT, -- SAME AS ABOVE, NO NEED TO CALCULATE CURRENCY EXCHANGE
           CASE
               WHEN SUBSTRING(IBNR.Period, 5, 3) = '012' THEN
                   AM.JournalTypeYE
               ELSE
                   AM.JournalType
           END AS JOURNALTYPE,
           AM.JournalSource,
           CASE
               WHEN IBNR.L01 IN ( 'DCI', 'DCS', 'DPR' ) THEN
                   CASE AM.AccountCode
						WHEN '20301' THEN '20125'
						WHEN '50901' THEN '50125'
                   END
               ELSE
                   'IBNR'
           END AS TRANSACTIONREFERENCE,
           CASE
               WHEN IBNR.L01 IN ( 'DCI', 'DCS', 'DPR' ) THEN
                   IBNR.DESCRIPTION
               ELSE
                   'MONTHLY IBNR ALAE - IBNR'
           END AS DESCRIPTION,
           IBNR.MBU AS LEGALENTITY,                                                                 -- LEGAL ENTITY IS A KEY FIELD WHEN CREATING THE EXTRACT FILES, IT DETERMINS THE FILES NAME
           L01 AS [L_01],
           L02 AS [L_02],
           L03 AS [L_03],
           L04 AS [L_04],
           L05 AS [L_05],
           L06 AS [L_06],
           L07 AS [L_07],
           L08 AS [L_08],
           L09 AS [L_09],
           L10 AS [L_10],
           CASE
               WHEN IBNR.L01 = 'USL'
                    AND IBNR.PolicyYear < 2010 THEN
                   1
               ELSE
                   0
           END AS SUBJECTTOPOOLING,
           NULL AS DUEDATE,                                                                         -- WE DON'T USE DUE DATE FOR PREMIUM, WILL USE IT FOR CLAIMS
           GETDATE() AS DATEADDED,
           IBNR.ANAL_T2 AS CATA_LOB,
           AM.PolicySource AS SOURCESYSTEM,
           CAST(' ' AS VARCHAR(75)) AS POLICY_NUMBER,
           NULL AS [REPORTINGAMOUNT_3],
           NULL AS [REPORTINGAMOUNT_4],
           GD1 AS [GENERALDESC],
           '999999' AS SubjectToICP,
           '999999' AS SubjectToICPAssumption,
           '999999' AS AUDIT_NBR,
           '999999' AS AT_RECON_ID
    FROM
    (
        SELECT Period,
               PolicySource,
               FinProdGroup AS DESCRIPTION,
               ANAL_T2,
               GROSS_ALAE_AMT,
               GROSS_ALAE_AMT_OrigCur,
               PolicyYear,
               OrigCurCode,
               MBU,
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
               ISNULL(GD1, '') GD1
        FROM IBNR.dbo.ALAE_Monthly_SunGL_Staging -- FACT TABLE

            where Period = cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
            AND
            (
                GROSS_ALAE_AMT <> 0
                OR GROSS_ALAE_AMT_OrigCur <> 0
            )
    ) IBNR -- THIS REMOVES ANY $0 ENTRIES, WE ONLY PROCESS MOVEMENTS) AS  IBNR 


        INNER JOIN AT.UTF_Get_AT_Meta_AllSources(900061) AM 
            ON AM.LegalEntity COLLATE Latin1_General_CI_AI = IBNR.MBU
			  AND AM.PolicySource COLLATE Latin1_General_CI_AI = IBNR.PolicySource;

    ----------------------------------------  Insert Monthly Ceded ALAE'   Treatment ID 62 -------------------------------------------



    INSERT INTO [Accounting].[AT].[SubLedger_Details]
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
        [DueDate],
        [DateAdded],
        [CATA_LOB],
        [SourceSystem],
        [Policy_Number],
        [ReportingAmount_3],
        [ReportingAmount_4],
        [GeneralDesc],
        [SubjectToICP],
        [SubjectToICPAssumption],
        [AUDIT_NBR],
        [AT_RECON_ID]
    )
    SELECT AM.AccountingTreatmentID,
           IBNR.Period,
           AM.AccountCode AS ACCOUNTCODE,
           CONVERT(VARCHAR(10), GETDATE(), 112),                                                    -- YYYYMMDD OF CURRENT DATE
           ROUND(CEDED_ALAE_AMT * AM.Multiplier, 2) AS AMOUNT,
           CASE
               WHEN CEDED_ALAE_AMT > 0 THEN
                   CreditDebit
               ELSE
                   ContraCreditDebit
           END AS CREDITDEBIT,
           OrigCurCode AS CURRENCYCODE,                                                             -- THIS WILL ALWAYS BE USD FOR IBNR
           NULL AS CONVERSTIONRATE,                                                                 -- THIS WILL ALWAYS BE 1 FOR IBNR
           ROUND(CAST(CEDED_ALAE_AMT_OrigCur AS DECIMAL(19, 2)) * AM.Multiplier, 2) AS OTHERAMOUNT, -- SAME AS ABOVE, NO NEED TO CALCULATE CURRENCY EXCHANGE
           CASE
               WHEN SUBSTRING(IBNR.Period, 5, 3) = '012' THEN
                   AM.JournalTypeYE
               ELSE
                   AM.JournalType
           END AS JOURNALTYPE,
           AM.JournalSource,
           CASE
               WHEN IBNR.L01 IN ( 'DCI', 'DCS', 'DPR' ) THEN
                   CASE AM.AccountCode
                       WHEN '14851' THEN
                           '21325'
                       WHEN '51151' THEN
                           '51325'
                   END
               ELSE
                   'IBNR'
           END AS TRANSACTIONREFERENCE,
           CASE
               WHEN IBNR.L01 IN ( 'DCI', 'DCS', 'DPR' ) THEN
                   IBNR.DESCRIPTION
               ELSE
                   'MONTHLY CEDED ALAE - IBNR '
           END AS DESCRIPTION,
                                                                                                    --,am.LEGALENTITY AS LEGALENTITY -- LEGAL ENTITY IS A KEY FIELD WHEN CREATING THE EXTRACT FILES, IT DETERMINS THE FILES NAME
           IBNR.MBU AS LEGALENTITY,                                                                
           L01 AS [L_01],
           L02 AS [L_02],
           L03 AS [L_03],
           L04 AS [L_04],
           L05 AS [L_05],
           L06 AS [L_06],
           L07 AS [L_07],
           L08 AS [L_08],
           L09 AS [L_09],
           L10 AS [L_10],
           CASE
               WHEN IBNR.L01 = 'USL'
                    AND IBNR.PolicyYear < 2010 THEN
                   1
               ELSE
                   0
           END AS SUBJECTTOPOOLING,
           NULL AS DUEDATE,                                                                         -- WE DON'T USE DUE DATE FOR PREMIUM, WILL USE IT FOR CLAIMS
           GETDATE() AS DATEADDED,
           IBNR.ANAL_T2 AS CATA_LOB,
           AM.PolicySource AS SOURCESYSTEM,
           CAST(' ' AS VARCHAR(75)) AS POLICY_NUMBER,
           NULL AS [REPORTINGAMOUNT_3],
           NULL AS [REPORTINGAMOUNT_4],
           GD1 AS [GENERALDESC],
           '0' AS SubjectToICP,
           '0' AS SubjectToICPAssumption,
           '999999' AS AUDIT_NBR,
           '999999' AS AT_RECON_ID
    FROM
    (
        SELECT Period,
               PolicySource,
               FinProdGroup AS DESCRIPTION,
               ANAL_T2,
               CEDED_ALAE_AMT,
               CEDED_ALAE_AMT_OrigCur,
               PolicyYear,
               RiskLocationCountry,
               OrigCurCode,
               MBU,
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
               GD1
        FROM IBNR.dbo.ALAE_Monthly_SunGL_Staging -- FACT TABLE

            where Period = cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
            AND
            (
                CEDED_ALAE_AMT <> 0
                OR CEDED_ALAE_AMT_OrigCur <> 0
            )
    ) IBNR -- THIS REMOVES ANY $0 ENTRIES, WE ONLY PROCESS MOVEMENTS) AS  IBNR 


        INNER JOIN AT.UTF_Get_AT_Meta_AllSources(900062) AM
            ON AM.LegalEntity COLLATE Latin1_General_CI_AI = IBNR.MBU
               AND AM.PolicySource COLLATE Latin1_General_CI_AI = IBNR.PolicySource;


    SET @vn_rows_processed = ROWCOUNT_BIG();
    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*UPDATE ETL_CONTROLLER:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id,
									   @ps_parameter = 'Monthly IBNR Direct ALAE';

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message
        = 'ERROR: LOADING DESTINATION_TABLE_NAME BETWEEN ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' AND '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*UPDATE ETL_CONTROLLER:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id,
									   @ps_parameter = 'IBNR Monthly Direct ALAE';

    /*LOG ERROR IN ERROR_LOG TABLE */

    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'CONTACT EDW TEAM';

    /*RAISE ERROR TO SQL AGENT*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;




















