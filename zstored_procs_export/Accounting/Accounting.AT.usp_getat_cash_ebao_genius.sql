-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_cash_ebao_genius

CREATE   PROC [AT].[usp_getat_cash_ebao_genius]  @SrcSystem VARCHAR(25)

	/*****************************************************************************
	**		Name:	[AT].[usp_getat_cash_ebao_genius]
	**		Desc:	Load cash treatment for ebao under genius source
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2025-08  Punna R     Initial Version
	******************************************************************************/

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

	IF @SrcSystem <> 'GENIUS'
	       RETURN
	IF NOT EXISTS(SELECT 1 FROM   EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT     AS RDA  
				   WHERE rda.accounting_period_date= @Period
				   AND RDA.POLICY_SOURCE = 'GENIUS'
				   AND GD1 = 'EBAO'
			       AND RDA.source_key = 17
				)
			RETURN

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
      
/* start - Identify the CLxxxxx trsactions */

	   SELECT  AccountingTreatmentID ,
                Period ,
                CASE WHEN AccountCode IN ('14201','10719') THEN '16715' ELSE AccountCode END AS AccountCode ,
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
                                 
                SUM(ISNULL( sub.ReportingAmount_3 ,0))				
                 AS ReportingAmount_3 ,
				 
                SUM(ISNULL( sub.ReportingAmount_4,0))   AS 	 ReportingAmount_4  ,
                GeneralDesc ,               
                sub.AUDIT_NBR ,
                CAST(sub.AccountingTreatmentID AS VARCHAR(26)) + '_' 
				+ CAST(DENSE_RANK() OVER ( ORDER BY AccountingTreatmentID , Period ,  TransactionReference , TransactionDate , ConversionCode , ConversionRate , JournalType , JournalSource , [DESCRIPTION] , LegalEntity , SubjectToPooling , SubjectToICP , SourceSystem , sub.L01 , L02 , L03 , L04 , L05 , L06 , L07 , L08 , L09 , L10 , GeneralDesc, sub.GD9 ,sub.GD8,
							--- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
                        sub.dateadded, sub.TRANSACTIONICP, sub.CommissionICP, sub.FetICP,  SubjectToICPAssumption,sub.DebitCredit ) AS VARCHAR(25))
                + '_' + sub.LegalEntity + '_' + RIGHT(sub.Period,2) AT_RECON_ID, sub.GD9,sub.GD8,sub.GD7
        FROM    (
SELECT  AM.AccountingTreatmentID ,CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(NVARCHAR(6),@Period, 112),5,2)AS  VARCHAR(10))  AS Period,                            CASE AM.accountcode  WHEN 'Multiple' THEN  atc.ACCT_CD ELSE AM.accountcode  COLLATE Latin1_General_CI_AI  END AS AccountCode ,                             CONVERT(VARCHAR(8), RDA.accounting_period_date, 112) AS TransactionDate,                             RDA.CLSD_AMT_USD * AM.Multiplier Amount ,                             AM.CreditDebit AS DebitCredit ,                             AM.ContraCreditDebit ,                             NULL AS ConversionRate ,        IIF(AM.accountcode <> 'Multiple',         ORGCUR.ORIG_CURR_CD COLLATE SQL_Latin1_General_CP1_CI_AS,         ISNULL(msg.CurrencyCode,ORGCUR.ORIG_CURR_CD)          ) AS ConversionCode,         IIF(AM.accountcode <> 'Multiple',         RDA.CLSD_AMT_ORIG * AM.Multiplier,         (CASE WHEN msg.CurrencyCode IS NULL THEN RDA.CLSD_AMT_ORIG            WHEN msg.CurrencyCode IN ('SGD','HKD','MYR') THEN RDA.CLSD_AMT_ORIG * RPTCURR1            WHEN msg.CurrencyCode = 'USD' THEN RDA.CLSD_AMT_USD         ELSE RDA.CLSD_AMT_ORIG END * AM.Multiplier )         ) AS otheramount,                      CASE WHEN DATEPART(MM,@Period) = 12 THEN AM.JournalTypeYE ELSE AM.JournalType END AS JournalType ,                             AM.JournalSource ,                             AM.TransactionReference ,                             AM.[Description]   AS DESCRIPTION ,                             CONVERT(VARCHAR(10), UPPER(RDA.MBU)) AS LegalEntity ,                             ISNULL(RDA.L01,'') AS L01 ,                             ISNULL(L02,'') AS L02 ,                             ISNULL(L03,'') AS L03 ,        ISNULL(L04,'') AS L04 ,                             ISNULL(L05,'') AS L05 ,                             ISNULL(L06,'') AS L06 ,                             ISNULL(L07,'') AS L07 ,                             ISNULL(L08,'') AS L08 ,                             ISNULL(L09,'') AS L09 ,                             ISNULL(L10,'') AS L10 ,                             0 SubjectToPooling ,                             0 SubjectToICP ,                             0 SubjectToICPAssumption ,                             GETDATE() AS dateadded ,                             AM.PolicySource AS SourceSystem ,                             MPD.PLCY_NBR ,                             TRANSACTIONICP ,                             NULL AS CommissionICP ,                             NULL AS FetICP ,                             ( (RDA.CLSD_AMT_orig * AM.Multiplier) * IIF((RDA.source_key=17 AND RDA.L01 = 'ALB'),NULL,RPTCURR1) ) AS ReportingAmount_3 ,                             ( (RDA.CLSD_AMT_orig* AM.Multiplier) * RPTCURR2 ) AS ReportingAmount_4 ,                                                        GD1 AS GeneralDesc ,                             RDA.auditnumber AS AUDIT_NBR ,                             GD8 AS GD8 ,                             NULL AS GD9,                             NULL AS GD7
FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT     AS RDA --CHECKd EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDA           
              INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT   AS MPD  ON MPD.BE_ID = RDA.DIRECT_MSTR_PLCY_OID AND MPD.END_DATE = '9999-12-31'                                 
			  INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW AS MT1  ON MT1.BE_ID = RDA.TXN_TYPE_OID AND MT1.END_DATE = '9999-12-31'           
			  LEFT  JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY  AS ORGCUR ON ORGCUR.BE_ID = RDA.ORIG_ORIG_CURR_OID AND ORGCUR.END_DATE = '9999-12-31'           
			  LEFT  JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW   AS ATC  ON ATC.BE_ID = RDA.ACCT_MSTR_OID AND ATC.END_DATE = '9999-12-31'           
			  INNER JOIN (SELECT AccountingTreatmentID,
									AccountCode,
									SunGardAccountCode,
									CreditDebit,
									ContraCreditDebit,
									Multiplier,
									LegalEntity,
									ControlL01,
									PolicySource,
									JournalType,
									JournalTypeYE,
									JournalSource,
									TransactionReference,
									Description,
									Frequency
									FROM at.UTF_Get_AT_Meta(900523, @SrcSystem)  
									UNION 
									SELECT 
									AccountingTreatmentID,
									'14001' AS AccountCode,
									SunGardAccountCode,
									CASE WHEN CreditDebit = 'C' THEN 'D' ELSE 'C' END CreditDebit,
									CASE WHEN ContraCreditDebit = 'D' THEN 'C' ELSE 'D' END ContraCreditDebit,
									-1*Multiplier AS Multiplier,
									LegalEntity,
									ControlL01,
									PolicySource,
									JournalType,
									JournalTypeYE,
									JournalSource,
									TransactionReference,
									Description,
									Frequency
									FROM at.UTF_Get_AT_Meta(900523, @SrcSystem)  
			             
						 )AS AM  ON AM.PolicySource COLLATE Latin1_General_CI_AI = RDA.POLICY_SOURCE                    AND ISNULL(NULLIF(AM.LegalEntity,''),RDA.MBU) COLLATE Latin1_General_CI_AI = RDA.MBU     
			  LEFT JOIN ( SELECT DISTINCT  source_key,Sun6_AccountCode,CurrencyCode FROM DM_DataStandard.eBao.map_sun6_glcodes) AS  msg ON ATC.ACCT_CD COLLATE Latin1_General_CI_AI = MSG.Sun6_AccountCode                    AND msg.source_key = RDA.source_key
WHERE   RDA.accounting_period_date = @PERIOD
		 AND (RDA.CLSD_AMT_ORIG <> 0  OR RDA.CLSD_AMT_USD <> 0)
			  AND mt1.TXN_TYPE_CD IN ('CSH')   
			  AND ATC.ACCT_CD <>'CEDCOM'
			  AND ATC.ACCT_CD <> 'RILAE'
			  AND ATC.MNR_AC_TYPE IN ('BNK') 
			  AND RDA.TransDesc <> 'BANK'
			  AND RDA.GROSS_RI_OID = '486622'
			  AND mpd.policy_source = @SrcSystem
			  AND RDA.POLICY_SOURCE = @SrcSystem
			  AND rda.GD1 = 'EBAO'
			  AND LegalEntity='ASC'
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
				 sub.dateadded, sub.GD8,sub.GD7  HAVING  SUM(sub.Amount) <> 0
/* end - Identify the CLxxxxx trsactions */

UNION 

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
                                 
                SUM(ISNULL( sub.ReportingAmount_3 ,0))				
                 AS ReportingAmount_3 ,
				 
                SUM(ISNULL( sub.ReportingAmount_4,0))   AS 	 ReportingAmount_4  ,
                GeneralDesc ,               
                sub.AUDIT_NBR ,
                CAST(sub.AccountingTreatmentID AS VARCHAR(26)) + '_' 
				+ CAST(DENSE_RANK() OVER ( ORDER BY AccountingTreatmentID , Period ,  TransactionReference , TransactionDate , ConversionCode , ConversionRate , JournalType , JournalSource , [DESCRIPTION] , LegalEntity , SubjectToPooling , SubjectToICP , SourceSystem , sub.L01 , L02 , L03 , L04 , L05 , L06 , L07 , L08 , L09 , L10 , GeneralDesc, sub.GD9 ,sub.GD8,
							--- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
                        sub.dateadded, sub.TRANSACTIONICP, sub.CommissionICP, sub.FetICP,  SubjectToICPAssumption,sub.DebitCredit ) AS VARCHAR(25))
                + '_' + sub.LegalEntity + '_' + RIGHT(sub.Period,2) AT_RECON_ID, sub.GD9,sub.GD8,sub.GD7
        FROM    (
SELECT  AM.AccountingTreatmentID ,CAST(DATEPART(YEAR,@Period) AS  VARCHAR(10)) +'0' + CAST(SUBSTRING(CONVERT(NVARCHAR(6),@Period, 112),5,2)AS  VARCHAR(10))  AS Period,                            CASE AM.accountcode  WHEN 'Multiple' THEN  atc.ACCT_CD ELSE AM.accountcode  COLLATE Latin1_General_CI_AI  END AS AccountCode ,                             CONVERT(VARCHAR(8), RDA.accounting_period_date, 112) AS TransactionDate,                             RDA.CLSD_AMT_USD * AM.Multiplier Amount ,                             AM.CreditDebit AS DebitCredit ,                             AM.ContraCreditDebit ,                             NULL AS ConversionRate ,        IIF(AM.accountcode <> 'Multiple',         ORGCUR.ORIG_CURR_CD COLLATE SQL_Latin1_General_CP1_CI_AS,         ISNULL(msg.CurrencyCode,ORGCUR.ORIG_CURR_CD)          ) AS ConversionCode,         IIF(AM.accountcode <> 'Multiple',         RDA.CLSD_AMT_ORIG * AM.Multiplier,         (CASE WHEN msg.CurrencyCode IS NULL THEN RDA.CLSD_AMT_ORIG            WHEN msg.CurrencyCode IN ('SGD','HKD','MYR') THEN RDA.CLSD_AMT_ORIG * RPTCURR1            WHEN msg.CurrencyCode = 'USD' THEN RDA.CLSD_AMT_USD         ELSE RDA.CLSD_AMT_ORIG END * AM.Multiplier )         ) AS otheramount,                      CASE WHEN DATEPART(MM,@Period) = 12 THEN AM.JournalTypeYE ELSE AM.JournalType END AS JournalType ,                             AM.JournalSource ,                             AM.TransactionReference ,                             AM.[Description]   AS DESCRIPTION ,                             CONVERT(VARCHAR(10), UPPER(RDA.MBU)) AS LegalEntity ,                             ISNULL(RDA.L01,'') AS L01 ,                             ISNULL(L02,'') AS L02 ,                             ISNULL(L03,'') AS L03 ,        ISNULL(L04,'') AS L04 ,                             ISNULL(L05,'') AS L05 ,                             ISNULL(L06,'') AS L06 ,                             ISNULL(L07,'') AS L07 ,                             ISNULL(L08,'') AS L08 ,                             ISNULL(L09,'') AS L09 ,                             ISNULL(L10,'') AS L10 ,                             0 SubjectToPooling ,                             0 SubjectToICP ,                             0 SubjectToICPAssumption ,                             GETDATE() AS dateadded ,                             AM.PolicySource AS SourceSystem ,                             MPD.PLCY_NBR ,                             TRANSACTIONICP ,                             NULL AS CommissionICP ,                             NULL AS FetICP ,                             ( (RDA.CLSD_AMT_orig * AM.Multiplier) * IIF((RDA.source_key=17 AND RDA.L01 = 'ALB'),NULL,RPTCURR1) ) AS ReportingAmount_3 ,                             ( (RDA.CLSD_AMT_orig* AM.Multiplier) * RPTCURR2 ) AS ReportingAmount_4 ,                                                        GD1 AS GeneralDesc ,                             RDA.auditnumber AS AUDIT_NBR ,                             GD8 AS GD8 ,                             NULL AS GD9,                             NULL AS GD7
FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT     AS RDA --CHECKd EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING  RDA           
              INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT   AS MPD  ON MPD.BE_ID = RDA.DIRECT_MSTR_PLCY_OID AND MPD.END_DATE = '9999-12-31'                                 
			  INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW AS MT1  ON MT1.BE_ID = RDA.TXN_TYPE_OID AND MT1.END_DATE = '9999-12-31'           
			  LEFT  JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY  AS ORGCUR ON ORGCUR.BE_ID = RDA.ORIG_ORIG_CURR_OID AND ORGCUR.END_DATE = '9999-12-31'           
			  LEFT  JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW   AS ATC  ON ATC.BE_ID = RDA.ACCT_MSTR_OID AND ATC.END_DATE = '9999-12-31'           
			  INNER JOIN (SELECT AccountingTreatmentID,
									AccountCode,
									SunGardAccountCode,
									CreditDebit,
									ContraCreditDebit,
									Multiplier,
									LegalEntity,
									ControlL01,
									PolicySource,
									JournalType,
									JournalTypeYE,
									JournalSource,
									TransactionReference,
									Description,
									Frequency
									FROM at.UTF_Get_AT_Meta(900523, @SrcSystem)  
									UNION 
									SELECT 
									AccountingTreatmentID,
									'14001' AS AccountCode,
									SunGardAccountCode,
									CASE WHEN CreditDebit = 'C' THEN 'D' ELSE 'C' END CreditDebit,
									CASE WHEN ContraCreditDebit = 'D' THEN 'C' ELSE 'D' END ContraCreditDebit,
									-1*Multiplier AS Multiplier,
									LegalEntity,
									ControlL01,
									PolicySource,
									JournalType,
									JournalTypeYE,
									JournalSource,
									TransactionReference,
									Description,
									Frequency
									FROM at.UTF_Get_AT_Meta(900523, @SrcSystem)  
			             
						 )AS AM  ON AM.PolicySource COLLATE Latin1_General_CI_AI = RDA.POLICY_SOURCE                    AND ISNULL(NULLIF(AM.LegalEntity,''),RDA.MBU) COLLATE Latin1_General_CI_AI = RDA.MBU     
			  LEFT JOIN (SELECT DISTINCT  source_key,Sun6_AccountCode,CurrencyCode FROM DM_DataStandard.eBao.map_sun6_glcodes) AS  msg ON ATC.ACCT_CD COLLATE Latin1_General_CI_AI = MSG.Sun6_AccountCode                    AND msg.source_key = RDA.source_key
WHERE   RDA.accounting_period_date = @PERIOD
		 AND (RDA.CLSD_AMT_ORIG <> 0  OR RDA.CLSD_AMT_USD <> 0)
			  AND mt1.TXN_TYPE_CD IN ('CSH')   
			  AND ATC.ACCT_CD <>'CEDCOM'
			  AND ATC.ACCT_CD <> 'RILAE'
			  AND ATC.MNR_AC_TYPE IN ('BNK') 
			  AND RDA.TransDesc <> 'BANK'
			  AND RDA.GROSS_RI_OID = '486622'
			  --added the condition
			  AND mpd.policy_source = @SrcSystem
			  AND RDA.POLICY_SOURCE = @SrcSystem
			  AND rda.GD1 = 'EBAO'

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
