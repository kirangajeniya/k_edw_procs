-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_IBNR_monthly_Direct_ulae



CREATE PROC [AT].[usp_getat_IBNR_monthly_Direct_ulae] 
--@SrcSystem VARCHAR(25)

----------------------------------------------------------------------------
-- Author: 	    Faisal Razzaq
-- Date: 	    11/03/2020
-- Description: 	usp_getat_monthly_ulae_ibnr to load the IBNR ULAE Direct data in to Subledger staging table 
--                  AT_ID 900036       --    Monthly IBNR ULAE Direct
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
	@Period datetime =   at.get_accounting_period(),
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

 ;WITH fx_rates_all
	AS 
	(
	SELECT	m.* ,
			CAST(m.exchangerate *(1/sgd.exchangeRate) AS DECIMAL(15,8)) AS fx_to_sgd,
			CAST(m.exchangerate *(1/hkd.exchangeRate) AS DECIMAL(15,8)) AS fx_to_hkd,
			CAST(m.exchangerate *(1/aud.exchangeRate) AS DECIMAL(15,8)) AS fx_to_aud
	FROM	EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES m
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES sgd ON sgd.Joinmonth = m.Joinmonth AND sgd.CurrencyCode = 'SGD'
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES hkd ON hkd.Joinmonth = m.Joinmonth AND hkd.CurrencyCode = 'HKD'
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES aud ON aud.Joinmonth = m.Joinmonth AND aud.CurrencyCode = 'AUD'
	WHERE	m.JoinMonth = CONVERT(VARCHAR(7),@Period,111)
	)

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
                                 
                SUM(ISNULL( sub.ReportingAmount_3 ,0))				
                 AS ReportingAmount_3 ,
				 
                SUM(ISNULL( sub.ReportingAmount_4,0))   AS 	 ReportingAmount_4  ,
                GeneralDesc ,               
                sub.AUDIT_NBR ,
                CAST(sub.AccountingTreatmentID AS VARCHAR(26)) + '_' 
				+ CAST(DENSE_RANK() OVER ( ORDER BY AccountingTreatmentID , Period ,  TransactionReference , TransactionDate , ConversionCode , ConversionRate , JournalType , JournalSource , [DESCRIPTION] , LegalEntity , SubjectToPooling , SubjectToICP , SourceSystem , sub.L01 , L02 , L03 , L04 , L05 , L06 , L07 , L08 , L09 , L10 , GeneralDesc, sub.GD9 ,sub.GD8,
							--- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
                        sub.dateadded, sub.TRANSACTIONICP, sub.CommissionICP, sub.FetICP,  SubjectToICPAssumption,sub.DebitCredit ) AS VARCHAR(25))
                + '_' + sub.LegalEntity + '_' + RIGHT(sub.Period,2) AT_RECON_ID, sub.GD9,GD8 
        FROM    (
SELECT AM.AccountingTreatmentID
,       CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
        + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10)) AS Period
,       AM.AccountCode
,       CONVERT(VARCHAR(8), @Period, 112) AS TransactionDate
,       (ROUND((CASE WHEN ibnr.ULAE_AMT_OrigCur <> 0 AND ibnr.ReportingAmount_3 <> 0 AND ibnr.ULAE_AMT=0 THEN ibnr.ExchangeRate * ibnr.ULAE_AMT_OrigCur ELSE ibnr.ULAE_AMT END) * AM.Multiplier,2)) AS Amount
,       AM.CreditDebit AS DebitCredit
,       AM.ContraCreditDebit AS ContraCreditDebit
,       NULL AS ConversionRate
,       CONVERT(VARCHAR(5), UPPER(ibnr.OrigCurCode)) AS ConversionCode
,       (ROUND(ibnr.ULAE_AMT_OrigCur * AM.Multiplier,2)) AS OtherAmount
,       CASE WHEN DATEPART(MM, @Period) = 12 THEN AM.JournalTypeYE
             ELSE AM.JournalType
        END AS JournalType
,       AM.JournalSource
					 ,Case when IBNR.L01 in ('DPR','DCI','DCS') and AM.AccountCode='20351'   then '21415'   
					       when IBNR.L01 in ('DPR','DCI','DCS') and AM.AccountCode='50951'   then '51415'                    
							Else   AM.TransactionReference  collate Latin1_General_CI_AI
					  End as TransactionReference,  
					 Case when IBNR.L01 in ('DPR','DCI','DCS')    then   ibnr.Description                   
							Else AM.[Description] collate Latin1_General_CI_AI
					 End as [Description] 
,       ibnr.MBU AS LegalEntity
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
,       SubjectToPooling AS SubjectToPooling   -- Pooling Logic for Dragon
,       0 AS SubjectToICP
,       0 AS SubjectToICPAssumption
,       GETDATE() AS DateAdded
,       AM.PolicySource AS SourceSystem		
,       '' AS PLCY_NBR
,       0 AS TRANSACTIONICP
,       0 AS CommissionICP
,       0 AS FetICP
,       (ROUND(ISNULL(ibnr.ReportingAmount_3,0)  * AM.Multiplier,2)) AS ReportingAmount_3

,       ReportingAmount_4 AS ReportingAmount_4
,       ibnr.GD1 AS GeneralDesc
,       0 AS AUDIT_NBR
,       ISNULL(GD8, '') AS GD8
,       NULL AS GD9
FROM  (
SELECT Period, 
									PolicySource, 
									s.MBU AS LegalEntity,		
									LegalEntity AS SourceLegalEntity,
									FinProdGroup AS Description, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									--BM.BranchCode AS ANAL_T7,
									[ULAE_AMT],origcurcode,
									[ULAE_AMT_OrigCur], 
									PolicyYear,
									s.MBU,
									CASE WHEN s.L01 = 'USL'  and s.PolicyYear < 2010 and s.PolicySource ='DRAGON'
							        THEN 1 
							              ELSE  0
						            END	 as SubjectToPooling,
									ISNULL(L01,'') L01,
									ISNULL(L02,'') L02,
									ISNULL(L03,'') L03,
									ISNULL(L04,'') L04,
									ISNULL(L05,'') L05,
									ISNULL(L06,'') L06,
									ISNULL(L07,'') L07,
									ISNULL(L08,'') L08,
									ISNULL(L09,'') L09,
									ISNULL(L10,'') L10,
									ISNULL(GD1,'') GD1, 
									ISNULL(GD8,'') GD8,
							      ROUND(ISNULL(CASE WHEN s.L01 IN ('ASC','AHC','AOZ') THEN
														IIF(s.AwwFlag = 'N',ulaerpt1,
														CASE WHEN s.L01 = 'ASC' THEN fx.fx_to_sgd
															 WHEN s.L01 = 'AHC' THEN fx.fx_to_hkd
															 WHEN s.L01 = 'AOZ' THEN fx.fx_to_aud END * s.ULAE_AMT_OrigCur)  
									ELSE s.UlaeRpt1 END,0),2)  AS ReportingAmount_3,
									0 AS ReportingAmount_4,
									fx.exchangerate
								FROM   IBNR.dbo.ULAE_Monthly_SunGL_Staging s
								LEFT JOIN fx_rates_all fx ON fx.ISOCode = s.OrigCurCode  COLLATE DATABASE_DEFAULT  
								  --JOIN 
										--	(SELECT DISTINCT BranchCode,EDWBranchCode FROM DM_DataStandard.SunGL.BranchMap) BM
										--			ON BM.EdwBranchCode = ANAL_T7															   
					WHERE 
					--PolicySource = @SrcSystem
					Period = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
        + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
                  AND ( ULAE_AMT <> 0
                        OR ULAE_AMT_OrigCur <> 0
						OR s.UlaeRpt1 <> 0
                      )
)  ibnr	
                  INNER JOIN at.UTF_Get_AT_Meta_AllSources(900036) AM
                   ON AM.LegalEntity COLLATE Latin1_General_CI_AI = ibnr.MBU
				   AND ibnr.PolicySource COLLATE DATABASE_DEFAULT  = am.PolicySource COLLATE DATABASE_DEFAULT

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
				 sub.dateadded, sub.GD8  	
				 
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
	@ps_parameter='All Sources'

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
	@ps_parameter='All Sources'
	
	EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH
