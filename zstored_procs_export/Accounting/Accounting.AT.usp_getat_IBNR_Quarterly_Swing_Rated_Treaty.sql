-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_IBNR_Quarterly_Swing_Rated_Treaty


 
CREATE      PROC at.usp_getat_IBNR_Quarterly_Swing_Rated_Treaty  

----------------------------------------------------------------------------
-- Author: 			Sekhar_Mandava
-- Date: 		Dec1 2020 
-- Description: 	at.usp_getat_IBNR_Quarterly_Swing_Rated_Treaty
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
					( [AccountingTreatmentID]
					,[Period]
					,[AccountCode]
					,[TransactionDate]
					,[Amount]
					,[DebitCredit]
					,[ConversionCode]
					,[ConversionRate]
					,[OtherAmount]
					,[JournalType]
					,[JournalSource]
					,[TransactionReference]
					,[Description] 
					,[LegalEntity]
					,[L_01]
					,[L_02]
					,[L_03]
					,[L_04]
					,[L_05]
					,[L_06]
					,[L_07]
					,[L_08]
					,[L_09]
					,[L_10]
					,[SubjectToPooling]  
					,SubjectToICP
					,SubjectToICPAssumption
					,[DateAdded]
					,[CATA_LOB]
					,[SourceSystem]
					,[Policy_Number]  
					,[ReportingAmount_3]
					,[ReportingAmount_4]
					,[GeneralDesc]   			   
					,AUDIT_NBR 
					,AT_RECON_ID
					--,GD9
					--,GD8
				
              )
      
	    SELECT 
		  admn.AccountingTreatmentID
		 ,Period
		 ,admn.AccountCode as AccountCode
		 ,Convert(Varchar(10), getdate(),112)  as TransactionDate
		 ,Round(cededpremiumchange * admn.Multiplier, 2) as Amount
		 ,CASE WHEN cededpremiumchange > 0 
					 THEN CreditDebit ELSE ContraCreditDebit 
		  END	as CreditDebit                      
		 ,origcurcode	as CurrencyCode -- This will always be USD for IBNR
		 ,null as ConverstionRate -- This will always be 1 for IBNR
		 ,Round(cededpremiumchangeorigcur * admn.Multiplier, 2)as OtherAmount -- Same as above, no need to calculate currency exchange
		 ,admn.JournalType  as JournalType                             
		 ,admn.JournalSource as JournalSource
		 
		 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							CASE admn.AccountCode
								When '23001' THEN '28315'
								When '40301' THEN '43015'
							END
							Else  'IBNR'
					  End as TransactionReference
					 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.finprodgroup 
							Else  'Swing Rated Treaty - IBNR '
					  End as Description
		  
 ,ibnr.mbu as LegalEntity             
 ,L01 as [L_01]
 ,L02 as [L_02]
 ,L03 as [L_03]
 ,L04 as [L_04]
 ,L05 as [L_05]
 ,L06 as [L_06]
 ,L07 as [L_07]
 ,L08 as [L_08]
 ,L09 as [L_09]
 ,L10 as [L_10] 
  ,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END as SubjectToPooling
		  ,0,0
		 ,GETDATE() As DateAdded	  
		 ,SUN_T2_Code as CATA_LOB      
		 ,admn.SourceSystem as SourceSystem
		 ,cast(' ' as varchar(75))  as Policy_Number      
 ,NULL AS [ReportingAmount_3]
 ,NULL AS [ReportingAmount_4]
 ,GD1 AS [GeneralDesc]    
 ,'',''
		        
	FROM (SELECT Period, 
						legal.legalEntityCode									as LegalEntity, 
						InsurerCode												as SourceLegalEntity,
						finprodgroup, 
						accidentyear,
						PolicyYear,
						branchcode branch,
						swingrated,						
						layernum layer_num,						
						treatylayer,
						cededpremiumchange	,
						cededpremiumchangeorigcur,
						 
						 	Sun_T2_Code,
						 		origcurcode,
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
				from IBNR.dbo.V_EDW_SUNGL_CEDED_ADJUSTMENTS  a -- Fact table	
				Join DM_DataStandard.SunGL.LegalEntityMap			legal     -- Map Legal Entity Codes between EDW & SunGL
						ON legal.EDWLegalEntityCode = InsurerCode
				WHERE (cededpremiumchange <> 0 OR cededpremiumchangeORIGCUR <> 0 )
							and PERIOD = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
        + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))
						  ) ibnr           
				JOIN (SELECT AT.AccountingTreatmentID, 
									cnt.AccountCode, 
									cnt.Multiplier, 
									cnt.CreditDebit, 
									cnt.ContraCreditDebit,
									cus.JournalType, 
									cus.JournalTypeYE, 
									cus.JournalSource, 
									cus.SourceSystem,
									cnt.SunGardAccountCode,
									cus.TransactionReference,
									cus.LegalEntity as LegalEntity		
								FROM  AT.AccountingTreatmentCustomizations cus
								--inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									---	ON legal.LegalEntityCode = cus.LegalEntity  	
								Inner Join  AT.AccountingTreatmentControl cnt						-- Load our accounting treatment
										on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
										--and    cnt.LegalEntity = legal.LegalEntityCode   
								inner join  AT.AccountingTreatment at                                  -- Accounting Treatment
										on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
								where  at.SubjectArea     = 'IBNR'
									AND cus.SourceSystem = 'DRAGON'	
									AND at.Treatment = 'Swing Rated Treaty' )  admn --  AccountingTreatmentid = 78
									
									ON ibnr.MBU = admn.LegalEntity		 
		and ibnr.GD1 = admn.SourceSystem
		Where (cededpremiumchange <> 0 OR cededpremiumchangeORIGCUR <> 0 )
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
	@ps_parameter='IBNR_AT'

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
	@ps_parameter='IBNR_AT'
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH
