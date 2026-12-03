-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_monthly_gross_ibnr

CREATE PROC at.usp_getat_monthly_gross_ibnr  @SrcSystem VARCHAR(25)

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Dec  4 2017 
-- Description: 	usp_getat_monthly_gross_ibnrusp_getat_monthly_gross_ibnr
-- Revision: 
----------------------------------------------------------------------------'

	AS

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
	BEGIN TRANSACTION

 INSERT INTO at.SubLedger_Details
              ( AccountingTreatmentID ,
                Period ,
                AccountCode ,
                TransactionDate ,
                Amount ,
                DebitCredit ,
                ConversionCode ,
                ConversionRate ,
                OtherAmount ,
                JournalType ,
                JournalSource ,
                TransactionReference ,
                Description ,
                LegalEntity ,
                L_01 ,
                L_02 ,
                L_03 ,
                L_04 ,
                L_05 ,
                L_06 ,
                L_07 ,
                L_08 ,
                L_09 ,
                L_10 ,
                SubjectToPooling ,
                SubjectToICP ,
                SubjectToICPAssumption ,
                --DueDate ,
                DateAdded ,
               -- CATA_LOB ,
                SourceSystem ,
                Policy_Number ,
               -- PaymentMethod ,
                ICPPercentage ,
                CommissionICPPercent ,
                FETICPPercent ,
                ReportingAmount_3 ,
                ReportingAmount_4 ,
                GeneralDesc ,			   
                AUDIT_NBR ,
                AT_RECON_ID ,
                GD9,GD8
              )
      
	   SELECT  AccountingTreatmentID ,
                Period ,
                AccountCode ,
                TransactionDate ,
                
                 SUM(sub.amount)
                  AS Amount , CASE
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
       END AS DebitCredit ,  ConversionCode AS ConversionCode ,
                NULL AS ConversionRate ,
                 
                 SUM(sub.OTHERAMOUNT)
                   AS OtherAmount ,
                JournalType ,
                JournalSource ,
                TransactionReference ,
                [DESCRIPTION] ,
                LegalEntity ,
                sub.L01 ,
                L02 ,
                L03 ,
                L04 ,
                L05 ,
                L06 ,
                L07 ,
                L08 ,
                L09 ,
                L10 ,
                SubjectToPooling ,
                SubjectToICP ,
                SubjectToICPAssumption ,
                sub.dateadded ,
                SourceSystem ,
                sub.PLCY_NBR ,
                sub.TRANSACTIONICP ,
                sub.CommissionICP ,
                sub.FetICP ,
                                 
                SUM(isnull( sub.ReportingAmount_3 ,0))				
                 AS ReportingAmount_3 ,
				 
                SUM(isnull( sub.ReportingAmount_4,0))   AS 	 ReportingAmount_4  ,
                GeneralDesc ,               
                sub.AUDIT_NBR ,
                CAST(sub.AccountingTreatmentID AS VARCHAR(26)) + '_' 
				+ CAST(DENSE_RANK() OVER ( ORDER BY AccountingTreatmentID , Period ,  TransactionReference , TransactionDate , ConversionCode , ConversionRate , JournalType , JournalSource , [DESCRIPTION] , LegalEntity , SubjectToPooling , SubjectToICP , SourceSystem , sub.L01 , L02 , L03 , L04 , L05 , L06 , L07 , L08 , L09 , L10 , GeneralDesc, sub.GD9 ,sub.GD8,
							--- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
                        sub.dateadded, sub.TRANSACTIONICP, sub.CommissionICP, sub.FetICP,  SubjectToICPAssumption,sub.DebitCredit ) AS VARCHAR(25))
                + '_' + sub.LegalEntity + '_' + right(sub.Period,2) AT_RECON_ID, sub.GD9,GD8 
        FROM    (
SELECT AM.AccountingTreatmentID
,       CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
        + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10)) AS Period
,       AM.AccountCode
,       CONVERT(VARCHAR(8), @Period, 112) AS TransactionDate
,       (Round(ibnr.GrossIBNRChange_Total * AM.Multiplier,2)) as Amount
,       AM.CreditDebit AS DebitCredit
,       AM.ContraCreditDebit AS ContraCreditDebit
,       NULL AS ConversionRate
,       CONVERT(VARCHAR(5), UPPER(ibnr.OrigCurCode)) AS ConversionCode
,       (Round(ibnr.GrossIBNRChange_Total_OrigCur * AM.Multiplier,2)) as OtherAmount
,       CASE WHEN DATEPART(MM, @Period) = 12 THEN AM.JournalTypeYE
             ELSE AM.JournalType
        END AS JournalType
,       AM.JournalSource
,       AM.TransactionReference
,       AM.[Description]
,       ibnr.LegalEntity AS LegalEntity
,       ISNULL(L01, '') AS L01
,       ISNULL(L02, '') AS L02
,       ISNULL(L03, '') AS L03
,       ISNULL(L04, '') AS L04
,       ISNULL(L05, '') AS L05
,       ISNULL(L06, '') AS L06
,       ISNULL(L07, '') AS L07
,       ISNULL(L08, '') AS L08
,       ISNULL(L09, '') AS L09
,       ISNULL(L10, '') AS L10
,       0 AS SubjectToPooling
,       0 AS SubjectToICP
,       0 AS SubjectToICPAssumption
,       GETDATE() AS DateAdded
,       AM.PolicySource AS SourceSystem		
,       '' AS PLCY_NBR
,       0 AS TRANSACTIONICP
,       0 AS CommissionICP
,       0 AS FetICP
,       (Round(IBNR.ReportingAmount_3  * AM.Multiplier,2))  AS ReportingAmount_3
,       0 AS ReportingAmount_4
,       ibnr.GD1 AS GeneralDesc
,       0 AS AUDIT_NBR
,       GD8
,       NULL AS GD9 
FROM  (
SELECT  Period
          ,       ibnr.PolicySource
          ,       ibnr.MBU AS LegalEntity
          ,       ibnr.MBU AS SourceLegalEntity
          ,       ibnr.Description AS [Description]
          ,       AccidentYear
          ,       AssumedDirectFlag
          ,       StateCode
          ,       TransactionASLOB
          ,       OrigCurCode
          ,       GrossIBNRChange_Total
          ,       GrossIBNRChange_Total_OrigCur
          ,       CededIBNRChange_Total
          ,       PolicyYear
          ,       ISNULL(L01, '') L01
          ,       ISNULL(L02, '') L02
          ,       ISNULL(L03, '') L03
          ,       ISNULL(L04, '') L04
          ,       ISNULL(L05, '') L05
          ,       ISNULL(L06, '') L06
          ,       ISNULL(L07, '') L07
          ,       ISNULL(L08, '') L08
          ,       ISNULL(L09, '') L09
          ,       ISNULL(L10, '') L10
          ,       ISNULL(GD1, '') GD1
          ,       ISNULL(GD8, '') GD8 ,GrossIBNRChangeRpt1 AS ReportingAmount_3
          FROM    IBNR.dbo.IBNR_Monthly_SunGL_Staging ibnr
          WHERE   ibnr.PolicySource = @SrcSystem
                  AND Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
        + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
                  AND ( GrossIBNRChange_Total <> 0
                        OR GrossIBNRChange_Total_OrigCur <> 0
                      )
                  AND LloydsFlag = 0
                  AND L01 NOT IN ( 'LSS', 'LSL' )
          UNION all 
          SELECT  Period
          ,       ibnr.PolicySource
          ,       ibnr.MBU AS LegalEntity
          ,       ibnr.MBU AS SourceLegalEntity
          ,       ibnr.Description AS [Description]
          ,       AccidentYear
          ,       AssumedDirectFlag
          ,       StateCode
          ,       TransactionASLOB
          ,       OrigCurCode
          ,       GrossIBNRChange_Total
          ,       GrossIBNRChange_Total_OrigCur
          ,       CededIBNRChange_Total
          ,       PolicyYear
          ,       ISNULL(L01, '') L01
          ,       ISNULL(L02, '') L02
          ,       ISNULL(L03, '') L03
          ,       ISNULL(L04, '') L04
          ,       ISNULL(L05, '') L05
          ,       ISNULL(L06, '') L06
          ,       ISNULL(L07, '') L07
          ,       ISNULL(L08, '') L08
          ,       ISNULL(L09, '') L09
          ,       ISNULL(L10, '') L10
          ,       ISNULL(GD1, '') GD1
          ,       ISNULL(GD8, '') GD8,GrossIBNRChangeRpt1 AS ReportingAmount_3
          FROM    IBNR.dbo.IBNR_Monthly_SunGL_Staging ibnr
          WHERE   ibnr.PolicySource = @SrcSystem
                  AND Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
        + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
                  AND ( GrossIBNRChange_Total <> 0
                        OR GrossIBNRChange_Total_OrigCur <> 0
                      )
                  AND USACompany <> 1
                  AND LloydsFlag = 1
                  AND L01 IN ( 'LSS', 'LSL' )
)  ibnr	
                  INNER JOIN at.UTF_Get_AT_Meta(900033, @SrcSystem) AM
                   ON AM.LegalEntity COLLATE Latin1_General_CI_AI = ibnr.LegalEntity
                  AND NULLIF(AM.SunGardAccountCode, '') IS NOT NULL

   ) AS sub 
        GROUP BY AccountingTreatmentID ,
                Period ,
                AccountCode,
                TransactionReference ,
                TransactionDate ,
                DebitCredit , 
                ConversionCode ,
                ConversionRate ,
                JournalType ,
                JournalSource ,
                [DESCRIPTION] ,
                LegalEntity ,
                SubjectToPooling ,
                SubjectToICP ,
                SourceSystem ,
                sub.L01 ,
                L02 ,
                L03 ,
                L04 ,
                L05 ,
                L06 ,
                L07 ,
                L08 ,
                L09 ,
                L10 ,
                GeneralDesc ,
                sub.GD9 ,
                sub.AUDIT_NBR ,
                sub.PLCY_NBR ,
                sub.TRANSACTIONICP ,
                sub.CommissionICP ,
                sub.FetICP ,                
                sub.ContraCreditDebit ,
                SubjectToICPAssumption,
				 sub.dateadded, sub.GD8  	SET @v_rows_processed = ROWCOUNT_BIG()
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
	@ps_parameter=@SrcSystem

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
	@ps_parameter=@SrcSystem
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH
