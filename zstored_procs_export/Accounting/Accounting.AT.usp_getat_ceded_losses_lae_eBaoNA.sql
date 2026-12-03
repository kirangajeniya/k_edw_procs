-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_ceded_losses_lae_eBaoNA


CREATE   PROC [AT].[usp_getat_ceded_losses_lae_eBaoNA]  @SrcSystem VARCHAR(25)

----------------------------------------------------------------------------
-- Author: 			Sonal Pathak
-- Date: 			2025-10-14
-- Description: 	usp_getat_ceded_losses_lae_eBaoNA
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
                GD9,GD8,GD7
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
                + '_' + sub.LegalEntity + '_' + right(sub.Period,2) AT_RECON_ID, sub.GD9,sub.GD8,sub.GD7
        FROM    (
SELECT AM.AccountingTreatmentID
,       CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
        + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10)) AS Period
,       AM.AccountCode
,       CONVERT(VARCHAR(8), @Period, 112) AS TransactionDate
,       ((CAST(( ISNULL(CASE WHEN ACT2.BE_NAME IN ( 'Subrogation', 'Salvage' )
                           THEN RDC.TRAN_AMT_USD * -1
                           ELSE RDC.TRAN_AMT_USD
                      END, 0) ) AS DECIMAL(15, 3))) * AM.Multiplier) AS AMOUNT
,       AM.CreditDebit AS DebitCredit
,       AM.ContraCreditDebit AS ContraCreditDebit
,       NULL AS ConversionRate
,       CONVERT(Varchar(5),ORGCUR.ORIG_CURR_CD) AS ConversionCode
,       ((CAST(( ISNULL(CASE WHEN ACT2.BE_NAME IN ( 'Subrogation', 'Salvage' )
                           THEN RDC.TRN_AMT * -1
                           ELSE RDC.TRN_AMT
                      END, 0) ) AS DECIMAL(15, 3))) * AM.Multiplier) AS OTHERAMOUNT
,       CASE WHEN DATEPART(MM, @Period) = 12 THEN AM.JournalTypeYE
             ELSE AM.JournalType
        END AS JournalType
,       IIF(ISNULL(RDC.is_procede,0)=1,AM.JournalSource, REPLACE(AM.JournalSource,'PRO','PRM')) AS JournalSource
,       AM.TransactionReference
,       AM.[Description]
,	ISNULL(RDC.MBU,'') as LegalEntity
,	ISNULL(RDC.L01,'')	as L01
,	ISNULL(RDC.L02,'')	as L02
,	ISNULL(RDC.L03,'')	as L03
,	ISNULL(RDC.L04,'')	as L04
,	ISNULL(RDC.L05,'')	as L05
,	ISNULL(RDC.L06,'')	as L06
,	ISNULL(RDC.L07,'')	as L07
,	ISNULL(RDC.L08,'')	as L08
,	ISNULL(RDC.L09,'')	as L09
,	ISNULL(RDC.L10,'')	as L10
,       0 AS SubjectToPooling
,       0 AS SubjectToICP
,       0 AS SubjectToICPAssumption
,       GETDATE() AS DateAdded
,       AM.PolicySource AS SourceSystem
,       '' AS PLCY_NBR
,       RDC.TRANSACTIONICP AS TRANSACTIONICP
,       0 AS CommissionICP
,       0 AS FetICP
,       ((CAST(( ISNULL(CASE WHEN ACT2.BE_NAME IN ( 'Subrogation', 'Salvage' )
                           THEN RDC.TRN_AMT * -1 * RPTCURR1
                           ELSE RDC.TRN_AMT * RPTCURR1
                      END, 0) ) AS DECIMAL(15, 3))) * AM.Multiplier) AS ReportingAmount_3
,       ((CAST(( ISNULL(CASE WHEN ACT2.BE_NAME IN ( 'Subrogation', 'Salvage' )
                           THEN RDC.TRN_AMT * -1 * RPTCURR2
                           ELSE RDC.TRN_AMT * RPTCURR2
                      END, 0) ) AS DECIMAL(15, 3))) * AM.Multiplier) AS ReportingAmount_4
,	ISNULL(RDC.GD1,'')	as GeneralDesc
,       0 AS AUDIT_NBR
,       GD8 AS GD8
,       NULL AS GD9,
		CASE WHEN MPD.policy_source = 'PREMIUM' AND RDC.L01 = 'AHC' THEN RIGHT(mpd.MSTR_PLCY_CD_2,3) ELSE NULL END  AS GD7
FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD          LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC ON RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID          INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW MCE ON RDC.CLM_SECT_OID = MCE.BE_ID          INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT ON MT.BE_ID = RDC.POSTING_DAY__OID          LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID          LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2_EDW ACT2 ON ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID      LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_OUTSTANDING_PAYMENT AS aop ON aop.BE_ID = RDC.OUTSTANDING_PAYMENT_OID    LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AP ON MPD.MSTR_PLCY_CD = AP.MSTR_PLCY_CD AND MPD.POLICY_SOURCE = AP.POLICY_SOURCE          LEFT OUTER JOIN DM_DataStandard.SunGL.BusinessTypeMap BTM ON BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE COLLATE Latin1_General_CI_AI          LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE ON APAE.PLCY_NBR = AP.PLCY_NBR COLLATE Latin1_General_CI_AI          LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG_EDW ARF ON ARF.BE_ID = RDC.AMOUNT_RETAINED_FLAG_OID          INNER JOIN [DM_DataStandard].[Genius].[LegalEntityMapSunGL] LE_Map ON LE_Map.LegalEntityCode = RDC.TRANSACTION_INS_CD  COLLATE Latin1_General_CI_AI                                                                AND LE_Map.BranchCode = CASE                                                                WHEN ISNULL(AP.AwwFlag,                                                                'N') = 'Y'                                                                AND AP.MasterAffiliateFlag IN (                                                                'A', 'S' )                                                                THEN APAE.AFFILIATE_BRANCH_CD                                                                ELSE MPD.BRANCH_CD                                                                END    COLLATE Latin1_General_CI_AI          INNER JOIN at.UTF_Get_AT_Meta(900123, @SrcSystem) AM   ON AM.LegalEntity COLLATE Latin1_General_CI_AI = RDC.MBU	
WHERE   RDC.accounting_period_date = @Period          
AND (RDC.CLM_TXN_HDR LIKE 'PROCEDE-RIP%' OR (MCE.CLAIM_SOURCE IN ( 'EBAO NA') 
	AND RDC.RI_ATTACHMENT_SEQUENCE_OI = '508692' AND ISNULL(RDC.is_procede,0)=0 AND aop.BE_NAME ='Payment'))          
AND ( RDC.TRAN_AMT_USD <> 0                OR RDC.TRN_AMT <> 0              )          
AND MCE.CLAIM_SOURCE = 'EBAO NA'
AND MCE.CLM_MSTR_REF <> '-9999'          AND MCE.CLM_SECT <> '$NOOID'          AND ACT2.END_DATE = '12/31/9999'       
AND ACT2.CLM_MVMT_TYP2_CD <> '-9999'          AND ARF.BE_NAME = 'Not Retained'          AND ARF.END_DATE = '12/31/9999'                 
AND CASE  WHEN ACT2.BE_NAME  in ('Legal Expenses','Defense Expenses','Litigation Expenses','Indemnity Expenses erode limit' )  
	THEN 'Allocated Loss Adj. Expenses'  WHEN ACT2.BE_NAME  in ('Subrogation','Salvage')  THEN 'Indemnity'  ELSE ACT2.BE_NAME  END = 'Allocated Loss Adj. Expenses' 
AND AP.END_DATE='12/31/9999' AND  aop.END_DATE = '12/31/9999' 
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
				 sub.dateadded, sub.GD8,sub.GD7  HAVING  SUM(sub.Amount) <> 0;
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
