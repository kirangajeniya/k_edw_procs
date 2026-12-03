-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_payables_eBao


CREATE  PROC at.usp_getat_payables_eBao @SOURCESYSTEM VARCHAR(25)
AS
----------------------------------------------------------------------------
-- Author: 			P Reddy
-- Date: 		Feb  3 2021 
-- Description: 	usp_getat_payables_eBao
-- Revision:    01-06-2023 eBao -HK Modify Filters CDP-301
-- 04-2024   PR    CDP-604 Accounting Treatment work for AU-eBao
-- 05-2024   PR    CDP-607 GST AT for AU there would not be any loss expenses paid through claim fund. 
-- 05-2024   PR    CDP-680 All GST amounts on fees will be mapped under 50151 Paid LAE GL account
-- 05-2024   PR    CDP-590 SG&HK Paper Transaction - Recovery Exclude GST 26404	PAYABLES - OTHER PREMIUM TAXES
-- 06-2024   PR    CDP-592 SG Paper Transaction- Internal Adjustment & CDP-597 Exclude HK Paper Transaction- Internal Adjustment from Bank
-- 09-2024   PR    CDP-774 AT for eBao -Assumed Launch- SG & Labuan & HK
----------------------------------------------------------------------------'
SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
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
	@v_to VARCHAR(21) 

	SET @v_error = 0
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY

 IF NOT (@SOURCESYSTEM = 'PREMIUM' OR @SOURCESYSTEM = 'GENIUS')
  RETURN


	BEGIN TRANSACTION

IF EXISTS(SELECT 1 FROM Accounting.at.SubLedger_Details SLD WHERE SLD.period =CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(NVARCHAR(6),@Period, 112),5,2)AS  VARCHAR(10))
				AND SLD.SourceSystem = @SOURCESYSTEM
				AND SLD.GeneralDesc = 'eBao'
				)
BEGIN 
/*************************************************************************************************************************************************************************/
                                                                                  /**Start -  SD-205469 eBao update ASC - 900512 & 900513 eBao- A/c  14001 **/   
/*************************************************************************************************************************************************************************/
--No 14001 for  Paper Transaction Internal Adjustment -GST
--19-AUG-2024 For paper Transaction-Internal Adjustment, need to have 14001 entries too.  

UPDATE SL
SET SL.Description = REPLACE(SL.Description,'Premium','eBao')
FROM AT.SubLedger_Details AS  SL
WHERE period = CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(NVARCHAR(6),@Period, 112),5,2)AS  VARCHAR(10))
AND LegalEntity IN ('ASC','AHC','AUC','APC')
AND SL.SourceSystem = @SOURCESYSTEM
AND SL.SourceSystem = 'PREMIUM'
AND SL.GeneralDesc = 'eBao'
AND Sl.Description LIKE '%Premium%';

UPDATE SL
SET SL.Description = REPLACE(SL.Description,'Genius','eBao Genius')
FROM AT.SubLedger_Details AS  SL
WHERE period = CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(NVARCHAR(6),@Period, 112),5,2)AS  VARCHAR(10))
AND SL.SourceSystem = @SOURCESYSTEM
AND SL.GeneralDesc = 'eBao'
AND SL.SourceSystem = 'GENIUS'
AND Sl.Description LIKE '%GENIUS%';

INSERT INTO Accounting.at.SubLedger_Details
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
    DueDate,
    DateAdded,
    CATA_LOB,
    SourceSystem,
    Policy_Number,
    PaymentMethod,
    ICPPercentage,
    CommissionICPPercent,
    FETICPPercent,
    ReportingAmount_3,
    ReportingAmount_4,
    GeneralDesc,
    AUDIT_NBR,
    AT_RECON_ID,
    GD9,
    GD8,
    GD7
)
SELECT sl2.AccountingTreatmentID,
       sl2.Period,
       CASE
           WHEN L_01 = 'ASC' AND LEFT(sl2.L_10, 3) = 'SIF'
                AND sl2.ConversionCode = 'SGD' THEN
               '10715'
           WHEN L_01 = 'ASC' AND LEFT(sl2.L_10, 3) = 'SIF'
                AND sl2.ConversionCode <> 'SGD' THEN
               '10725'
           WHEN L_01 = 'ASC' AND LEFT(sl2.L_10, 3) = 'OIF'
                AND sl2.ConversionCode = 'SGD' THEN
               '10720'
           WHEN L_01 = 'ASC' AND LEFT(sl2.L_10, 3) = 'OIF'
                AND sl2.ConversionCode <> 'SGD' THEN
               '10724'
		   WHEN L_01 = 'AHC' AND sl2.ConversionCode = 'HKD' THEN
               '10516'
		   WHEN L_01 = 'AHC' AND sl2.ConversionCode <> 'HKD' THEN
               '10518'
		   WHEN L_01 = 'AOZ' AND sl2.ConversionCode = 'AUD' THEN
               '10402'
       END AS AccountCode,
       sl2.TransactionDate,
       sl2.Amount,
       sl2.DebitCredit,
       CASE
           WHEN L_01 = 'ASC' THEN 
			   CASE WHEN LEFT(sl2.L_10, 3) IN ( 'SIF', 'OIF' )
					AND sl2.ConversionCode <> 'SGD' THEN
				   'USD'
			   ELSE
				   sl2.ConversionCode
			   END
            WHEN L_01 = 'AHC' THEN 
			   CASE WHEN sl2.ConversionCode <> 'HKD' THEN
				   'USD'
			   ELSE
				   sl2.ConversionCode
			   END
			WHEN L_01 = 'AOZ' THEN sl2.ConversionCode
       END AS ConversionCode,
       sl2.ConversionRate,
       CASE
	       WHEN L_01 = 'ASC' THEN 
			   CASE WHEN LEFT(sl2.L_10, 3) IN ( 'SIF', 'OIF' )
					AND sl2.ConversionCode <> 'SGD' THEN
				   sl2.Amount
			   ELSE
				   sl2.OtherAmount
			   END
			WHEN L_01 = 'AHC' THEN 
			   CASE WHEN sl2.ConversionCode <> 'HKD' THEN
				   sl2.Amount
			   ELSE
				   sl2.OtherAmount
			   END
			WHEN L_01 = 'AOZ' AND sl2.ConversionCode = 'AUD' THEN sl2.OtherAmount
       END AS OtherAmount,
       sl2.JournalType,
       sl2.JournalSource,
       sl2.TransactionReference,
       sl2.Description,
       sl2.LegalEntity,
       sl2.L_01,
       sl2.L_02,
       sl2.L_03,
       sl2.L_04,
       sl2.L_05,
       sl2.L_06,
       sl2.L_07,
       sl2.L_08,
       sl2.L_09,
       sl2.L_10,
       sl2.SubjectToPooling,
       sl2.SubjectToICP,
       sl2.SubjectToICPAssumption,
       sl2.DueDate,
       sl2.DateAdded,
       sl2.CATA_LOB,
       sl2.SourceSystem,
       sl2.Policy_Number,
       sl2.PaymentMethod,
       sl2.ICPPercentage,
       sl2.CommissionICPPercent,
       sl2.FETICPPercent,
       sl2.ReportingAmount_3,
       sl2.ReportingAmount_4,
       sl2.GeneralDesc,
       sl2.AUDIT_NBR,
       sl2.AT_RECON_ID,
       sl2.GD9,
       sl2.GD8,
       sl2.GD7
FROM Accounting.AT.SubLedger_Details AS sl2
WHERE sl2.AccountingTreatmentID IN ( '900513', '900512' )
      AND sl2.Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
      AND sl2.LegalEntity IN( 'ASC','AHC','AUC')
      AND sl2.SourceSystem = @SOURCESYSTEM
      AND sl2.GeneralDesc = 'eBao'
      AND sl2.AccountCode = '14001'
      AND sl2.AUDIT_NBR NOT IN
          (
              SELECT RDU.AUDIT_NBR COLLATE DATABASE_DEFAULT
              FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS RDU
              WHERE source_key = 17
                    AND ISNULL(is_procede, 0) = 0
                    AND accounting_period_date = @Period
                    AND RDU.GD1 = 'EBAO'
                    AND (
					    ([RDU].[L01] = 'ASC' AND RDU.TRANS_REF1 LIKE '%_GSTREC' )
					     OR
						 ([RDU].[L01] = 'AOZ' AND RIGHT([RDU].TRANSACTION_REFERENCE,4) IN ('GSTP', 'GSTR'))
					     OR
					    ([RDU].[L01] = 'AOZ' AND [RDU].[TRANS_REF1] LIKE '%_TPF')
							OR
						([RDU].[L01] = 'ASC' AND RIGHT(RDU.TRANS_REF1, 7) = '_GSTPAY')
						OR
						([RDU].[L01] = 'ASC' AND RIGHT(RDU.TRANS_REF1, 4) = '_PIA')
						OR
						([RDU].[L01] = 'AHC' AND RIGHT(RDU.TRANS_REF1, 4) = '_PIA')
						OR
						([RDU].[L01] = 'AHC' AND RIGHT(RDU.TRANS_REF1, 4) = '_PTH')
						OR
						(RIGHT(RDU.TRANS_REF1, 4) = '_CRN')
						OR 
						(RIGHT(RDU.TRANS_REF1, 4) = '_DRN')
					     )
          )
UNION ALL
SELECT sl2.AccountingTreatmentID,
       sl2.Period,
       '16715' AS AccountCode,--Other Assets - TPA
       sl2.TransactionDate,
       sl2.Amount,
       sl2.DebitCredit,
       sl2.ConversionCode AS ConversionCode,
       sl2.ConversionRate,
	   sl2.OtherAmount AS OtherAmount,
       sl2.JournalType,
       sl2.JournalSource,
       sl2.TransactionReference,
       sl2.Description,
       sl2.LegalEntity,
       sl2.L_01,
       sl2.L_02,
       sl2.L_03,
       sl2.L_04,
       sl2.L_05,
       sl2.L_06,
       sl2.L_07,
       sl2.L_08,
       sl2.L_09,
       sl2.L_10,
       sl2.SubjectToPooling,
       sl2.SubjectToICP,
       sl2.SubjectToICPAssumption,
       sl2.DueDate,
       sl2.DateAdded,
       sl2.CATA_LOB,
       sl2.SourceSystem,
       sl2.Policy_Number,
       sl2.PaymentMethod,
       sl2.ICPPercentage,
       sl2.CommissionICPPercent,
       sl2.FETICPPercent,
       sl2.ReportingAmount_3,
       sl2.ReportingAmount_4,
       sl2.GeneralDesc,
       sl2.AUDIT_NBR,
       sl2.AT_RECON_ID,
       sl2.GD9,
       sl2.GD8,
       sl2.GD7
FROM Accounting.AT.SubLedger_Details AS sl2
WHERE [sl2].[AccountingTreatmentID] IN (  '900512' )--PAID LOSSES - DIRECTs
      AND sl2.Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
      AND sl2.LegalEntity = 'AUC'
      AND sl2.SourceSystem = @SOURCESYSTEM
      AND sl2.GeneralDesc = 'eBao'
      AND sl2.AccountCode = '14001'
      AND sl2.AUDIT_NBR IN
          (
              SELECT RDU.AUDIT_NBR COLLATE DATABASE_DEFAULT
              FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS RDU
              WHERE source_key = 17
                    AND ISNULL(is_procede, 0) = 0
                    AND accounting_period_date = @Period
                    AND RDU.GD1 = 'EBAO'
					AND RDU.[MBU] = 'AUC'
                    AND [RDU].[L01] = 'AOZ' AND [RDU].[TRANS_REF1] LIKE '%_TPF'
		   )
UNION ALL
SELECT sl2.AccountingTreatmentID,
       sl2.Period,
       '50151' AS AccountCode,--We should be mapping the GST to Paid LAE account 50151 
       sl2.TransactionDate,
       sl2.Amount,
       sl2.DebitCredit,
       sl2.ConversionCode AS ConversionCode,
       sl2.ConversionRate,
	   sl2.OtherAmount AS OtherAmount,
       sl2.JournalType,
       sl2.JournalSource,
       sl2.TransactionReference,
       sl2.Description,
       sl2.LegalEntity,
       sl2.L_01,
       sl2.L_02,
       sl2.L_03,
       sl2.L_04,
       sl2.L_05,
       sl2.L_06,
       sl2.L_07,
       sl2.L_08,
       sl2.L_09,
       sl2.L_10,
       sl2.SubjectToPooling,
       sl2.SubjectToICP,
       sl2.SubjectToICPAssumption,
       sl2.DueDate,
       sl2.DateAdded,
       sl2.CATA_LOB,
       sl2.SourceSystem,
       sl2.Policy_Number,
       sl2.PaymentMethod,
       sl2.ICPPercentage,
       sl2.CommissionICPPercent,
       sl2.FETICPPercent,
       sl2.ReportingAmount_3,
       sl2.ReportingAmount_4,
       sl2.GeneralDesc,
       sl2.AUDIT_NBR,
       sl2.AT_RECON_ID,
       sl2.GD9,
       sl2.GD8,
       sl2.GD7
FROM Accounting.AT.SubLedger_Details AS sl2
WHERE [sl2].[AccountingTreatmentID] = '900513'--PAID LAE - DIRECTs
      AND sl2.Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
      AND sl2.LegalEntity = 'AUC'
      AND sl2.SourceSystem = @SOURCESYSTEM
      AND sl2.GeneralDesc = 'eBao'
      AND sl2.AccountCode = '14001'
      AND sl2.AUDIT_NBR IN
          (
              SELECT RDU.AUDIT_NBR COLLATE DATABASE_DEFAULT
              FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS RDU
              WHERE source_key = 17
                    AND ISNULL(is_procede, 0) = 0
                    AND accounting_period_date = @Period
                    AND RDU.GD1 = 'EBAO'
					AND RDU.[MBU] = 'AUC'
                    AND [RDU].[L01] = 'AOZ' AND RIGHT([RDU].TRANSACTION_REFERENCE,4) IN ('GSTP', 'GSTR')
		   ) 
UNION ALL
SELECT sl2.AccountingTreatmentID,
       sl2.Period,
       CASE WHEN sl2.ConversionCode = 'HKD' THEN '10513' ---HSBC HONG KONG CURRENT
		    WHEN sl2.ConversionCode <> 'HKD' THEN '10514'
       END AS AccountCode,
       sl2.TransactionDate,
       sl2.Amount,
       sl2.DebitCredit,
       CASE WHEN sl2.ConversionCode <> 'HKD' THEN 'USD'
			ELSE sl2.ConversionCode 
       END AS ConversionCode,
       sl2.ConversionRate,
       CASE	WHEN sl2.ConversionCode <> 'HKD' THEN sl2.Amount
			ELSE sl2.OtherAmount 
       END AS OtherAmount,
       sl2.JournalType,
       sl2.JournalSource,
       sl2.TransactionReference,
       sl2.Description,
       sl2.LegalEntity,
       sl2.L_01,
       sl2.L_02,
       sl2.L_03,
       sl2.L_04,
       sl2.L_05,
       sl2.L_06,
       sl2.L_07,
       sl2.L_08,
       sl2.L_09,
       sl2.L_10,
       sl2.SubjectToPooling,
       sl2.SubjectToICP,
       sl2.SubjectToICPAssumption,
       sl2.DueDate,
       sl2.DateAdded,
       sl2.CATA_LOB,
       sl2.SourceSystem,
       sl2.Policy_Number,
       sl2.PaymentMethod,
       sl2.ICPPercentage,
       sl2.CommissionICPPercent,
       sl2.FETICPPercent,
       sl2.ReportingAmount_3,
       sl2.ReportingAmount_4,
       sl2.GeneralDesc,
       sl2.AUDIT_NBR,
       sl2.AT_RECON_ID,
       sl2.GD9,
       sl2.GD8,
       sl2.GD7
FROM Accounting.AT.SubLedger_Details AS sl2
WHERE sl2.AccountingTreatmentID IN ( '900513', '900512' )
      AND sl2.Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
      AND sl2.LegalEntity = 'AHC'
      AND sl2.SourceSystem = @SOURCESYSTEM
      AND sl2.GeneralDesc = 'eBao'
      AND sl2.AccountCode = '14001'
      AND sl2.AUDIT_NBR IN
          (
              SELECT RDU.AUDIT_NBR COLLATE DATABASE_DEFAULT
              FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS RDU
              WHERE source_key = 17
                    AND ISNULL(is_procede, 0) = 0
                    AND accounting_period_date = @Period
                    AND RDU.GD1 = 'EBAO'
                    AND [RDU].[L01] = 'AHC' 
					AND RIGHT(RDU.TRANS_REF1, 4) = '_PTH'
          ) 		   
UNION ALL
SELECT sl2.AccountingTreatmentID,
       sl2.Period,
       sl2.AccountCode,
       sl2.TransactionDate,
       sl2.Amount * -1,
       CASE
           WHEN sl2.DebitCredit = 'C' THEN
               'D'
           WHEN sl2.DebitCredit = 'D' THEN
               'C'
       END AS DebitCredit,
       sl2.ConversionCode,
       sl2.ConversionRate,
       sl2.OtherAmount * -1,
       sl2.JournalType,
       sl2.JournalSource,
       sl2.TransactionReference,
       sl2.Description,
       sl2.LegalEntity,
       sl2.L_01,
       sl2.L_02,
       sl2.L_03,
       sl2.L_04,
       sl2.L_05,
       sl2.L_06,
       sl2.L_07,
       sl2.L_08,
       sl2.L_09,
       sl2.L_10,
       sl2.SubjectToPooling,
       sl2.SubjectToICP,
       sl2.SubjectToICPAssumption,
       sl2.DueDate,
       sl2.DateAdded,
       sl2.CATA_LOB,
       sl2.SourceSystem,
       sl2.Policy_Number,
       sl2.PaymentMethod,
       sl2.ICPPercentage,
       sl2.CommissionICPPercent,
       sl2.FETICPPercent,
       sl2.ReportingAmount_3 * -1,
       sl2.ReportingAmount_4 * -1,
       sl2.GeneralDesc,
       sl2.AUDIT_NBR,
       sl2.AT_RECON_ID,
       sl2.GD9,
       sl2.GD8,
       sl2.GD7
FROM Accounting.AT.SubLedger_Details AS sl2
WHERE sl2.AccountingTreatmentID IN ( '900513', '900512' )
      AND sl2.Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
      AND sl2.LegalEntity IN( 'ASC','AHC','AUC')
      AND sl2.SourceSystem = @SOURCESYSTEM
      AND sl2.GeneralDesc = 'eBao'
      AND sl2.AccountCode = '14001'
      AND sl2.AUDIT_NBR NOT IN
          (
              SELECT RDU.AUDIT_NBR COLLATE DATABASE_DEFAULT
              FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS RDU
              WHERE source_key = 17
                    AND ISNULL(is_procede, 0) = 0
                    AND accounting_period_date = @Period
                    AND RDU.GD1 = 'EBAO'
					AND (RDU.TRANS_REF1 LIKE '%_GSTREC'OR RIGHT(RDU.TRANS_REF1, 7) = '_GSTPAY'	OR  RIGHT(RDU.TRANS_REF1, 4) = '_PIA' OR (RIGHT(RDU.TRANS_REF1, 4) = '_CRN') OR (RIGHT(RDU.TRANS_REF1, 4) = '_DRN'))
          );

END
IF EXISTS(SELECT 1 FROM Accounting.at.SubLedger_Details SLD WHERE SLD.period =CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(NVARCHAR(6),@Period, 112),5,2)AS  VARCHAR(10))
				AND SLD.LegalEntity IN('ASC','APC')
				AND SLD.SourceSystem = @SOURCESYSTEM
				AND SLD.GeneralDesc = 'eBao'
				AND AccountingTreatmentID IN ('900523', '900524')
				)
BEGIN 

INSERT INTO Accounting.at.SubLedger_Details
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
    DueDate,
    DateAdded,
    CATA_LOB,
    SourceSystem,
    Policy_Number,
    PaymentMethod,
    ICPPercentage,
    CommissionICPPercent,
    FETICPPercent,
    ReportingAmount_3,
    ReportingAmount_4,
    GeneralDesc,
    AUDIT_NBR,
    AT_RECON_ID,
    GD9,
    GD8,
    GD7
)
--Interfund GL entries - to capture OIF paid Claims on behalf of SIF
SELECT sl2.AccountingTreatmentID,
       sl2.Period,
       CASE WHEN sl2.AccountCode NOT IN ('14001','70301') THEN '26418'
	       ELSE sl2.AccountCode END AS AccountCode,
       sl2.TransactionDate,
       sl2.Amount * -1,
       CASE
           WHEN sl2.DebitCredit = 'C' THEN
               'D'
           WHEN sl2.DebitCredit = 'D' THEN
               'C'
       END AS DebitCredit,
       sl2.ConversionCode,
       sl2.ConversionRate,
       sl2.OtherAmount * -1,
       sl2.JournalType,
       sl2.JournalSource,
       sl2.TransactionReference,
       sl2.Description,
       sl2.LegalEntity,
       sl2.L_01,
       sl2.L_02,
       sl2.L_03,
       sl2.L_04,
       sl2.L_05,
       sl2.L_06,
       sl2.L_07,
       sl2.L_08,
       sl2.L_09,
       sl2.L_10,
       sl2.SubjectToPooling,
       sl2.SubjectToICP,
       sl2.SubjectToICPAssumption,
       sl2.DueDate,
       sl2.DateAdded,
       sl2.CATA_LOB,
       sl2.SourceSystem,
       sl2.Policy_Number,
       sl2.PaymentMethod,
       sl2.ICPPercentage,
       sl2.CommissionICPPercent,
       sl2.FETICPPercent,
       sl2.ReportingAmount_3 * -1,
       sl2.ReportingAmount_4 * -1,
       sl2.GeneralDesc,
       sl2.AUDIT_NBR,
       sl2.AT_RECON_ID,
       sl2.GD9,
       sl2.GD8,
       sl2.GD7
FROM Accounting.AT.SubLedger_Details AS sl2
WHERE sl2.AccountingTreatmentID IN ('900523', '900524')
      AND sl2.Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
      AND sl2.LegalEntity = 'ASC'
      AND sl2.SourceSystem = @SOURCESYSTEM
      AND sl2.GeneralDesc = 'EBAO'
      AND sl2.AccountCode IN ('70301','14001','10711','10712','10713','10715','10725','10719','10720','10724')
      AND sl2.AUDIT_NBR  IN
          (
              SELECT RDA.AuditNumber COLLATE DATABASE_DEFAULT
              FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS RDA
              WHERE RDA.source_key = 17
                    AND ISNULL(RDA.is_procede, 0) = 0
                    AND RDA.accounting_period_date = @Period
                    AND RDA.GD1 = 'EBAO'
                    AND [RDA].[L01] = 'ASC'
					AND RIGHT(RDA.TRANS_REF1,7) = '_INTFND' 
          )
UNION ALL
--Interfund GL entries - to reflect SIF owe to OIF for Claims paid on behalf
SELECT sl2.AccountingTreatmentID,
       sl2.Period,
       CASE WHEN sl2.AccountCode NOT IN ('14001','70301') THEN '26418'
	        ELSE sl2.AccountCode END AS AccountCode,
       sl2.TransactionDate,
       sl2.Amount,
       sl2.DebitCredit,
       sl2.ConversionCode,
       sl2.ConversionRate,
       sl2.OtherAmount,
       sl2.JournalType,
       sl2.JournalSource,
       sl2.TransactionReference,
       sl2.Description,
       sl2.LegalEntity,
       sl2.L_01,
       sl2.L_02,
       sl2.L_03,
       sl2.L_04,
       sl2.L_05,
       sl2.L_06,
       sl2.L_07,
       sl2.L_08,
       sl2.L_09,
       CASE WHEN  L_10 LIKE 'SIF%'  THEN REPLACE(sl2.L_10,'SIF','OIF')  
	        WHEN  L_10 LIKE 'OIF%'  THEN REPLACE(sl2.L_10,'OIF','SIF')  
			END AS L_10,
       sl2.SubjectToPooling,
       sl2.SubjectToICP,
       sl2.SubjectToICPAssumption,
       sl2.DueDate,
       sl2.DateAdded,
       sl2.CATA_LOB,
       sl2.SourceSystem,
       sl2.Policy_Number,
       sl2.PaymentMethod,
       sl2.ICPPercentage,
       sl2.CommissionICPPercent,
       sl2.FETICPPercent,
       sl2.ReportingAmount_3 ,
       sl2.ReportingAmount_4 ,
       sl2.GeneralDesc,
       sl2.AUDIT_NBR,
       sl2.AT_RECON_ID,
       sl2.GD9,
       sl2.GD8,
       sl2.GD7
FROM Accounting.AT.SubLedger_Details AS sl2
WHERE sl2.AccountingTreatmentID IN ('900523', '900524')
      AND sl2.Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
                       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
      AND sl2.LegalEntity = 'ASC'
      AND sl2.SourceSystem = @SOURCESYSTEM
      AND sl2.GeneralDesc = 'EBAO'
      AND sl2.AccountCode IN('70301','14001','10711','10712','10713','10715','10725','10719','10720','10724')
      AND sl2.AUDIT_NBR  IN
          (
              SELECT RDA.AuditNumber COLLATE DATABASE_DEFAULT
              FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS RDA
              WHERE RDA.source_key = 17
                    AND ISNULL(RDA.is_procede, 0) = 0
                    AND RDA.accounting_period_date = @Period
                    AND RDA.GD1 = 'EBAO'
                    AND [RDA].[L01] = 'ASC'
					AND RIGHT(RDA.TRANS_REF1,7) = '_INTFND' 
          );
END
	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	SET @v_process_end_datetime = CURRENT_TIMESTAMP

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter=@SOURCESYSTEM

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
	@ps_parameter=@SOURCESYSTEM
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH


