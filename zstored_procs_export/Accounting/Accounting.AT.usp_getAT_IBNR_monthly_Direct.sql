-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getAT_IBNR_monthly_Direct




--select * from Accounting.At.SubLedger_Details
--where Period =2020009

create   proc [AT].[usp_getAT_IBNR_monthly_Direct]

----------------------------------------------------------------------------
-- Author: 			P Modem
-- Date: 		10/07/2020 
-- Description: 	usp_getat_IBNR_monthly_Direct to load the IBNR Direct data in to Subledger staging table 
--					AT_ID 900033 	-- IBNR Gross monthly Direct
--					AT_ID 900035 	-- IBNR Ceded monthly Direct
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

	 

 insert into at.SubLedger_Details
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
                DateAdded ,
                SourceSystem ,
                Policy_Number ,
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
      
	   select  AccountingTreatmentID ,
                Period ,
                AccountCode ,
                TransactionDate ,
                
                 sum(sub.amount)
                  as Amount , case
           when sum(sub.Amount) > 0 then
               'D'
           when sum(sub.Amount) = 0 then
               case
                   when sum(sub.OtherAmount) > 0 then
                       'D'
                   when sum(sub.OtherAmount) = 0 then
                       case
                           when sum(ReportingAmount_3) > 0 then
                               'D'
                           when sum(isnull(ReportingAmount_3, 0)) = 0 then
                               case
                                   when sum(isnull(ReportingAmount_4, 0)) > 0 then
                                       'D'
                                   else
                                       'C'
                               end
                           else
                               'C'
                       end
                   else
                       'C'
               end
           else
               'C'
       end as DebitCredit ,  ConversionCode as ConversionCode ,
                null as ConversionRate ,
                 
                 sum(sub.OTHERAMOUNT)
                   as OtherAmount ,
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
                                 
                sum(isnull( sub.ReportingAmount_3 ,0))				
                 as ReportingAmount_3 ,
				 
                sum(isnull( sub.ReportingAmount_4,0))   as 	 ReportingAmount_4  ,
                GeneralDesc ,               
                sub.AUDIT_NBR ,
                cast(sub.AccountingTreatmentID as varchar(26)) + '_' 
				+ cast(dense_rank() over ( order by AccountingTreatmentID , Period ,  TransactionReference , TransactionDate , ConversionCode , ConversionRate , JournalType , JournalSource , [DESCRIPTION] , LegalEntity , SubjectToPooling , SubjectToICP , SourceSystem , sub.L01 , L02 , L03 , L04 , L05 , L06 , L07 , L08 , L09 , L10 , GeneralDesc, sub.GD9 ,sub.GD8,
							--- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
                        sub.dateadded, sub.TRANSACTIONICP, sub.CommissionICP, sub.FetICP,  SubjectToICPAssumption,sub.DebitCredit ) as varchar(25))
                + '_' + sub.LegalEntity + '_' + right(sub.Period,2) AT_RECON_ID, sub.GD9,GD8 
        from    (

/*    IBNR Gross Monthly - 900033 */
select AM.AccountingTreatmentID
,       cast(datepart(year, @Period) as varchar(10)) + '0'
        + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10)) as Period
,       AM.AccountCode
,       convert(varchar(8), @Period, 112) as TransactionDate
,       (round(ibnr.Amount * AM.Multiplier,2)) as Amount    -- Value 1 in SunGL
,       AM.CreditDebit as DebitCredit
,       AM.ContraCreditDebit as ContraCreditDebit
,       null as ConversionRate
,       convert(varchar(5), upper(ibnr.OrigCurCode)) as ConversionCode
,       (round(ibnr.OtherAmount * AM.Multiplier,2)) as OtherAmount   -- Valu 2 in SunGL
,       case when datepart(MM, @Period) = 12 then AM.JournalTypeYE
             else AM.JournalType
        end as JournalType
,       AM.JournalSource
					 ,Case when IBNR.L01 in ('DPR','DCI','DCS') and AM.AccountCode='20301'   then '20125'   
					       when IBNR.L01 in ('DPR','DCI','DCS') and AM.AccountCode='50901'   then '50125'                    
							Else   AM.TransactionReference  collate Latin1_General_CI_AI
					  End as TransactionReference,  
					 Case when IBNR.L01 in ('DPR','DCI','DCS')    then   ibnr.Description                   
							Else AM.[Description] collate Latin1_General_CI_AI
					 End as [Description] 
,       ibnr.LegalEntity as LegalEntity
,       isnull(L01, '') as L01
,       isnull(L02, '') as L02
,       isnull(L03, '') as L03
,       isnull(L04, '') as L04
,       isnull(L05, '') as L05
,       isnull(L06, '') as L06
,       isnull(L07, '') as L07
,       isnull(L08, '') as L08
,       isnull(L09, '') as L09
,       isnull(L10, '') as L10
,       SubjectToPooling as SubjectToPooling   -- Pooling Logic for Dragon
,       0 as SubjectToICP
,       0 as SubjectToICPAssumption
,       getdate() as DateAdded
,       AM.PolicySource as SourceSystem		
,       '' as PLCY_NBR
,       TransactionICP as TRANSACTIONICP
,       0 as CommissionICP
,       0 as FetICP
,       (round(IBNR.ReportingAmount_3  * AM.Multiplier,2))  as ReportingAmount_3    -- Value 3 in SunGL
,       0 as ReportingAmount_4    -- Value 4 in SunGL
,       ibnr.GD1 as GeneralDesc
,       0 as AUDIT_NBR
,       GD8
,       null as GD9 
from  (
select  Period
          ,       ibnr.PolicySource
          ,       ibnr.MBU as LegalEntity
          ,       ibnr.MBU as SourceLegalEntity
          ,       ibnr.Description as [Description]
          ,       AccidentYear
          ,       AssumedDirectFlag
          ,       StateCode
          ,       TransactionASLOB
          ,       OrigCurCode
          ,       GrossIBNRChange_Total as Amount
          ,       GrossIBNRChange_Total_OrigCur as OtherAmount
--          ,       CededIBNRChange_Total
          ,       PolicyYear
		  ,		  TransactionICP
		  ,case when ibnr.L01 = 'USL'  and ibnr.PolicyYear < 2010 and ibnr.PolicySource ='DRAGON'
							then 1 
							else  0
						end	 as SubjectToPooling
          ,       isnull(L01, '') L01
          ,       isnull(L02, '') L02
          ,       isnull(L03, '') L03
          ,       isnull(L04, '') L04
          ,       isnull(L05, '') L05
          ,       isnull(L06, '') L06
          ,       isnull(L07, '') L07
          ,       isnull(L08, '') L08
          ,       isnull(L09, '') L09
          ,       isnull(L10, '') L10
          ,       isnull(GD1, '') GD1
          ,       isnull(GD8, '') GD8 ,GrossIBNRChangeRpt1 as ReportingAmount_3
          from    IBNR.dbo.IBNR_Monthly_SunGL_Staging ibnr
          where   		  
		  Period = cast(datepart(year, @Period) as varchar(10)) + '0'
        + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
                  and ( GrossIBNRChange_Total <> 0
                        or GrossIBNRChange_Total_OrigCur <> 0
						or GrossIBNRChangeRpt1 <> 0
                      )

)  ibnr	
                  inner join at.[UTF_Get_AT_Meta_AllSources] (900033) AM
                   on AM.LegalEntity collate Latin1_General_CI_AI = ibnr.LegalEntity
                  and nullif(AM.SunGardAccountCode, '') is not null
				  and AM.PolicySource collate Latin1_General_CI_AI = IBNR.PolicySource

/*    Ceded IBNR Monthly - 900035 */
union  all
select AM.AccountingTreatmentID
,       cast(datepart(year, @Period) as varchar(10)) + '0'
        + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10)) as Period
,       AM.AccountCode
,       convert(varchar(8), @Period, 112) as TransactionDate
,       (round(ibnr.Amount * AM.Multiplier,2)) as Amount    -- Value 1 in SunGL
,       AM.CreditDebit as DebitCredit
,       AM.ContraCreditDebit as ContraCreditDebit
,       null as ConversionRate
,       convert(varchar(5), upper(ibnr.OrigCurCode)) as ConversionCode
,       (round(ibnr.OtherAmount * AM.Multiplier,2)) as OtherAmount   -- Valu 2 in SunGL
,       case when datepart(MM, @Period) = 12 then AM.JournalTypeYE
             else AM.JournalType
        end as JournalType
,       AM.JournalSource
,       AM.TransactionReference
,       AM.[Description]
,       ibnr.LegalEntity as LegalEntity
,       isnull(L01, '') as L01
,       isnull(L02, '') as L02
,       isnull(L03, '') as L03
,       isnull(L04, '') as L04
,       isnull(L05, '') as L05
,       isnull(L06, '') as L06
,       isnull(L07, '') as L07
,       isnull(L08, '') as L08
,       isnull(L09, '') as L09
,       isnull(L10, '') as L10
,       SubjectToPooling as SubjectToPooling   -- Pooling Logic for Dragon
,       0 as SubjectToICP
,       0 as SubjectToICPAssumption
,       getdate() as DateAdded
,       AM.PolicySource as SourceSystem		
,       '' as PLCY_NBR
,       TransactionICP as TRANSACTIONICP
,       0 as CommissionICP
,       0 as FetICP
,       (round(IBNR.ReportingAmount_3  * AM.Multiplier,2))  as ReportingAmount_3    -- Value 3 in SunGL
,       0 as ReportingAmount_4    -- Value 4 in SunGL
,       ibnr.GD1 as GeneralDesc
,       0 as AUDIT_NBR
,       GD8
,       null as GD9 
from  (
select  Period
          ,       ibnr.PolicySource
          ,       ibnr.MBU as LegalEntity
          ,       ibnr.MBU as SourceLegalEntity
          ,       ibnr.Description as [Description]
          ,       AccidentYear
          ,       AssumedDirectFlag
          ,       StateCode
          ,       TransactionASLOB
          ,       OrigCurCode
          ,       CededIBNRChange_Total as Amount
          ,       CededIBNRChange_Total_origcur as OtherAmount
--          ,       CededIBNRChange_Total
          ,       PolicyYear
		  ,		  TransactionICP
		  ,case when ibnr.L01 = 'USL'  and ibnr.PolicyYear < 2010 and ibnr.PolicySource ='DRAGON'
							then 1 
							else  0
						end	 as SubjectToPooling
          ,       isnull(L01, '') L01
          ,       isnull(L02, '') L02
          ,       isnull(L03, '') L03
          ,       isnull(L04, '') L04
          ,       isnull(L05, '') L05
          ,       isnull(L06, '') L06
          ,       isnull(L07, '') L07
          ,       isnull(L08, '') L08
          ,       isnull(L09, '') L09
          ,       isnull(L10, '') L10
          ,       isnull(GD1, '') GD1
          ,       isnull(GD8, '') GD8 ,CededIBNRChangeRpt1 as ReportingAmount_3
          from    IBNR.dbo.IBNR_Monthly_SunGL_Staging ibnr
          where   		  
		  Period =  cast(datepart(year, @Period) as varchar(10)) + '0'
        + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
                  and (CededIBNRChange_Total <> 0
                        or CededIBNRChange_Total_ORIGCUR <> 0
						or CededIBNRChangeRpt1 <> 0
                      )

)  ibnr	
                  inner join at.[UTF_Get_AT_Meta_AllSources] (900035) AM
                   on AM.LegalEntity collate Latin1_General_CI_AI = ibnr.LegalEntity
--                  AND NULLIF(AM.SunGardAccountCode, '') IS NOT NULL
				  and AM.PolicySource collate Latin1_General_CI_AI = IBNR.PolicySource


   ) as sub 
        group by AccountingTreatmentID ,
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
				 sub.dateadded, sub.GD8  	set @v_rows_processed = rowcount_big()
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
