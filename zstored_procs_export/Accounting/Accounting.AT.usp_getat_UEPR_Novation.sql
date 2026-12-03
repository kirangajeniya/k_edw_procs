-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_UEPR_Novation



CREATE   PROC [AT].[usp_getat_UEPR_Novation]  @SrcSystem VARCHAR(25)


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

 INSERT  INTO at.SubLedger_Details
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
                  AS Amount , sub.DEBITCREDIT as DebitCredit ,  ConversionCode AS ConversionCode ,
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

 

SELECT AM.AccountingTreatmentID,
       CONVERT(VARCHAR(10), earn.MBU) AS LegalEntity,
       AM.AccountCode,
       earn.PolicySource,

    --CASE WHEN CAST([Premium (USD)] + (-1 * [Earned Premium (USD)]) AS DECIMAL(15, 2))  >= 0 THEN AM.CreditDebit ELSE  am.ContraCreditDebit END  AS DebitCredit,
	 CASE WHEN CAST( (-1 * [Earned Premium (USD)]) AS DECIMAL(15, 2))  >= 0 THEN AM.CreditDebit ELSE  am.ContraCreditDebit 
	 END  AS DebitCredit,
	 AM.CreditDebit ContraCreditDebit,
       
       NULL AS ConversionRate,
       CONVERT(VARCHAR(5), earn.OriginalCurrencyCode) ConversionCode,

      --- earn.USBusinessType,
	  CAST(CASE WHEN earn.PolicySource = 'PREMIUM' THEN IIF(CededPolicyNumber = 'Uncoded' OR (CededPolicyNumber != 'Uncoded' AND CededPolicyName IS NULL),0,1) 
								ELSE NULL END AS VARCHAR(1)) AS is_procede,
                           RiskLocationState,
       CONVERT(VARCHAR(1),'') as USBusinessType,
       CONVERT(VARCHAR(30),
               RTRIM(UPPER(CASE
                                WHEN UPPER(earn.[Product Department Code]) = 'P1' THEN earn.LOB_CD
                                ELSE UPPER(earn.[Product Department Code]) END))) AS LOBLkup,

       --earn.TransactionBranchCode,
	    Case
        When isNULL(AwwFlag,'N') = 'Y' And MasterAffiliateFlag IN('A','S')  Then AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
         Else TransactionBranchCode
         End TransactionBranchCode,

       --earn.AssumedDirectFlag AS RiskTypeLkup,
	   CONVERT(VARCHAR(1),'') AS RiskTypeLkup,

	   earn.TransactionASLOB,
       CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
       + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10)) AS Period,
       CONVERT(VARCHAR(8), @Period, 112) AS TransactionDate,

       --CAST([Premium (USD)] + (-1 * [Earned Premium (USD)]) AS DECIMAL(15, 2)) * AM.Multiplier AS Amount,
	   CAST((-1* [Earned Premium (USD)]) AS DECIMAL(15, 2)) * AM.Multiplier AS Amount,

       --CAST(earn.[Premium (Original)] + (-1 * earn.[Earned Premium (Original)]) AS DECIMAL(15, 2)) * AM.Multiplier AS OtherAmount,
	   CAST( ( -1*earn.[Earned Premium (Original)]) AS DECIMAL(15, 2)) * AM.Multiplier AS OtherAmount,

       --CAST((earn.[Premium (Original)] * earn.RPTCURR1) + (-1 * earn.[Earned Premium (RPTCURR1)]) AS DECIMAL(15, 2))  * AM.Multiplier AS ReportingAmount_3,
	   CAST( (-1* earn.[Earned Premium (RPTCURR1)]) AS DECIMAL(15, 2))  * AM.Multiplier AS ReportingAmount_3,

       --CAST((earn.[Premium (Original)] * earn.RPTCURR2) + (-1 * earn.[Earned Premium (RPTCURR2)]) AS DECIMAL(15, 2)) * AM.Multiplier AS ReportingAmount_4,
	   CAST(( -1*earn.[Earned Premium (RPTCURR2)]) AS DECIMAL(15, 2)) * AM.Multiplier AS ReportingAmount_4,

       0 SubjectToPooling,
       0 SubjectToICP,
       0 SubjectToICPAssumption,
	   CASE WHEN DATEPART(MM,@Period) =12 THEN
       AM.JournalTypeYE
	   ELSE AM.JournalType END AS JournalType,
       AM.JournalSource,
       AM.TransactionReference,
        CASE WHEN TransactionREVCD <> 'PRM'
                                 THEN AM.[Description] COLLATE Latin1_General_CI_AI
                                      + '-' + TransactionREVCD
                                 ELSE AM.[Description]
                            END AS DESCRIPTION ,

       --AWWFLAG,
	   isNULL(AwwFlag,'N') AwwFlag,

       --earn.ICPPercentage AS TRANSACTIONICP,
	   case when  ISNUMERIC(TransactionICP) = 1 then 
                                           CASE When cast(TransactionICP as decimal(20,2))= 0 Then NULL 
                                                   Else cast(TransactionICP as decimal(20,2)) 
                                           END
                                 else NULL end as TRANSACTIONICP,

       icp.CommissionICP,
       icp.FetICP,
       earn.MBU,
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
       GD1 AS GeneralDesc,
       GD8 AS GD8,
       NULL AS GD9,
       0 AS AUDIT_NBR,
       GETDATE() AS dateadded,
       AM.PolicySource AS SourceSystem,

       --earn.PolicyNumber AS PLCY_NBR,
	   CONVERT(VARCHAR(30),[Policy Number]) AS PLCY_NBR,

	   --earn.GD7
	   CAST(iif(earn.PolicySource = 'PREMIUM' AND TransactionInsurerCode = 'AWAS',RIGHT(PolicySectionDetailCode,3),NULL) AS VARCHAR(3)) AS GD7

from  (select * from Earnings.dbo.tbl_ep_gp nolock where LOB_CD='MMI_ARCH_HK' and [Product Department Code]='MIP') earn

 INNER JOIN [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal
    ON legal.LegalEntityCode = earn.TransactionInsurerCode COLLATE Latin1_General_CI_AI
   AND legal.BranchCode = earn.TransactionBranchCode COLLATE Latin1_General_CI_AI
 OUTER APPLY EDW_PREPROD.[dbo].[GET_COMMISSION_ICP](
                 legal.LegalEntityCode, earn.PolicySource, earn.RiskLocationCountry, CONVERT(VARCHAR(4),earn.YOA), earn.[Inception Date]) AS ICP  --CONVERT(VARCHAR(4),YOA) AS YOA
 INNER JOIN at.UTF_Get_AT_Meta(900502, @SrcSystem) AM
    ON AM.LegalEntity COLLATE Latin1_General_CI_AI = earn.MBU
WHERE earn.PolicySource                                                                                           = @SrcSystem
   AND REPLACE(earn.AdjAccountPeriod, '/', '0')                                                               <= CAST(DATEPART(YEAR, @period) AS VARCHAR(10)) + '0'
                                                                                                                 + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @period, 112), 5, 2) AS VARCHAR(10)) 
   AND earn.USBusinessType IS NOT NULL
   AND USBusinessType             
   != 'UNCODED'
   --AND (earn.AssumedDirectFlag) IS NOT NULL
   AND isnull(earn.AssumedDirectFlag,'') is NOT NULL

   AND ( CAST([Premium (USD)] + (-1 * [Earned Premium (USD)]) AS DECIMAL(15, 2))                               <> 0

      OR CAST(earn.[Premium (Original)] + (-1 * earn.[Earned Premium (Original)]) AS DECIMAL(15, 2))          <> 0

      OR CAST((earn.[Premium (Original)] * earn.RPTCURR1) + (-1 * earn.[Earned Premium (RPTCURR1)]) AS DECIMAL(15, 2)) <> 0
	 
      OR CAST((earn.[Premium (Original)] * earn.RPTCURR2) + (-1 * earn.[Earned Premium (RPTCURR2)]) AS DECIMAL(15, 2)) <> 0)
	   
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
				 sub.dateadded, sub.GD8,sub.GD7  	SET @v_rows_processed = ROWCOUNT_BIG()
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
