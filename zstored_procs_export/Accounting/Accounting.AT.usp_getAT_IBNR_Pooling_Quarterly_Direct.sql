-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getAT_IBNR_Pooling_Quarterly_Direct





create   proc [AT].[usp_getAT_IBNR_Pooling_Quarterly_Direct]
----------------------------------------------------------------------------
-- Author: 		Jerry Fernandez
-- Date: 		04 December 2020 
-- Description: Populate IBNR Quarterly Gross C-Pool
-- Revision:	1.0 Initial version
-- Accounting Treatments: 900103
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
      , @Period                     datetime     =  AT.get_accounting_period()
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


    insert into [AT].[SubLedger_Details]
    (
        [AccountingTreatmentID]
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
      , [L_01]
      , [L_02]
      , [L_03]
      , [L_04]
      , [L_05]
      , [L_06]
      , [L_07]
      , [L_08]
      , [L_09]
      , [L_10]
      , [SubjectToPooling]
      , [SubjectToICP]
      , [SubjectToICPAssumption]
      , [DueDate]
      , [DateAdded]
      , [CATA_LOB]
      , [SourceSystem]
      , [Policy_Number]
      , [PaymentMethod]
      , [ICPPercentage]
      , [CommissionICPPercent]
      , [FETICPPercent]
      , [ReportingAmount_3]
      , [ReportingAmount_4]
      , [GeneralDesc]
      , [AUDIT_NBR]
      , [AT_RECON_ID]
    )
    select SRC.CataICPAccountingTreatmentID
         , S.Period
         , CONT.AccountCode
         , [TransactionDate]
         , sum(S.Amount * CONT.Multiplier)      as AMOUNT
         , case
               when sum(S.Amount) > 0 then
                   CONT.CreditDebit
               else
                   CONT.ContraCreditDebit
           end                                  as CREDITDEBIT
         , [ConversionCode]
         , [ConversionRate]
         , sum(S.OtherAmount * CONT.Multiplier) as OTHERAMOUNT
         , case
               when substring(S.Period, 5, 3) = '012' then
                   CUST.JournalTypeYE
               else
                   CUST.JournalType
           end                                  as JOURNALTYPE
         , CUST.JournalSource
         , case
               when CONT.LegalEntity = 'CATA' then
                   CONT.SunGardAccountCode
               else
                   CUST.TransactionReference
           end                                  [TRANSACTIONREFERENCE]
         , case
               when CONT.LegalEntity = 'CATA' then
                   S.Description
               else
                   CUST.Description
           end                                  as DESCRIPTION
         , S.[LegalEntity]
         , [L_01]
         , [L_02]
         , [L_03]
         , [L_04]
         , [L_05]
         , [L_06]
         , [L_07]
         , [L_08]
         , [L_09]
         , [L_10]
         , [SubjectToPooling]
         , [SubjectToICP]
         , [SubjectToICPAssumption]
         , [DueDate]
         , [DateAdded]
         , [CATA_LOB]
         , CUST.SourceSystem
         , [Policy_Number]
         , [PaymentMethod]
         , [ICPPercentage]
         , [CommissionICPPercent]
         , [FETICPPercent]
         , [ReportingAmount_3]
         , [ReportingAmount_4]
         , [GeneralDesc]
         , 0
         , 0
    from AT.AccountingTreatment                         SRC -- DEFINES OUR SOURCE DATA SELECTION
        inner join AT.SubLedger_Details                 S -- HOLDS OUR SOURCE DATA
            on S.AccountingTreatmentID = SRC.AccountingTreatmentID -- LIMIT SUBLEDGER TO DATA THAT IS TO BE POOLED
        left join AT.AccountingTreatmentControl         CONT -- ACCOUNTS FOR OUR DESTINATION
            on CONT.AccountingTreatmentID = SRC.CataICPAccountingTreatmentID -- LOAD ACCOUNT DATA FOR THE POOLING ACCOUNTING TREATMENTS
        inner join AT.AccountingTreatmentCustomizations CUST -- CUSTOMIZATIONS FOR OUR DESTINATION
            on CUST.AccountingTreatmentID = SRC.CataICPAccountingTreatmentID -- LOAD ACCOUNT CUSTOMOIZATIONS FOR THE POOLING ACCOUNTING TREATMENTS
               and CUST.LegalEntity = S.LegalEntity
               and CONT.Active = 1
               and CONT.LegalEntity != 'DNA'
    where Period = cast(datepart(year, @Period) as varchar(10)) + '0'
                   + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10)) -- SENT BY PACKAGE, THIS IS NOT AN ACCRUAL PACKAGE, JUST SEND MONTHLY CHANGES
          --and SRC.CataICPAccountingTreatmentID is not null -- THIS WILL LIMIT TO ALL CATA POOLING
		  and src.CataICPAccountingTreatmentID = 900103
          and CUST.LegalEntity = S.LegalEntity -- MATCH THE CUSTOMIZATIONS ADMIN TABLE'S LEGAL ENTITY WITH THE SOURCE DATA
          and left(S.AccountCode, 1) in ( '4', '5' ) -- ONLY LOAD ONE SIDE OF THE TRANSACTION (DON'T LOAD THE CONTRA ENTRY)
          and CUST.SourceSystem in ( 'DRAGON', 'IVOS' )
          --and SRC.CataICPAccountingTreatmentID not in ( 900084, 900083, 900190, 900142 ) ---REMOVED 100142 IN SUN6 01/29/2016 SYEDA
          and CONT.Active = 1 -- ADDED THIS TO ONLY PICK UP ACTIVE TREATMENTS. THIS WAS ADDED WHEN TRYING TO DISABLE DATA FOR TREATMENT ID 104 - 07/11 - VB
          and S.L_01 != 'USP'
          and S.L_01 in ( 'DCS', 'DPR', 'DCI' )
    group by SRC.CataICPAccountingTreatmentID
           , CONT.LegalEntity
           , S.Period
           , CONT.AccountCode
           , [TransactionDate]
           , [ConversionCode]
           , [ConversionRate]
           , ContraCreditDebit
           , CONT.CreditDebit
           , CUST.JournalTypeYE
           , CUST.JournalType
           , CUST.JournalSource
           , S.TransactionReference
           , CONT.SunGardAccountCode
           , S.Description
           , S.[LegalEntity]
           , [L_01]
           , [L_02]
           , [L_03]
           , [L_04]
           , [L_05]
           , [L_06]
           , [L_07]
           , [L_08]
           , [L_09]
           , [L_10]
           , [SubjectToPooling]
           , [SubjectToICP]
           , [SubjectToICPAssumption]
           , [DueDate]
           , [DateAdded]
           , [CATA_LOB]
           , CUST.SourceSystem
           , [Policy_Number]
           , [PaymentMethod]
           , [ICPPercentage]
           , [CommissionICPPercent]
           , [FETICPPercent]
           , [ReportingAmount_3]
           , [ReportingAmount_4]
           , [GeneralDesc]
           , CUST.TransactionReference
           , CUST.Description
    union all
    select SRC.CataICPAccountingTreatmentID
         , S.Period
         , CONT.AccountCode
         , [TransactionDate]
         , sum(S.Amount * CONT.Multiplier)      as AMOUNT
         , case
               when sum(S.Amount) > 0 then
                   CONT.CreditDebit
               else
                   CONT.ContraCreditDebit
           end                                  as CREDITDEBIT
         , [ConversionCode]
         , [ConversionRate]
         , sum(S.OtherAmount * CONT.Multiplier) as OTHERAMOUNT
         , case
               when substring(S.Period, 5, 3) = '012' then
                   CUST.JournalTypeYE
               else
                   CUST.JournalType
           end                                  as JOURNALTYPE
         , CUST.JournalSource
         , case
               when CONT.LegalEntity = 'CATA' then
                   CONT.SunGardAccountCode
               else
                   CUST.TransactionReference
           end                                  [TRANSACTIONREFERENCE]
         , case
               when CONT.LegalEntity = 'CATA' then
                   S.Description
               else
                   CUST.Description
           end                                  as DESCRIPTION
         , 'USC'                                as LEGALENTITY
         , 'USP'                                as [L_01]
         , [L_02]
         , [L_03]
         , [L_04]
         , [L_05]
         , [L_06]
         , [L_07]
         , [L_08]
         , [L_09]
         , [L_10]
         , [SubjectToPooling]
         , [SubjectToICP]
         , [SubjectToICPAssumption]
         , [DueDate]
         , [DateAdded]
         , [CATA_LOB]
         , CUST.SourceSystem
         , [Policy_Number]
         , [PaymentMethod]
         , [ICPPercentage]
         , [CommissionICPPercent]
         , [FETICPPercent]
         , [ReportingAmount_3]
         , [ReportingAmount_4]
         , [GeneralDesc]
         , 0
         , 0
    from AT.AccountingTreatment                         SRC -- DEFINES OUR SOURCE DATA SELECTION
        inner join AT.SubLedger_Details                 S -- HOLDS OUR SOURCE DATA
            on S.AccountingTreatmentID = SRC.AccountingTreatmentID -- LIMIT SUBLEDGER TO DATA THAT IS TO BE POOLED
        left join AT.AccountingTreatmentControl         CONT -- ACCOUNTS FOR OUR DESTINATION
            on CONT.AccountingTreatmentID = SRC.CataICPAccountingTreatmentID -- LOAD ACCOUNT DATA FOR THE POOLING ACCOUNTING TREATMENTS
        inner join AT.AccountingTreatmentCustomizations CUST -- CUSTOMIZATIONS FOR OUR DESTINATION
            on CUST.AccountingTreatmentID = SRC.CataICPAccountingTreatmentID -- LOAD ACCOUNT CUSTOMOIZATIONS FOR THE POOLING ACCOUNTING TREATMENTS
               and CUST.LegalEntity = S.LegalEntity
               and CONT.Active = 1
               and CONT.LegalEntity = 'DNA'
    where Period = cast(datepart(year, @Period) as varchar(10)) + '0'
                   + cast(substring(convert(nvarchar(6), @Period, 112), 5, 2) as varchar(10)) -- SENT BY PACKAGE, THIS IS NOT AN ACCRUAL PACKAGE, JUST SEND MONTHLY CHANGES
          --and SRC.CataICPAccountingTreatmentID is not null -- THIS WILL LIMIT TO ALL CATA POOLING
          and src.CataICPAccountingTreatmentID = 900103
		  and CUST.LEGALENTITY = S.LEGALENTITY -- MATCH THE CUSTOMIZATIONS ADMIN TABLE'S LEGAL ENTITY WITH THE SOURCE DATA
          and left(S.AccountCode, 1) in ( '4', '5' ) -- ONLY LOAD ONE SIDE OF THE TRANSACTION (DON'T LOAD THE CONTRA ENTRY)
          and CUST.SourceSystem in ( 'DRAGON', 'IVOS' )
          --and SRC.CataICPAccountingTreatmentID not in ( 900084, 900083, 900190, 900142 ) ---REMOVED 100142 IN SUN6 01/29/2016 SYEDA
          and CONT.Active = 1 -- ADDED THIS TO ONLY PICK UP ACTIVE TREATMENTS. THIS WAS ADDED WHEN TRYING TO DISABLE DATA FOR TREATMENT ID 104 - 07/11 - VB
          and S.L_01 != 'USP'
          and S.L_01 in ( 'DCS', 'DPR', 'DCI' )
    group by SRC.CataICPAccountingTreatmentID
           , CONT.LegalEntity
           , S.Period
           , CONT.AccountCode
           , [TransactionDate]
           , [ConversionCode]
           , [ConversionRate]
           , ContraCreditDebit
           , CONT.CreditDebit
           , CUST.JournalTypeYE
           , CUST.JournalType
           , CUST.JournalSource
           , S.TransactionReference
           , CONT.SunGardAccountCode
           , S.Description
           , S.[LegalEntity]
           , [L_01]
           , [L_02]
           , [L_03]
           , [L_04]
           , [L_05]
           , [L_06]
           , [L_07]
           , [L_08]
           , [L_09]
           , [L_10]
           , [SubjectToPooling]
           , [SubjectToICP]
           , [SubjectToICPAssumption]
           , [DueDate]
           , [DateAdded]
           , [CATA_LOB]
           , CUST.SourceSystem
           , [Policy_Number]
           , [PaymentMethod]
           , [ICPPercentage]
           , [CommissionICPPercent]
           , [FETICPPercent]
           , [ReportingAmount_3]
           , [ReportingAmount_4]
           , [GeneralDesc]
           , CUST.TransactionReference
           , CUST.Description;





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
                                     , @ps_parameter = 'IBNR Quarterly Gross';
    exec ETL.dbo.insert_error_log @process_name = @v_process_name
                                , @user_message = @v_user_message
                                , @status = 0
                                , @remedy = 'Contact DB-DW';
    set @v_user_message = @v_user_message + error_message();
    raiserror(@v_user_message, @v_error_severity, @v_error_state);

end catch;
