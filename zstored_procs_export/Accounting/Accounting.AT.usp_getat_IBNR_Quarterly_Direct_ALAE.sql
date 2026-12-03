-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_IBNR_Quarterly_Direct_ALAE






CREATE   PROCEDURE [AT].[usp_getat_IBNR_Quarterly_Direct_ALAE]
AS



----------------------------------------------------------------------------
-- Author: 		Sean Johnson
-- Date: 		26 Oct 2020 
-- Description: Populate IBNR Quarterly Gross And Ceded (Both DIRECT) for all source systems
-- Revision:	1.0 Initial version
-- 
--          1.1 12/11/2020  Jerry Fernandez   Add Quarterly IBNR ALAE to the Stored Proc
--          1.2 17/11/2020  Sean Johnson      Addded 900065
--Genius - Quarterly Gross IBNR ALAE (100038)
--Dragon - Quarterly IBNR ALAE (100038)

--Genius - Quarterly Ceded IBNR ALAE (100063)
--Dragon - Quarterly Ceded IBNR ALAE (100063)

--Dragon - Quarterly Gross IBNR ALAE (100064)
--Genius - Quarterly Gross IBNR ALAE (100064)

--Genius - Quarterly Ceded ALAE (100065)
--Dragon - Quarterly Ceded ALAE (100065)


----------------------------------------------------------------------------'

SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @v_process_name VARCHAR(100),                 -- sproc/process doing the work
        @v_source_name VARCHAR(75),                   -- source of data
        @v_last_processed_audit_key BIGINT,
        @v_max_audit_key BIGINT,
        @v_max_external_event_id BIGINT,
        @v_checkpoint BIGINT,
        @v_process_start_datetime DATETIME,           -- run start time
        @v_process_end_datetime DATETIME,             -- run end time
        @v_rows_processed BIGINT,                     -- rows inserted
        @v_data_datetime DATETIME,                    -- data processed up to
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @Period DATETIME = AT.get_accounting_period(),
        @v_error_state INT,
        @qry VARCHAR(MAX),
        @v_from VARCHAR(21),
        @v_to VARCHAR(21);

SET @v_error = 0;
SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);

SET @v_rows_processed = 0;
SET @v_process_start_datetime = CURRENT_TIMESTAMP;

SELECT @v_data_datetime = data_datetime,
       @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
       @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
FROM ETL.dbo.etl_controller
WHERE process_name = @v_process_name;

BEGIN TRY
    BEGIN TRANSACTION;

    ----------------------------------------  Insert Quarterly IBNR ALAE Payments (Accounting Treatment ID 38) -------------------------------------------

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
                          CONVERT(VARCHAR(8), @Period, 112) AS TransactionDate,                                                   -- YYYYMMDD of current date
           ROUND(GROSS_ALAE_AMT * AM.Multiplier, 2) AS Amount,
           CASE
               WHEN GROSS_ALAE_AMT > 0 THEN
                   CreditDebit
               ELSE
                   ContraCreditDebit
           END AS CreditDebit,
           OrigCurCode AS CurrencyCode,                                                             -- This will always be USD for IBNR
           NULL AS ConverstionRate,                                                                 -- This will always be 1 for IBNR
           ROUND(CAST(GROSS_ALAE_AMT_OrigCur AS DECIMAL(19, 2)) * AM.Multiplier, 2) AS OtherAmount, -- Same as above, no need to calculate currency exchange
           CASE
               WHEN SUBSTRING(ibnr.Period, 5, 3) = '012' THEN
                   AM.JournalTypeYE
               ELSE
                   AM.JournalType
           END AS JournalType,
           AM.JournalSource,
           CASE
               WHEN ibnr.LegalEntity IN ( 'DCI', 'DCS', 'DPR' ) THEN
                   CASE AM.AccountCode
                       WHEN '20352' THEN
                           '21125'
                       WHEN '50952' THEN
                           '51125'
                   END
               ELSE
                   'IBNR'
           END AS TransactionReference,
           CASE
               WHEN ibnr.LegalEntity IN ( 'DCI', 'DCS', 'DPR' ) THEN
                   ibnr.Description
               ELSE
                   'Quarterly Gross IBNR ALAE - IBNR '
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
               WHEN ibnr.LegalEntity IN ( 'DSI' )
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
               '' /*BM.BranchCode*/ AS ANAL_T7,
               GROSS_ALAE_AMT,
               GROSS_ALAE_AMT_OrigCur,
               CATCODE,
               PolicyYear,
               RiskLocationCountry,
               OrigCurCode,
               IBNR.dbo.ALAE_Quarterly_SunGL_Staging.MBU,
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
        FROM IBNR.dbo.ALAE_Quarterly_SunGL_Staging -- Fact table
            JOIN DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
                ON legal.EdwLegalEntityCode = LegalEntity
        --Join DM_DataStandard.SunGL.BranchMap BM
        --			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1										 		

        WHERE Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
              AND
              (
                  GROSS_ALAE_AMT <> 0
                  OR GROSS_ALAE_AMT_OrigCur <> 0
              )
    ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 

        INNER JOIN AT.UTF_Get_AT_Meta_AllSources(900038) AM -- SJ 20 Oct 2020 [AT].[UTF_Get_AT_Meta]
            ON AM.LegalEntity COLLATE Latin1_General_CI_AI = ibnr.MBU
               AND AM.PolicySource COLLATE Latin1_General_CI_AI = ibnr.PolicySource;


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
           ibnr.Period,
           AM.AccountCode AS AccountCode,
                          CONVERT(VARCHAR(8), @Period, 112) AS TransactionDate,                                                   -- YYYYMMDD of current date
           ROUND(CEDED_ALAE_AMT * AM.Multiplier, 2) AS Amount,
           CASE
               WHEN CEDED_ALAE_AMT > 0 THEN
                   CreditDebit
               ELSE
                   ContraCreditDebit
           END AS CreditDebit,
           OrigCurCode AS CurrencyCode,                                                             -- This will always be USD for IBNR
           NULL AS ConverstionRate,                                                                 -- This will always be 1 for IBNR
           ROUND(CAST(CEDED_ALAE_AMT_OrigCur AS DECIMAL(19, 2)) * AM.Multiplier, 2) AS OtherAmount, -- Same as above, no need to calculate currency exchange
           CASE
               WHEN SUBSTRING(ibnr.Period, 5, 3) = '012' THEN
                   AM.JournalTypeYE
               ELSE
                   AM.JournalType
           END AS JournalType,
           AM.JournalSource,
           CASE
               WHEN ibnr.LegalEntity IN ( 'DCI', 'DCS', 'DPR' ) THEN
                   CASE AM.AccountCode
                       WHEN '14851' THEN
                           '21325'
                       WHEN '51151' THEN
                           '51325'
                   END
               ELSE
                   'IBNR'
           END AS TransactionReference,
           CASE
               WHEN ibnr.LegalEntity IN ( 'DCI', 'DCS', 'DPR' ) THEN
                   ibnr.Description
               ELSE
                   'Quarterly Ceded ALAE - IBNR '
           END AS Description,
           ibnr.MBU AS LegalEntity,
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
               WHEN ibnr.LegalEntity IN ( 'DSI' )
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
               '' AS ANAL_T7,
               CEDED_ALAE_AMT,
               CEDED_ALAE_AMT_OrigCur,
               CATCODE,
               PolicyYear,
               RiskLocationCountry,
               OrigCurCode,
               IBNR.dbo.ALAE_Quarterly_SunGL_Staging.MBU,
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
        FROM IBNR.dbo.ALAE_Quarterly_SunGL_Staging -- Fact table
            JOIN DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
                ON legal.EdwLegalEntityCode = LegalEntity


        WHERE Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
              AND
              (
                  CEDED_ALAE_AMT <> 0
                  OR CEDED_ALAE_AMT_OrigCur <> 0
              )
    ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 

        INNER JOIN AT.UTF_Get_AT_Meta_AllSources(900065) AM 
            ON AM.LegalEntity COLLATE Latin1_General_CI_AI = ibnr.MBU
               AND AM.PolicySource COLLATE Latin1_General_CI_AI = ibnr.PolicySource;

    ----- 900064 'Quarterly Gross IBNR ALAE - IBNR'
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
        DateAdded,
        SourceSystem,
        Policy_Number,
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

    ----- 900064 'Quarterly Ceded IBNR ALAE - IBNR'
    SELECT AccountingTreatmentID,
           Period,
           AccountCode,
                          CONVERT(VARCHAR(8), @Period, 112) AS TransactionDate,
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
               (ROUND(IBNR.GROSS_ALAE_AMT * AM.Multiplier, 2)) AS Amount,
               AM.CreditDebit AS DebitCredit,
               AM.ContraCreditDebit AS ContraCreditDebit,
               NULL AS ConversionRate,
               CONVERT(VARCHAR(5), UPPER(IBNR.OrigCurCode)) AS ConversionCode,
               (ROUND(IBNR.GROSS_ALAE_AMT_OrigCur * AM.Multiplier, 2)) AS OtherAmount,
               CASE
                   WHEN DATEPART(MM, @Period) = 12 THEN
                       AM.JournalTypeYE
                   ELSE
                       AM.JournalType
               END AS JournalType,
               AM.JournalSource,
		 Case when ibnr.L01	in ('DCI', 'DCS', 'DPR') THEN
							CASE AM.AccountCode
								When '20301' THEN '20125'
								When '50901' THEN '50125'
							END
							Else  AM.TransactionReference collate Latin1_General_CI_AI
					  End as TransactionReference
					  ,Case when ibnr.L01	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  AM.[Description] collate Latin1_General_CI_AI--'Quarterly Gross IBNR ALAE - IBNR '
					  End as Description,
               IBNR.MBU AS LegalEntity,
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
                        CASE
              WHEN IBNR.L01 = 'USL'
                   AND IBNR.PolicyYear < 2010 --Pooling for DSI data
          THEN
                  1
              ELSE
                  0
          END AS SUBJECTTOPOOLING,
               0 AS SubjectToICP,
               0 AS SubjectToICPAssumption,
               GETDATE() AS DateAdded,
               AM.PolicySource AS SourceSystem,
               '' AS PLCY_NBR,
               0 AS TRANSACTIONICP,
               0 AS CommissionICP,
               0 AS FetICP,
               0 AS ReportingAmount_3,
               0 AS ReportingAmount_4,
               IBNR.GD1 AS GeneralDesc,
               0 AS AUDIT_NBR,
               ISNULL(GD8, '') AS GD8,
               NULL AS GD9
        FROM
        (
            SELECT Period,
                   PolicySource,
                   FinProdGroup AS Description,
                   ANAL_T1,
                   ANAL_T2,
                   AccidentYear,
                   AssumedDirectFlag,
                   StateCode,
                   TransactionASLOB,
                   GROSS_ALAE_AMT,
                   GROSS_ALAE_AMT_OrigCur,
                   CATCODE,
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
                   GD1,
                   GD8
            FROM IBNR.dbo.ALAE_Quarterly_SunGL_Staging -- Fact table

            WHERE 
                Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                         + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
                AND
                (
                    GROSS_ALAE_AMT <> 0
                    OR GROSS_ALAE_AMT_OrigCur <> 0
                )
        ) IBNR
            INNER JOIN AT.UTF_Get_AT_Meta_AllSources(900064) AM
                ON AM.LegalEntity COLLATE Latin1_General_CI_AI = IBNR.MBU
                   AND AM.PolicySource COLLATE Latin1_General_CI_AI = IBNR.PolicySource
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
    ----- 900063 'Quarterly Ceded IBNR ALAE - IBNR'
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
                                              --- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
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
               (ROUND(IBNR.CEDED_ALAE_AMT * AM.Multiplier, 2)) AS Amount,
               AM.CreditDebit AS DebitCredit,
               AM.ContraCreditDebit AS ContraCreditDebit,
               NULL AS ConversionRate,
               CONVERT(VARCHAR(5), UPPER(IBNR.OrigCurCode)) AS ConversionCode,
               (ROUND(IBNR.CEDED_ALAE_AMT_OrigCur * AM.Multiplier, 2)) AS OtherAmount,
               CASE
                   WHEN DATEPART(MM, @Period) = 12 THEN
                       AM.JournalTypeYE
                   ELSE
                       AM.JournalType
               END AS JournalType,
               AM.JournalSource,
               AM.TransactionReference,
               AM.[Description],
               IBNR.MBU AS LegalEntity,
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
               0 AS SubjectToPooling,
               0 AS SubjectToICP,
               0 AS SubjectToICPAssumption,
               GETDATE() AS DateAdded,
               AM.PolicySource AS SourceSystem,
               '' AS PLCY_NBR,
               0 AS TRANSACTIONICP,
               0 AS CommissionICP,
               0 AS FetICP,
               0 AS ReportingAmount_3,
               0 AS ReportingAmount_4,
               IBNR.GD1 AS GeneralDesc,
               0 AS AUDIT_NBR,
               ISNULL(GD8, '') AS GD8,
               NULL AS GD9
        FROM
        (
            SELECT Period,
                   PolicySource,
                   FinProdGroup AS Description,
                   ANAL_T1,
                   ANAL_T2,
                   AccidentYear,
                   AssumedDirectFlag,
                   StateCode,
                   TransactionASLOB,
                   CEDED_ALAE_AMT,
                   CEDED_ALAE_AMT_OrigCur,
                   CATCODE,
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
                   GD1,
                   GD8
            FROM IBNR.dbo.ALAE_Quarterly_SunGL_Staging -- Fact table

            WHERE --PolicySource = 'DRAGON' 
                Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                         + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
                AND
                (
                    CEDED_ALAE_AMT <> 0
                    OR CEDED_ALAE_AMT_OrigCur <> 0
                )
        ) IBNR
            INNER JOIN AT.UTF_Get_AT_Meta_AllSources(900063) AM
                ON AM.LegalEntity COLLATE Latin1_General_CI_AI = IBNR.MBU
                   AND AM.PolicySource COLLATE Latin1_General_CI_AI = IBNR.PolicySource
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
                                       @ps_parameter = 'IBNR Quarterly Direct ALAE';

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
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
                                       @ps_parameter = 'IBNR Quarterly Direct ALAE';
    EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                                  @user_message = @v_user_message,
                                  @status = 0,
                                  @remedy = 'Contact DB-DW';
    SET @v_user_message = @v_user_message + ERROR_MESSAGE();
    RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

END CATCH;
