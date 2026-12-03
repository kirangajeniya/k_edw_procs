-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getAT_IBNR_Quarterly_ProfitSharing



--Branch : feature/MEI-248-JF-Integrate-IBNR-AT	

CREATE  proc [AT].[usp_getAT_IBNR_Quarterly_ProfitSharing]

----------------------------------------------------------------------------
-- Author: 			P Modem
-- Date: 		11/27/2020 
-- Description: 	[usp_Insert_Subledger_ProfitSharing_Quarterly] to load the IBNR Profit sharing data in to Subledger staging table 
--					AT_ID 900076 	----                  Currently this is only for USC/UDN for Dragon
----------------------------------------------------------------------------'

	as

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
	@Period datetime = at.get_accounting_period(),--'09/01/2020' ,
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

begin try
	BEGIN TRANSACTION

	 
----------------------------------------  Insert Quarterly Profit Sharing -------------------------------------------
----------------  Right now Profit Sharing will only use Legal Entity DNA  -------------------------------------------        

        insert  into [Accounting].[AT].[SubLedger_Details]
                ( [AccountingTreatmentID]
                , [Period]
                , [AccountCode]
                , [TransactionDate]
                , [Amount]
                , [DebitCredit]
                , [ConversionCode]
                , [ConversionRate]
                , [OtherAmount]
                , [JournalType]
                , [JournalSource]
                , [TransactionReference]
                , [Description]
                , [LegalEntity]
				,[L_01]
				,[L_02]
				,[L_03]
				,[L_04]
				,[L_05]
				,[L_06]
				,[L_07]
				,[L_10]
				  , [DueDate]
                , [DateAdded]
                , [CATA_LOB]
                , [SourceSystem]
				,GeneralDesc
                , [Policy_Number] 
				,SubjectToICP
				,SubjectToPooling
				,SubjectToICPAssumption
				,AUDIT_NBR
	         	,AT_RECON_ID  
                )
                select  admn.AccountingTreatmentID
                      , cast(datepart(year , ibnr.Period) as char(04)) + '0'
                        + replicate('0' ,
                                    2 - len(datepart(month , ibnr.Period)))
                        + cast(datepart(month , ibnr.Period) as char(02)) as AccountingPeriod
                      , admn.AccountCode as AccountCode
                      , convert(varchar(10) , getdate() , 112) as TransactionDate
                      , round(( ibnr.PROFITSHARINGAMT - ibnr.PSAMTLASTQUARTER )
                              * admn.Multiplier , 2) as Amount
                      , case when round(( ibnr.PROFITSHARINGAMT
                                          - ibnr.PSAMTLASTQUARTER ) , 2) > 0
                             then CreditDebit
                             else ContraCreditDebit
                        end as CreditDebit
                      , 'USD' as CurrencyCode -- This will always be USD for IBNR
                      , convert(decimal(10 , 8) , 1.00) as ConverstionRate -- This will always be 1 for IBNR
                      , round(( ibnr.PROFITSHARINGAMT - ibnr.PSAMTLASTQUARTER )
                              * admn.Multiplier , 2) as OtherAmount -- Same as above, no need to calculate currency exchange
                      , admn.JournalType
                      , admn.JournalSource
                      , 'IBNR' as TransactionReference
                      , 'Profit Sharing - Dragon' as Description
                      , ibnr.LegalEntity as LegalEntity     
					  , 'USP' as L01
					  ,  'NAD' as L02
					  , 'CCS0301' as L03
					  ,'' as L04
					  ,'' as L05					 
					  ,'UNYC' as L06
					   , case when FINANCIAL_PRODUCT_GRP ='PSYCH'
					  then '208ZZZ' when  FINANCIAL_PRODUCT_GRP ='PSYCHOLMM' then '211ZZZ'
					  else  '999ZZZ' end  as L07
					  ,ASLOB as L10
                      , null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
                      , getdate() as DateAdded
                      , 'C5' as CATA_LOB
                      , admn.SourceSystem as SourceSystem
					  , admn.SourceSystem as GeneralDesc
                      , null as Policy_Number
					  ,0 SubjectToICP
					  ,0 as SubjectToICPAssumption
				       ,0 as SubjectToPooling -- Because this is pooling, we hard code to 0, can't ever be subject to
					   ,0 as AUDIT_NBR
					   ,0 as AT_RECON_ID
                from    ( select    convert(varchar(10) , Accounting_Period , 112) Period
                                  , Accounting_Period
                                  , 'USC' as LegalEntity
                                  --, 'DNA' AS SourceLegalEntity
                                  , a.FINANCIAL_PRODUCT_GRP
                                  , case when a.FINANCIAL_PRODUCT_GRP is null
                                         then '  '
                                         when a.FINANCIAL_PRODUCT_GRP in (
                                              'MEDPL' , 'PSYCH' , 'LIFESCI' ,
                                              'MMLTC' ) then 110
                                         when a.FINANCIAL_PRODUCT_GRP in (
                                              'MEDIAOCC' , 'PGUOCC' ,
                                              'ALLIEDAPA' , 'GLHARTANC' ,
                                              'CASGLOCCS' , 'CASGLOCCB' ,
                                              'CASPROCCS' , 'CASPROCCB' ,
                                              'CASGLOCCSP' , 'CASGLOCCBP' ,
                                              'CASPROCCSP' , 'CASPROCCBP' )
                                         then 171
                                         when a.FINANCIAL_PRODUCT_GRP in (
                                              'CASDBAB' , 'CASFVWCB' ,
                                              'CASDBAS' , 'CASFVWCS' )
                                         then 340
                                         when a.FINANCIAL_PRODUCT_GRP in (
                                              'FIRES' , 'FIREB' ) then 10
                                         when a.FINANCIAL_PRODUCT_GRP in (
                                              'ALLIEDS' , 'ALLIEDB' ) then 20
                                         when a.FINANCIAL_PRODUCT_GRP in (
                                              'EARTHQS' , 'EARTHQB' ) then 120
                                         when a.FINANCIAL_PRODUCT_GRP in (
                                              'MACHINES' , 'MACHINEB' )
                                         then 270
                                         when a.FINANCIAL_PRODUCT_GRP in (
                                              'INLANDS' , 'INLANDB' ) then 90
                                         when a.FINANCIAL_PRODUCT_GRP in (
                                              'APDS' , 'APDB' ) then 212
                                         else 172
                                    end as ASLOB
                                  , cast(PROFIT_SHARING_Amount as decimal(19 ,
                                                              2)) as PROFITSHARINGAMT
                                  , cast(PROFIT_SHARING_AMT_LAST_QTR as decimal(19 ,
                                                              2)) as PSAMTLASTQUARTER
			--from SRC_DRW_DB.dbo.DW_PROFIT_SHARING_CALCS a 
                          from      [IBNR].[dbo].[DW_PROFIT_SHARING_CALCS] a
                          where     cast(datepart(year , Accounting_Period) as char(04))
                                    + '0' + replicate('0' ,
                                                      2 - len(datepart(month ,
                                                              Accounting_Period)))
                                    + cast(datepart(month , Accounting_Period) as char(02)) =  cast(datepart(year, @Period) as varchar(10)) + '0'
                   + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))-- Fact table	
                          
                        ) ibnr
                        join ( select   AT.AccountingTreatmentID
                                      , cnt.AccountCode
                                      , cnt.Multiplier
                                      , cnt.CreditDebit
                                      , cnt.ContraCreditDebit
                                      , 'USD' as CONVERSIONCODE
                                      , 1.00 as CONVERSIONRATE
                                      , cus.JournalType
                                      , cus.JournalTypeYE
                                      , cus.JournalSource
                                      , cus.SourceSystem
                                      , cnt.SunGardAccountCode
                                      , cus.TransactionReference
                                      , cus.LegalEntity as LegalEntity
                                      --, legal.EdwLegalEntityCode AS SourceLegalEntity
                               from     AT.AccountingTreatmentCustomizations cus
                                        --INNER JOIN DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
                                        --ON legal.LegalEntityCode = cus.LegalEntity
                                        inner join AT.AccountingTreatmentControl  cnt -- Load our accounting treatment
                                        on cus.AccountingTreatmentID = cnt.AccountingTreatmentID
                                           --AND cnt.LegalEntity = legal.LegalEntityCode
                                        inner join AT.AccountingTreatment  at -- Accounting Treatment
                                        on cnt.AccountingTreatmentID = at.AccountingTreatmentID
                               where    at.SubjectArea = 'IBNR'
                                        and cus.SourceSystem = 'DRAGON'
                                        and at.Treatment = 'Profit Sharing'
										and at.AccountingTreatmentid = 900076
                                        --AND legal.legalentitycode = 'DNA'
                                        --AND cnt.legalentity = 'DNA'
                                        --AND cus.Legalentity = 'DNA'
                             ) admn --  AccountingTreatmentid = 76
                        on ibnr.Legalentity = admn.LegalEntity
                           --AND ibnr.SourceLegalEntity = admn.SourceLegalEntity   
						
						set @v_rows_processed = rowcount_big()
	set @v_last_processed_audit_key = scope_identity()
	set @v_max_audit_key = isnull(@v_last_processed_audit_key,@v_max_audit_key)

	set @v_process_end_datetime = current_timestamp

	exec etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = null,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter= 'IBNR'

		commit transaction
	end try
	begin catch
		if @@trancount > 0
		rollback transaction ;

		set @v_process_end_datetime = current_timestamp
		set @v_error = error_number()
		set @v_error_severity = error_severity() ;
		set @v_error_state = error_state() ;

	set @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ isnull(cast(@v_from as varchar), 'NULL') + ' and '
		+ isnull(cast(@v_to as varchar), 'NULL') + ' .'

	exec etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter='IBNR'
		exec etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		set @v_user_message = @v_user_message + error_message() ;
		raiserror ( @v_user_message, @v_error_severity, @v_error_state )

	end catch
