-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getAT_IBNR_Quarterly_Assumed_ALAE





create   proc [AT].[usp_getAT_IBNR_Quarterly_Assumed_ALAE]
----------------------------------------------------------------------------
-- Author: 		Jerry Fernandez
-- Date: 		20 Oct 2020 
-- Description: Populate IBNR Quarterly Assumed for all source systems
-- Revision:	1.0 Initial version
-- Accounting Treatments : 900070
----------------------------------------------------------------------------'

as
set nocount on;
set xact_abort on;

declare 
         @v_process_name             varchar(100) -- sproc/process doing the work
        , @v_source_name              varchar(75)  -- source of data
        , @v_last_processed_audit_key bigint
        , @v_max_audit_key            bigint
        , @v_max_external_event_id    bigint
        , @v_checkpoint               bigint
        , @v_process_start_datetime   datetime     -- run start time
        , @v_process_end_datetime     datetime     -- run end time
        , @v_rows_processed           bigint       -- rows inserted
        , @v_data_datetime            datetime     -- data processed up to
        , @v_user_message             varchar(8000)
        , @v_error                    int
        , @v_error_severity           int
        , @Period                     datetime     = AT.get_accounting_period()
        , @v_error_state              int
        , @qry                        varchar(max)
        , @v_from                     varchar(21)
        , @v_to                       varchar(21);

set @v_error = 0;
set @v_process_name = object_schema_name(@@procid) + '.' + object_name(@@procid);

set @v_rows_processed = 0;
set @v_process_start_datetime = current_timestamp;

select @v_data_datetime = data_datetime
     , @v_from          = convert(varchar(19), data_datetime, 120)
     , @v_to            = convert(varchar(19), getdate(), 120)
from ETL.dbo.etl_controller
where process_name = @v_process_name;

begin try
    begin transaction;

    insert into AT.SubLedger_Details
    (
        AccountingTreatmentID
      , Period
      , AccountCode
      , TransactionDate
      , Amount
      , DebitCredit
      , ConversionCode
      , ConversionRate
      , OtherAmount
      , JournalType
      , JournalSource
      , TransactionReference
      , Description
      , LegalEntity
      , L_01
      , L_02
      , L_03
      , L_04
      , L_05
      , L_06
      , L_07
      , L_08
      , L_09
      , L_10
      , SubjectToPooling
      , SubjectToICP
      , SubjectToICPAssumption
      , DateAdded
      , SourceSystem
      , Policy_Number
      , ICPPercentage
      , CommissionICPPercent
      , FETICPPercent
      , ReportingAmount_3
      , ReportingAmount_4
      , GeneralDesc
      , AUDIT_NBR
      , AT_RECON_ID
      , GD9
      , GD8
    )
    select AccountingTreatmentID
         , Period
         , AccountCode
         , TransactionDate
         , sum(sub.Amount)                                                                                 as Amount
         , case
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
           end                                                                                             as DebitCredit
         , ConversionCode                                                                                  as ConversionCode
         , null                                                                                            as ConversionRate
         , sum(sub.OtherAmount)                                                                            as OtherAmount
         , JournalType
         , JournalSource
         , TransactionReference
         , [Description]
         , LegalEntity
         , sub.L01
         , L02
         , L03
         , L04
         , L05
         , L06
         , L07
         , L08
         , L09
         , L10
         , SubjectToPooling
         , SubjectToICP
         , SubjectToICPAssumption
         , sub.DateAdded
         , SourceSystem
         , sub.PLCY_NBR
         , sub.TRANSACTIONICP
         , sub.CommissionICP
         , sub.FetICP
         , sum(isnull(sub.ReportingAmount_3, 0))                                                           as ReportingAmount_3
         , sum(isnull(sub.ReportingAmount_4, 0))                                                           as ReportingAmount_4
         , GeneralDesc
         , sub.AUDIT_NBR
         , cast(sub.AccountingTreatmentID as varchar(26)) + '_'
           + cast(dense_rank() over (order by AccountingTreatmentID
                                            , Period
                                            , TransactionReference
                                            , TransactionDate
                                            , ConversionCode
                                            , ConversionRate
                                            , JournalType
                                            , JournalSource
                                            , [Description]
                                            , LegalEntity
                                            , SubjectToPooling
                                            , SubjectToICP
                                            , SourceSystem
                                            , sub.L01
                                            , L02
                                            , L03
                                            , L04
                                            , L05
                                            , L06
                                            , L07
                                            , L08
                                            , L09
                                            , L10
                                            , GeneralDesc
                                            , sub.GD9
                                            , sub.GD8
                                            , sub.DateAdded
                                            , sub.TRANSACTIONICP
                                            , sub.CommissionICP
                                            , sub.FetICP
                                            , SubjectToICPAssumption
                                            , sub.DebitCredit
                                    ) as varchar(25)) + '_' + sub.LegalEntity + '_' + right(sub.Period, 2) AT_RECON_ID
         , sub.GD9
         , GD8
    from
    (
        select AM.AccountingTreatmentID
             , cast(datepart(year, @Period) as varchar(10)) + '0'
               + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10)) as Period
             , AM.AccountCode
             , convert(varchar(8), @Period, 112)                                          as TransactionDate
             , (round(ibnr.Amount * AM.Multiplier, 2))                                    as Amount
             , AM.CreditDebit                                                             as DebitCredit
             , AM.ContraCreditDebit                                                       as ContraCreditDebit
             , null                                                                       as ConversionRate
             , convert(varchar(5), upper(ibnr.OrigCurCode))                               as ConversionCode
             , (round(ibnr.OtherAmount * AM.Multiplier, 2))                               as OtherAmount
             , case
                   when datepart(MM, @Period) = 12 then
                       AM.JournalTypeYE
                   else
                       AM.JournalType
               end                                                                        as JournalType
             , AM.JournalSource
             , AM.TransactionReference
             , AM.[Description]
             , ibnr.LegalEntity
             , isnull(L01, '')                                                            as L01
             , isnull(L02, '')                                                            as L02
             , isnull(L03, '')                                                            as L03
             , isnull(L04, '')                                                            as L04
             , isnull(L05, '')                                                            as L05
             , isnull(L06, '')                                                            as L06
             , isnull(L07, '')                                                            as L07
             , isnull(L08, '')                                                            as L08
             , isnull(L09, '')                                                            as L09
             , isnull(L10, '')                                                            as L10
             , 0                                                                          as SubjectToPooling
             , 0                                                                          as SubjectToICP
             , 0                                                                          as SubjectToICPAssumption
             , getdate()                                                                  as DateAdded
             , AM.PolicySource                                                            as SourceSystem
             , ''                                                                         as PLCY_NBR
             , 0                                                                          as TRANSACTIONICP
             , 0                                                                          as CommissionICP
             , 0                                                                          as FetICP
             , 0                                                                          as ReportingAmount_3
             , 0                                                                          as ReportingAmount_4
             , ibnr.GD1                                                                   as GeneralDesc
             , 0                                                                          as AUDIT_NBR
             , isnull(GD8, '')                                                            as GD8
             , null                                                                       as GD9
        from
        (
			select Period
                 , PolicySource
                 , GROSS_ALAE_AMT                as Amount
                 , round(GROSS_ALAE_AMT_ORIG, 2) as OtherAmount
                 , MBU                                  as LegalEntity
                 , getdate()                            as dateadded
                 , OrigCurCode
                 , null                                 as ConverstionRate
                 , 'IBNR - Assumed'                     as TransactionReference
                 , 'ALAE Quarterly Gross Assumed'       as Description
                 , isnull(L01, '')                      L01
                 , isnull(L02, '')                      L02
                 , isnull(L03, '')                      L03
                 , isnull(L04, '')                      L04
                 , isnull(L05, '')                      L05
                 , isnull(L06, '')                      L06
                 , isnull(L07, '')                      L07
                 , isnull(L08, '')                      L08
                 , isnull(L09, '')                      L09
                 , isnull(L10, '')                      L10
                 , isnull(GD1, '')                      GD1
                 , isnull(gd8, '')                      GD8
            from IBNR.dbo.ALAE_Quarterly_SunGL_Staging_RI
            where Period = cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
                  and
                  (
                      GROSS_ALAE_AMT <> 0
                      or GROSS_ALAE_AMT_ORIG <> 0
                  )
        )                                                    ibnr
            inner join AT.UTF_Get_AT_Meta_AllSources(900070) AM
                on AM.LegalEntity collate Latin1_General_CI_AI = ibnr.LegalEntity
                   and AM.PolicySource collate Latin1_General_CI_AI = ibnr.PolicySource
			
    ) as sub
    group by AccountingTreatmentID
           , Period
           , AccountCode
           , TransactionReference
           , TransactionDate
           , DebitCredit
           , ConversionCode
           , ConversionRate
           , JournalType
           , JournalSource
           , [Description]
           , LegalEntity
           , SubjectToPooling
           , SubjectToICP
           , SourceSystem
           , sub.L01
           , L02
           , L03
           , L04
           , L05
           , L06
           , L07
           , L08
           , L09
           , L10
           , GeneralDesc
           , sub.GD9
           , sub.AUDIT_NBR
           , sub.PLCY_NBR
           , sub.TRANSACTIONICP
           , sub.CommissionICP
           , sub.FetICP
           , sub.ContraCreditDebit
           , SubjectToICPAssumption
           , sub.DateAdded
           , sub.GD8
		   union all 
		   /*	QUARTERLY CEDED ACCOUNTING TREATMENT ID = 900071 */
	    select AccountingTreatmentID
         , Period
         , AccountCode
         , TransactionDate
         , sum(sub.Amount)                                                                                 as Amount
         , case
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
           end                                                                                             as DebitCredit
         , ConversionCode                                                                                  as ConversionCode
         , null                                                                                            as ConversionRate
         , sum(sub.OtherAmount)                                                                            as OtherAmount
         , JournalType
         , JournalSource
         , TransactionReference
         , [Description]
         , LegalEntity
         , sub.L01
         , L02
         , L03
         , L04
         , L05
         , L06
         , L07
         , L08
         , L09
         , L10
         , SubjectToPooling
         , SubjectToICP
         , SubjectToICPAssumption
         , sub.DateAdded
         , SourceSystem
         , sub.PLCY_NBR
         , sub.TRANSACTIONICP
         , sub.CommissionICP
         , sub.FetICP
         , sum(isnull(sub.ReportingAmount_3, 0))                                                           as ReportingAmount_3
         , sum(isnull(sub.ReportingAmount_4, 0))                                                           as ReportingAmount_4
         , GeneralDesc
         , sub.AUDIT_NBR
         , cast(sub.AccountingTreatmentID as varchar(26)) + '_'
           + cast(dense_rank() over (order by AccountingTreatmentID
                                            , Period
                                            , TransactionReference
                                            , TransactionDate
                                            , ConversionCode
                                            , ConversionRate
                                            , JournalType
                                            , JournalSource
                                            , [Description]
                                            , LegalEntity
                                            , SubjectToPooling
                                            , SubjectToICP
                                            , SourceSystem
                                            , sub.L01
                                            , L02
                                            , L03
                                            , L04
                                            , L05
                                            , L06
                                            , L07
                                            , L08
                                            , L09
                                            , L10
                                            , GeneralDesc
                                            , sub.GD9
                                            , sub.GD8
                                            , sub.DateAdded
                                            , sub.TRANSACTIONICP
                                            , sub.CommissionICP
                                            , sub.FetICP
                                            , SubjectToICPAssumption
                                            , sub.DebitCredit
                                    ) as varchar(25)) + '_' + sub.LegalEntity + '_' + right(sub.Period, 2) AT_RECON_ID
         , sub.GD9
         , GD8
    from
    (
        select AM.AccountingTreatmentID
             , cast(datepart(year, @Period) as varchar(10)) + '0'
               + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10)) as Period
             , AM.AccountCode
             , convert(varchar(8), @Period, 112)                                          as TransactionDate
             , (round(ibnr.Amount * AM.Multiplier, 2))                                    as Amount
             , AM.CreditDebit                                                             as DebitCredit
             , AM.ContraCreditDebit                                                       as ContraCreditDebit
             , null                                                                       as ConversionRate
             , convert(varchar(5), upper(ibnr.OrigCurCode))                               as ConversionCode
             , (round(ibnr.OtherAmount * AM.Multiplier, 2))                               as OtherAmount
             , case
                   when datepart(MM, @Period) = 12 then
                       AM.JournalTypeYE
                   else
                       AM.JournalType
               end                                                                        as JournalType
             , AM.JournalSource
             , AM.TransactionReference
             , AM.[Description]
             , ibnr.LegalEntity
             , isnull(L01, '')                                                            as L01
             , isnull(L02, '')                                                            as L02
             , isnull(L03, '')                                                            as L03
             , isnull(L04, '')                                                            as L04
             , isnull(L05, '')                                                            as L05
             , isnull(L06, '')                                                            as L06
             , isnull(L07, '')                                                            as L07
             , isnull(L08, '')                                                            as L08
             , isnull(L09, '')                                                            as L09
             , isnull(L10, '')                                                            as L10
             , 0                                                                          as SubjectToPooling
             , 0                                                                          as SubjectToICP
             , 0                                                                          as SubjectToICPAssumption
             , getdate()                                                                  as DateAdded
             , AM.PolicySource                                                            as SourceSystem
             , ''                                                                         as PLCY_NBR
             , 0                                                                          as TRANSACTIONICP
             , 0                                                                          as CommissionICP
             , 0                                                                          as FetICP
             , 0                                                                          as ReportingAmount_3
             , 0                                                                          as ReportingAmount_4
             , ibnr.GD1                                                                   as GeneralDesc
             , 0                                                                          as AUDIT_NBR
             , isnull(GD8, '')                                                            as GD8
             , null                                                                       as GD9
        from
        (
			select Period
                 , PolicySource
                 , GROSS_ALAE_AMT                as Amount
                 , round(GROSS_ALAE_AMT_ORIG, 2) as OtherAmount
                 , MBU                                  as LegalEntity
                 , getdate()                            as dateadded
                 , OrigCurCode
                 , null                                 as ConverstionRate
                 , 'IBNR - Assumed'                     as TransactionReference
                 , 'ALAE Quarterly Ceded Assumed'       as Description
                 , isnull(L01, '')                      L01
                 , isnull(L02, '')                      L02
                 , isnull(L03, '')                      L03
                 , isnull(L04, '')                      L04
                 , isnull(L05, '')                      L05
                 , isnull(L06, '')                      L06
                 , isnull(L07, '')                      L07
                 , isnull(L08, '')                      L08
                 , isnull(L09, '')                      L09
                 , isnull(L10, '')                      L10
                 , isnull(GD1, '')                      GD1
                 , isnull(gd8, '')                      GD8
            from IBNR.dbo.ALAE_Quarterly_SunGL_Staging_RI
            where Period = cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
                  and
                  (
                      GROSS_ALAE_AMT <> 0
                      or GROSS_ALAE_AMT_ORIG <> 0
                  )
        )                                                    ibnr
            inner join AT.UTF_Get_AT_Meta_AllSources(900071) AM
                on AM.LegalEntity collate Latin1_General_CI_AI = ibnr.LegalEntity
                   and AM.PolicySource collate Latin1_General_CI_AI = ibnr.PolicySource
			
    ) as sub
    group by AccountingTreatmentID
           , Period
           , AccountCode
           , TransactionReference
           , TransactionDate
           , DebitCredit
           , ConversionCode
           , ConversionRate
           , JournalType
           , JournalSource
           , [Description]
           , LegalEntity
           , SubjectToPooling
           , SubjectToICP
           , SourceSystem
           , sub.L01
           , L02
           , L03
           , L04
           , L05
           , L06
           , L07
           , L08
           , L09
           , L10
           , GeneralDesc
           , sub.GD9
           , sub.AUDIT_NBR
           , sub.PLCY_NBR
           , sub.TRANSACTIONICP
           , sub.CommissionICP
           , sub.FetICP
           , sub.ContraCreditDebit
           , SubjectToICPAssumption
           , sub.DateAdded
           , sub.GD8	   
		   
		   ;

    set @v_rows_processed = rowcount_big();
    set @v_last_processed_audit_key = scope_identity();
    set @v_max_audit_key = isnull(@v_last_processed_audit_key, @v_max_audit_key);

    set @v_process_end_datetime = current_timestamp;

    exec ETL.dbo.update_etl_controller @ps_process_name = @v_process_name
                                     , @pn_rows_processed = @v_rows_processed
                                     , @pn_max_external_event_id = @v_max_external_event_id
                                     , @pdt_data_datetime = @v_data_datetime
                                     , @pdt_process_start_datetime = @v_process_start_datetime
                                     , @pdt_process_end_datetime = @v_process_end_datetime
                                     , @pn_error_number = @v_error
                                     , @ps_comment = null
                                     , @pn_max_processed_event_id = @v_max_audit_key
                                     , @ps_parameter = 'IBNR Quarterly Gross';

    commit transaction;
end try
begin catch
    if @@trancount > 0
        rollback transaction;

    set @v_process_end_datetime = current_timestamp;
    set @v_error = error_number();
    set @v_error_severity = error_severity();
    set @v_error_state = error_state();

    set @v_user_message
        = 'Error: Loading ' + @v_process_name + ' data between event range ' + isnull(cast(@v_from as varchar), 'NULL')
          + ' and ' + isnull(cast(@v_to as varchar), 'NULL') + ' .';

    exec ETL.dbo.update_etl_controller @ps_process_name = @v_process_name
                                     , @pn_rows_processed = @v_rows_processed
                                     , @pdt_process_start_datetime = @v_process_start_datetime
                                     , @pdt_data_datetime = @v_data_datetime
                                     , @pdt_process_end_datetime = @v_process_end_datetime
                                     , @pn_error_number = @v_error
                                     , @ps_comment = @v_user_message
                                     , @pn_max_processed_event_id = @v_max_audit_key
                                     , @ps_parameter = 'IBNR Qaurterly Gross';
    exec ETL.dbo.insert_error_log @process_name = @v_process_name
                                , @user_message = @v_user_message
                                , @status = 0
                                , @remedy = 'Contact DB-DW';
    set @v_user_message = @v_user_message + error_message();
    raiserror(@v_user_message, @v_error_severity, @v_error_state);

end catch;
