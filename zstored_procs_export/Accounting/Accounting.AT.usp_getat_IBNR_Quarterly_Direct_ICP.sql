-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_IBNR_Quarterly_Direct_ICP

--Branch : feature/MEI-248-JF-Integrate-IBNR-AT	


CREATE procedure [AT].[usp_getat_IBNR_Quarterly_Direct_ICP]

------------------------------------------------------------------------------
---- Author: 			Jerry Fernandez
---- Date: 		Oct 29 2020
---- Description: 	usp_getat_IBNR_quarterly_Direct_ICP - Gross & Ceded
---- Revision: 
------------------------------------------------------------------------------'

as
set nocount on;
set xact_abort on;

declare 
		@v_process_name             varchar(100)                          -- sproc/process doing the work
      , @v_source_name              varchar(75)                           -- source of data
      , @v_last_processed_audit_key bigint
      , @v_max_audit_key            bigint
      , @v_max_external_event_id    bigint
      , @v_checkpoint               bigint
      , @v_process_start_datetime   datetime                              -- run start time
      , @v_process_end_datetime     datetime                              -- run end time
      , @v_rows_processed           bigint                                -- rows inserted
      , @v_data_datetime            datetime                              -- data processed up to
      , @v_user_message             varchar(8000)
      , @v_error                    int
      , @v_error_severity           int
      , @Period                     datetime     = at.get_accounting_period()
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
      --DueDate ,
      , DateAdded
      -- CATA_LOB ,
      , SourceSystem
      , Policy_Number
      -- PaymentMethod ,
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
                                            --- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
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
        select am.AccountingTreatmentID
             , cast(datepart(year, @Period) as varchar(10)) + '0'
               + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10)) as Period
             , c.AccountCode
             , convert(varchar(8), @Period, 112)                                          as TransactionDate
             , (round((ibnr.GrossIBNRChange_Total * TransactionICP) * c.Multiplier, 2))   as Amount
             , c.CreditDebit                                                              as DebitCredit
             , c.ContraCreditDebit                                                        as ContraCreditDebit
             , null                                                                       as ConversionRate
             , convert(varchar(5), upper(ibnr.OrigCurCode))                               as ConversionCode
             , (round((ibnr.GrossIBNRChange_Total * TransactionICP) * c.Multiplier, 2))   as OtherAmount
             , case
                   when c.LegalEntity = '' then
                       case
                           when ibnr.L01 in ( 'DCI', 'DCS', 'DPR' )
                                and ibnr.TransactionICP = 0.70 then
                               'USC'
                           else
                               ibnr.MBU
                       end
                   else
                       c.LegalEntity
               end                                                                        as LegalEntity
             , case
                   when datepart(MM, @Period) = 12 then
                       am.JournalTypeYE
                   else
                       am.JournalType
               end                                                                        as JournalType
             , am.JournalSource
             , am.TransactionReference
             , am.[Description]
             , case
                   when c.LegalEntity = '' then
                       case
                           when
                           (
                               (
                                   ibnr.PolicySource in ( 'DRAGON', 'IVOS' )
                                   and
                                   (
                                       ibnr.L01 in ( 'USL' )
                                       and ibnr.TransactionICP = 0.63
                                   )
                               )
                               or
                               (
                                   ibnr.PolicySource in ( 'DRAGON', 'IVOS' )
                                   and
                                   (
                                       ibnr.L01 in ( 'DCI', 'DCS', 'DPR' )
                                       and ibnr.TransactionICP = 0.70
                                   )
                               )
                           ) then
                               'USP'
                           else
                               isnull(ibnr.L01, '')
                       end
                   else
                       c.LegalEntity
               end                                                                        as L01
             , isnull(L02, '')                                                            as L02
             , isnull(L03, '')                                                            as L03
             , isnull(L04, '')                                                            as L04
             , isnull(L05, '')                                                            as L05
             , case
                   when c.LegalEntity = '' then
                       isnull(ibnr.L06, '')
                   else
                       'BBDA'
               end                                                                        as L06
             , isnull(L07, '')                                                            as L07
             , isnull(L08, '')                                                            as L08
             , isnull(L08, '')                                                            as L09
             , case
                   when
                   (
                       (
                           ibnr.PolicySource in ( 'DRAGON', 'IVOS' )
                           and
                           (
                               ibnr.L01 in ( 'USL' )
                               and ibnr.TransactionICP = 0.63
                           )
                       )
                       or
                       (
                           ibnr.PolicySource in ( 'DRAGON', 'IVOS' )
                           and
                           (
                               ibnr.L01 in ( 'DCI', 'DCS', 'DPR' )
                               and ibnr.TransactionICP = 0.70
                           )
                       )
                   ) then
                       'USP'
                   else
                       isnull(ibnr.L01, '')
               end                                                                        as GD9
             , isnull(L10, '')                                                            as L10
             , 0                                                                          as SubjectToPooling
             , 0                                                                          as SubjectToICP
             , 0                                                                          as SubjectToICPAssumption
             , getdate()                                                                  as DateAdded
             , am.SourceSystem                                                            as SourceSystem
             , ''                                                                         as PLCY_NBR
             , 0                                                                          as TRANSACTIONICP
             , 0                                                                          as CommissionICP
             , 0                                                                          as FetICP
             , 0                                                                          as ReportingAmount_3
             , 0                                                                          as ReportingAmount_4
             , ibnr.GD1                                                                   as GeneralDesc
             , 0                                                                          as AUDIT_NBR
             , isnull(GD8, '')                                                            as GD8
        from
        (
            select Period
                 , PolicySource
                 , s.MBU                as LegalEntity
                 , LegalEntity          as SourceLegalEntity
                 , ''                   as Description
                 , AccidentYear
                 , AssumedDirectFlag
                 , StateCode
                 , TransactionASLOB
                 , GrossIBNRChange_Total
                 , 'USD'                as OrigCurCode
                 , PolicyYear
                 , s.MBU
                 , isnull(L01, '')      L01
                 , isnull(L02, '')      L02
                 , isnull(L03, '')      L03
                 , isnull(L04, '')      L04
                 , isnull(L05, '')      L05
                 , isnull(L06, '')      L06
                 , isnull(L07, '')      L07
                 , isnull(L08, '')      L08
                 , isnull(L09, '')      L09
                 , isnull(L10, '')      L10
                 , s.TransactionICP
                 , isnull(GD1, '')      GD1
                 , isnull(GD8, '')      GD8
            from IBNR.dbo.IBNR_Quarterly_SunGL_Staging s
            where Period = cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
                  and (GrossIBNRChange_Total <> 0)
                  and isnull(s.TransactionICP, '0.00') <> '0.00'
                  and s.L01 not in ( 'AHC', 'BDA' )
        )                                                   ibnr
            inner join AT.AccountingTreatmentControl        c /* Account Codes */
                on c.AccountingTreatmentID = 900046 /* Hard coding to ICP Treatments for IBNR. Can't use self-ref table as this isn't using SubLedger */
            inner join AT.AccountingTreatmentCustomizations am /* Journal Entry Customizations */
                on c.AccountingTreatmentID = am.AccountingTreatmentID /* Match on ICP Treatment's IDs */
                   and ibnr.MBU = am.LegalEntity /* Match on the source transactions Legal Entity */
                   and ibnr.PolicySource = am.SourceSystem
        /*Quarterly Ceded ICP */
        union all
        select am.AccountingTreatmentID
             , cast(datepart(year, @Period) as varchar(10)) + '0'
               + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10)) as Period
             , c.AccountCode
             , convert(varchar(8), @Period, 112)                                          as TransactionDate
             , (round((ibnr.CededIBNRChange_Total * TransactionICP) * c.Multiplier, 2))   as Amount
             , c.CreditDebit                                                              as DebitCredit
             , c.ContraCreditDebit                                                        as ContraCreditDebit
             , null                                                                       as ConversionRate
             , convert(varchar(5), upper(ibnr.OrigCurCode))                               as ConversionCode
             , (round((ibnr.CededIBNRChange_Total * TransactionICP) * c.Multiplier, 2))   as OtherAmount
             , case
                   when c.LegalEntity = '' then
                       case
                           when ibnr.L01 in ( 'DCI', 'DCS', 'DPR' )
                                and ibnr.TransactionICP = 0.70 then
                               'USC'
                           else
                               ibnr.MBU
                       end
                   else
                       c.LegalEntity
               end                                                                        as LegalEntity
             , case
                   when datepart(MM, @Period) = 12 then
                       am.JournalTypeYE
                   else
                       am.JournalType
               end                                                                        as JournalType
             , am.JournalSource
             , am.TransactionReference
             , am.[Description]
             , case
                   when c.LegalEntity = '' then
                       case
                           when
                           (
                               (
                                   ibnr.PolicySource in ( 'DRAGON', 'IVOS' )
                                   and
                                   (
                                       ibnr.L01 in ( 'USL' )
                                       and ibnr.TransactionICP = 0.63
                                   )
                               )
                               or
                               (
                                   ibnr.PolicySource in ( 'DRAGON', 'IVOS' )
                                   and
                                   (
                                       ibnr.L01 in ( 'DCI', 'DCS', 'DPR' )
                                       and ibnr.TransactionICP = 0.70
                                   )
                               )
                           ) then
                               'USP'
                           else
                               isnull(ibnr.L01, '')
                       end
                   else
                       c.LegalEntity
               end                                                                        as L01
             , isnull(L02, '')                                                            as L02
             , isnull(L03, '')                                                            as L03
             , isnull(L04, '')                                                            as L04
             , isnull(L05, '')                                                            as L05
             , case
                   when c.LegalEntity = '' then
                       isnull(ibnr.L06, '')
                   else
                       'BBDA'
               end                                                                        as L06
             , isnull(L07, '')                                                            as L07
             , isnull(L08, '')                                                            as L08
             , isnull(L08, '')                                                            as L09
             , case
                   when
                   (
                       (
                           ibnr.PolicySource in ( 'DRAGON', 'IVOS' )
                           and
                           (
                               ibnr.L01 in ( 'USL' )
                               and ibnr.TransactionICP = 0.63
                           )
                       )
                       or
                       (
                           ibnr.PolicySource in ( 'DRAGON', 'IVOS' )
                           and
                           (
                               ibnr.L01 in ( 'DCI', 'DCS', 'DPR' )
                               and ibnr.TransactionICP = 0.70
                           )
                       )
                   ) then
                       'USP'
                   else
                       isnull(ibnr.L01, '')
               end                                                                        as GD9
             , isnull(L10, '')                                                            as L10
             , 0                                                                          as SubjectToPooling
             , 0                                                                          as SubjectToICP
             , 0                                                                          as SubjectToICPAssumption
             , getdate()                                                                  as DateAdded
             , am.SourceSystem                                                            as SourceSystem
             , ''                                                                         as PLCY_NBR
             , 0                                                                          as TRANSACTIONICP
             , 0                                                                          as CommissionICP
             , 0                                                                          as FetICP
             , 0                                                                          as ReportingAmount_3
             , 0                                                                          as ReportingAmount_4
             , ibnr.GD1                                                                   as GeneralDesc
             , 0                                                                          as AUDIT_NBR
             , isnull(GD8, '')                                                            as GD8
        from
        (
            select Period
                 , PolicySource
                 , s.MBU                as LegalEntity
                 , LegalEntity          as SourceLegalEntity
                 , ''                   as Description
                 , AccidentYear
                 , AssumedDirectFlag
                 , StateCode
                 , TransactionASLOB
                 , CededIBNRChange_Total
                 , 'USD'                as OrigCurCode
                 , PolicyYear
                 , s.MBU
                 , isnull(L01, '')      L01
                 , isnull(L02, '')      L02
                 , isnull(L03, '')      L03
                 , isnull(L04, '')      L04
                 , isnull(L05, '')      L05
                 , isnull(L06, '')      L06
                 , isnull(L07, '')      L07
                 , isnull(L08, '')      L08
                 , isnull(L09, '')      L09
                 , isnull(L10, '')      L10
                 , s.TransactionICP
                 , isnull(GD1, '')      GD1
                 , isnull(GD8, '')      GD8
            from IBNR.dbo.IBNR_Quarterly_SunGL_Staging s
            where Period = cast(datepart(year, @Period) as varchar(10)) + '0'
                           + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10))
                  and (CededIBNRChange_Total <> 0)
                  and s.L01 not in ( 'AHC', 'BDA' )
        )                                                   ibnr
            inner join AT.AccountingTreatmentControl        c /* Account Codes */
                on c.AccountingTreatmentID = 900047 /* Hard coding to ICP Treatments for IBNR. Can't use self-ref table as this isn't using SubLedger */
            inner join AT.AccountingTreatmentCustomizations am /* Journal Entry Customizations */
                on c.AccountingTreatmentID = am.AccountingTreatmentID /* Match on ICP Treatment's IDs */
                   and ibnr.MBU = am.LegalEntity /* Match on the source transactions Legal Entity */
                   and ibnr.PolicySource = am.SourceSystem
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
           , sub.GD8;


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
                                     , @ps_parameter = 'All Sources';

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
                                     , @ps_parameter = 'All Sources';
    exec ETL.dbo.insert_error_log @process_name = @v_process_name
                                , @user_message = @v_user_message
                                , @status = 0
                                , @remedy = 'Contact DB-DW';
    set @v_user_message = @v_user_message + error_message();
    raiserror(@v_user_message, @v_error_severity, @v_error_state);

end catch;
