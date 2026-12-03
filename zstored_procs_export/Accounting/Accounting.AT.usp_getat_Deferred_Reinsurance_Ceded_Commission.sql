-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_Deferred_Reinsurance_Ceded_Commission

CREATE PROC at.usp_getat_Deferred_Reinsurance_Ceded_Commission  @SrcSystem VARCHAR(25)

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Apr 23 2025 
-- Description: 	usp_getat_Deferred_Reinsurance_Ceded_Commissionusp_getat_Deferred_Reinsurance_Ceded_Commission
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
SELECT  AM.AccountingTreatmentID ,CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(nvarchar(6),@Period , 112),5,2)AS  VARCHAR(10))  AS Period, 
                            AM.AccountCode ,
                            CONVERT(VARCHAR(8), @Period, 112) AS TransactionDate,
                            --RDU.PREMIUMUSD * AM.Multiplier Amount ,
							(RDU.[TRANSACTION_AMOUNT__USD_]*0.25) * AM.Multiplier Amount ,
                            AM.CreditDebit AS DebitCredit ,
                            AM.ContraCreditDebit ,
                            NULL AS ConversionRate ,
                            CONVERT(VARCHAR(5), UPPER(ORGCUR.ORIG_CURR_CD)) AS ConversionCode ,
                            --RDU.PREMIUM * AM.Multiplier otheramount ,
							(RDU.[TRANSACTION_AMOUNT]*0.25) * AM.Multiplier otheramount ,
                            CASE WHEN DATEPART(MM,@Period) = 12 THEN AM.JournalTypeYE ELSE AM.JournalType END AS JournalType ,
                            AM.JournalSource ,
                            AM.TransactionReference ,
                            CASE WHEN RC.REV_CD_CD <> 'PRM'
                                 THEN ATC.[AccountDescription] COLLATE Latin1_General_CI_AI   -- AM.[Description]
                                      --+ '-' + RC.REV_CD_CD
                                 ELSE ATC.[AccountDescription]   -- AM.[Description]
                            END AS DESCRIPTION ,
                            CONVERT(VARCHAR(10), UPPER(RDU.MBU)) AS LegalEntity ,
                            ISNULL(L01, '') AS L01 ,
                            ISNULL(L02, '') AS L02 ,
                            ISNULL(L03, '') AS L03 ,
                            ISNULL(L04, '') AS L04 ,
                            ISNULL(L05, '') AS L05 ,
                            ISNULL(L06, '') AS L06 ,
                            ISNULL(L07, '') AS L07 ,
                            ISNULL(L08, '') AS L08 ,
                            ISNULL(L09, '') AS L09 ,
                            ISNULL(L10, '') AS L10 ,
                            0 SubjectToPooling ,
                            0 SubjectToICP ,
                            0 SubjectToICPAssumption ,
                            GETDATE() AS dateadded ,
                            AM.PolicySource AS SourceSystem ,
                            LKP.Bank_Loan_Reference_Number AS PLCY_NBR,  --Buzz ask got mortagae Insurance --MPD.PLCY_NBR ,
                            TRANSACTIONICP ,
                            CommissionICP ,
                            FetICP ,
                            --( (RDU.PREMIUM * AM.Multiplier) * RPTCURR1 ) AS ReportingAmount_3 ,
                            --( (RDU.PREMIUM * AM.Multiplier) * RPTCURR2 ) AS ReportingAmount_4 , 
							( ((RDU.[TRANSACTION_AMOUNT]*0.25) * AM.Multiplier)  ) AS ReportingAmount_3 ,
							NULL AS ReportingAmount_4 ,
                            case when GD1 is null then '' else GD1 end AS GeneralDesc ,
                            0 AS AUDIT_NBR ,   -- RDU.AUDIT_NBR ,  null values
                            GD8 as GD8 ,
                            NULL AS GD9,
							CASE WHEN MPD.policy_source = 'PREMIUM' AND RDU.L01 = 'AHC' THEN RIGHT(mpd.MSTR_PLCY_CD_2,3) ELSE NULL END  AS GD7
FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
                            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON MPD.BE_ID = RDU.DIRECT_MSTR_PLCY_OID
                            INNER JOIN EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE  LKP  ON LKP.[policy]=cast(MPD.PLCY_NBR as varchar(32))
							LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH_EDW AB ON AB.BE_ID = RDU.TXN_BRCH_OID
                            --LEFT OUTER JOIN EDW_PREPROD.cognos.att_transaction_insurer ATI ON ATI.OLD_BE_ID = RDU.TRANSACTION_INSURER_OID
                            LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
                            LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AP ON MPD.MSTR_PLCY_CD = AP.MSTR_PLCY_CD AND MPD.POLICY_SOURCE = AP.POLICY_SOURCE
                            LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE ON APAE.PLCY_NBR = AP.PLCY_NBR COLLATE Latin1_General_CI_AI
                            INNER JOIN [DM_DataStandard].[Genius].[LegalEntityMapSunGL] LE_Map ON --LE_Map.LegalEntityCode = ATI.TRANSACTION_INSURER_CODE COLLATE Latin1_General_CI_AI
                                                               LE_Map.BranchCode = CASE
                                                              WHEN ISNULL(AP.AwwFlag,
                                                              'N') = 'Y'
                                                              AND AP.MasterAffiliateFlag IN (
                                                              'A', 'S' )
                                                              THEN APAE.AFFILIATE_BRANCH_CD COLLATE Latin1_General_CI_AI
                                                              ELSE AB.TXN_BRCH_CD
                                                              END COLLATE Latin1_General_CI_AI
                            OUTER APPLY EDW_PREPROD.[dbo].[GET_COMMISSION_ICP](LE_Map.LegalEntityCode,
                                                              @SrcSystem,
                                                              MPD.RISK_LOC_CTRY_NAME,
                                                              MPD.UW__1,
                                                              MPD.[INCEPT__1])
                            INNER JOIN EDW_PREPROD.dbo.ATT_REV_CD_EDW RC ON RC.BE_ID = RDU.REV_CD_OID
                            INNER JOIN at.UTF_Get_AT_Meta(900618, @SrcSystem) AM ON AM.LegalEntity COLLATE Latin1_General_CI_AI = RDU.MBU 
							JOIN EDW_PREPROD.dbo.ATT_TXN_TYPE_EDW tt ON rdu.TXN_TYPE_OID = tt.BE_ID
							INNER JOIN [AT].[AccountingTreatmentControl] ATC ON ATC.AccountingTreatmentID=AM.AccountingTreatmentID and ATC.AccountCode=AM.AccountCode COLLATE Latin1_General_CI_AI
WHERE --RDU.PREMIUM                <> 0  
	tt.TXN_TYPE_CD = 'prm_hk_novation'
   AND mpd.policy_source =@SrcSystem
   AND AB.END_DATE                = '12/31/9999'
   --AND ATI.END_DATE               = '12/31/9999'
   AND RDU.accounting_period_date = @PERIOD  AND AP.END_DATE='12/31/9999'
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
