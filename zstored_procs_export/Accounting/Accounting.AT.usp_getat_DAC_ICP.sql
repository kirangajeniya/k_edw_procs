-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_DAC_ICP

CREATE PROC at.usp_getat_DAC_ICP  @SrcSystem VARCHAR(25)

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Aug 30 2017 
-- Description: 	usp_getat_DAC_ICPusp_getat_DAC_ICP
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
SELECT  c.AccountingTreatmentID ,
        s.Period ,
        CASE WHEN c.AccountCode = '290XX'
             THEN ICP.AccountCode COLLATE SQL_Latin1_General_CP1_CI_AS
             ELSE c.AccountCode
        END AS ACCOUNTCODE ,
        c.TRANSACTIONREFERENCE ,
        s.TRANSACTIONDATE ,
        CASE WHEN s.ACCOUNTINGTREATMENTID IN ( '900501', '900421' )
             THEN  ROUND(((s.Amount) * c.Multiplier * -1) * ICPPercentage * s.CommissionICPPercent, 3)
             ELSE  ROUND(((s.Amount) * c.Multiplier ) * ICPPercentage * s.CommissionICPPercent, 3)
        END AS AMOUNT ,
        CASE WHEN s.ACCOUNTINGTREATMENTID IN ( '900501', '900421' )
             THEN CASE WHEN s.AMOUNT * -1 > 0 THEN c.CREDITDEBIT
                       ELSE c.CONTRACREDITDEBIT
                  END
             ELSE CASE WHEN s.AMOUNT > 0 THEN c.CREDITDEBIT
                       ELSE c.CONTRACREDITDEBIT
                  END
        END AS DEBITCREDIT ,
        1 AS CONVERSIONRATE ,
        'USD' AS CONVERSIONCODE ,
        CASE WHEN s.ACCOUNTINGTREATMENTID IN ( '900501', '900421' )
             THEN  ROUND(((s.Amount) * c.Multiplier * -1) * ICPPercentage * s.CommissionICPPercent, 3)
             ELSE  ROUND(((s.Amount) * c.Multiplier ) * ICPPercentage * s.CommissionICPPercent, 3)
        END OTHERAMOUNT ,
        c.JOURNALTYPE ,
        c.JournalSource ,
        c.[Description] + ' - ' + c.SourceSystem AS Description ,
        CASE WHEN c.C_LEgalEntity = ''
             THEN CASE WHEN s.L_01 IN ( 'DCI', 'DCS', 'DPR' )
                            AND s.ICPPercentage = 0.70 THEN 'USC'
                       ELSE s.LegalEntity
                  END
             ELSE c.C_LEgalEntity
        END AS LegalEntity ,
        0 AS SubjectToPooling , /* Because this is ICP, we hard code to 0, can't ever be subject to */
        0 AS SubjectToICP , 
        0 AS SubjectToICPAssumption ,
        s.DueDate ,
        c.SourceSystem ,
        CASE WHEN c.C_LEgalEntity = ''
             THEN CASE WHEN ( ( s.SOURCESYSTEM IN ( 'DRAGON', 'IVOS' )
                                AND ( s.L_01 IN ( 'USL' )
                                      AND s.ICPPercentage = 0.63
                                    )
                              )
                              OR ( s.SOURCESYSTEM IN ( 'DRAGON', 'IVOS' )
                                   AND ( s.L_01 IN ( 'DCI', 'DCS', 'DPR' )
                                         AND s.ICPPercentage = 0.70
                                       )
                                 )
                            ) THEN 'USP'
                       ELSE ISNULL(s.L_01, '')
                  END
             ELSE c.C_LEgalEntity
        END AS L01 ,
        ISNULL(L_02, '') L02 ,
        ISNULL(L_03, '') L03 ,
        ISNULL(L_04, '') L04 ,
        ISNULL(L_05, '') L05 ,
        CASE WHEN c.C_LEgalEntity = '' THEN ISNULL(s.L_06, '')
             ELSE 'BBDA'
        END AS L06 ,
        ISNULL(L_07, '') L07 ,
        ISNULL(L_08, '') L08 ,
        ISNULL(L_09, '') L09 ,
        ISNULL(L_10, '') L10 ,
        GeneralDesc ,
        GD8 as GD8 ,
        CASE WHEN ( ( s.SOURCESYSTEM IN ( 'DRAGON', 'IVOS' )
                      AND ( s.L_01 IN ( 'USL' )
                            AND s.ICPPercentage = 0.63
                          )
                    )
                    OR ( s.SOURCESYSTEM IN ( 'DRAGON', 'IVOS' )
                         AND ( s.L_01 IN ( 'DCI', 'DCS', 'DPR' )
                               AND s.ICPPercentage = 0.70
                             )
                       )
                  ) THEN 'USP'
             ELSE ISNULL(s.L_01, '')
        END AS GD9 ,
        s.AUDIT_NBR ,
        s.Policy_Number as PLCY_NBR ,null as ContraCreditDebit,
        s.AT_RECON_ID as GD3, 
		 CASE WHEN s.ACCOUNTINGTREATMENTID IN ( '900501', '900421' )
             THEN  ROUND(((ReportingAmount_3) * c.Multiplier * -1) * ICPPercentage * s.CommissionICPPercent, 3)
             ELSE ROUND(((ReportingAmount_3) * c.Multiplier ) * ICPPercentage * s.CommissionICPPercent, 3)
        END   as ReportingAmount_3, CASE WHEN s.ACCOUNTINGTREATMENTID IN ( '900501', '900421' )
             THEN ROUND(((ReportingAmount_4) * c.Multiplier * -1) * ICPPercentage * s.CommissionICPPercent, 3)
             ELSE ROUND(((ReportingAmount_4) * c.Multiplier ) * ICPPercentage * s.CommissionICPPercent, 3)
        END   as ReportingAmount_4,
		null as TRANSACTIONICP,null as CommissionICP, null as FetICP, getdate() as dateadded
  FROM AT.SubLedger_Details s
 INNER JOIN AT.AccountingTreatment t /* Match based on the ICP treatment assocated with the Source Treatment					  */
    ON s.AccountingTreatmentID         = t.AccountingTreatmentID /* Match on ID of SubLedger */
 INNER JOIN (SELECT ctl.AccountingTreatmentID,
                    ctl.AccountCode,
                    ctl.Multiplier,
                    ctl.CreditDebit,
                    ctl.ContraCreditDebit,
                    C.JournalType,
                    C.JournalSource,
                    C.SourceSystem,
                    C.LegalEntity,
                    ctl.LegalEntity AS C_LEgalEntity,
                    C.TransactionReference,
                    C.Description
               FROM AT.AccountingTreatmentControl ctl
              INNER JOIN AT.AccountingTreatmentCustomizations c /* Journal Entry Customizations */
                 ON ctl.AccountingTreatmentID = C.AccountingTreatmentID /* Match on ICP Treatment's IDs */
              WHERE ctl.AccountingTreatmentID IN ( 900015 ) /* Hard coding to the ICP Treatments for Commission */
       ) c
    ON c.LegalEntity                   = s.LegalEntity
   AND s.SourceSystem                  = c.SourceSystem
 INNER JOIN EDW_PREPROD.dbo.LOOKUP_ICP_BDA ICP
    ON s.LegalEntity                   = ICP.MBU COLLATE SQL_Latin1_General_CP1_CI_AS
   AND s.L_01 COLLATE DATABASE_DEFAULT = ICP.L_01 COLLATE SQL_Latin1_General_CP1_CI_AS
WHERE s.Period               =CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
        + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
   AND s.SourceSystem         =  @SrcSystem
   AND s.JournalSource IN ( 'UEPR' ) /* Limit to Direct Premium to calc Commission ICP (based on Premium *.25) */
   AND LEFT(s.AccountCode, 1) = '4' /* Limit SubLeder source to one side of the C/D transaction */
   AND s.ICPPercentage IS NOT NULL 
   AND s.L_01 NOT IN ( 'AHC', 'BDA' )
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
				 sub.dateadded, sub.GD8  HAVING  SUM(sub.Amount) <> 0;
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
