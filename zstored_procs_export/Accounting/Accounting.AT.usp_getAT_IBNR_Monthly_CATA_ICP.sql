-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getAT_IBNR_Monthly_CATA_ICP



--EXEC [AT].[usp_getAT_IBNR_monthly_Assumed] 



--	select * 
--	----delete
--	 from Accounting.At.SubLedger_Details
--	where Period =2020006 and AccountingTreatmentID = 900100 --900102 --900073



--select * 
------delete
-- from Accounting.At.SubLedger_Details
--where Period =2020008 and AccountingTreatmentID = 900033 --900073


create   proc  [AT].[usp_getAT_IBNR_Monthly_CATA_ICP]

----------------------------------------------------------------------------
-- Author: 			P Modem
-- Date: 		Nov 17 2020 
-- Description: 	usp_getat_IBNR_Quarterly_Assumed_ICP to load the IBNR Assumed ICP data in to Subledger staging table 
--					AT_ID 900073 	-- IBNR Gross monthly Assumed ICP
--					
----------------------------------------------------------------------------'

	as

	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE 
	@v_process_name VARCHAR(100) , -- sproc/process doing the work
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
	@Period_V VARCHAR(7),
	@v_error_severity INT ,
	@Period datetime =  at.get_accounting_period(), --'2020-09-01 00:00:00.000' ,--
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) 

select 	@Period_V = CAST(DATEPART(YEAR, @Period) AS VARCHAR(10)) + '0'
        + CAST(SUBSTRING(CONVERT(NVARCHAR(6), @Period, 112), 5, 2) AS VARCHAR(10))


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
                  as Amount 
				  , case
					when sum(sub.Amount) > 0 then
						'C'
					when sum(sub.Amount) = 0 then                               ---- For Cata Pooling C/D indicator is flipped 
						case
							when sum(sub.OtherAmount) > 0 then
							'C'
							when sum(sub.OtherAmount) = 0 then
							case
							when sum(ReportingAmount_3) > 0 then
                               'C'
							when sum(isnull(ReportingAmount_3, 0)) = 0 then
                               case
                                   when sum(isnull(ReportingAmount_4, 0)) > 0 then
                                       'C'
                                   else
                                       'D'
									end
									else
									'D'
									end
							else
							'D'
               end
           else
               'D'
       end as DebitCredit
   ,  ConversionCode as ConversionCode ,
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
                                 
                sum(isnull( sub.ReportingAmount_3 ,0)) as ReportingAmount_3 ,
				 
                sum(isnull( sub.ReportingAmount_4,0))   as 	 ReportingAmount_4  ,
                GeneralDesc ,               
                sub.AUDIT_NBR ,
                cast(sub.AccountingTreatmentID as varchar(26)) + '_' 
				+ cast(dense_rank() over ( order by AccountingTreatmentID , Period ,  TransactionReference , TransactionDate , ConversionCode , ConversionRate , JournalType , JournalSource , [DESCRIPTION] , LegalEntity , SubjectToPooling , SubjectToICP , SourceSystem , sub.L01 , L02 , L03 , L04 , L05 , L06 , L07 , L08 , L09 , L10 , GeneralDesc, sub.GD9 
				,sub.GD8
				,
							--- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
                        sub.dateadded
						, sub.TRANSACTIONICP
						, sub.CommissionICP, sub.FetICP,  SubjectToICPAssumption,sub.DebitCredit ) as varchar(25))
                + '_' + sub.LegalEntity + '_' + right(sub.Period,2) AT_RECON_ID, sub.GD9
				,GD8 
        from    (

/*    IBNR Gross Monthly Assumed - 900066 */
select AccountingTreatmentID
,      PERIOD
,       AccountCode
,       convert(varchar(8), @Period, 112) as TransactionDate
,       Amount    -- Value 1 in SunGL
,       CreditDebit as DebitCredit
--,       ContraCreditDebit AS ContraCreditDebit
,       null as ConversionRate
,       [CONVERSIONCODE] as ConversionCode
,       OtherAmount   -- Valu 2 in SunGL
,       JournalType
,       JournalSource
,       TransactionReference
,       [Description]
,       LegalEntity
,       isnull(L_01, '') as L01
,       isnull(L_02, '') as L02
,       isnull(L_03, '') as L03
,       isnull(L_04, '') as L04
,       isnull(L_05, '') as L05
,       isnull(L_06, '') as L06
,       isnull(L_07, '') as L07
,       isnull(L_08, '') as L08
,       isnull(L_09, '') as L09
,       isnull(L_10, '') as L10
,       0 as SubjectToPooling
,       0 as SubjectToICP
,       0 as SubjectToICPAssumption
,       getdate() as DateAdded
,       SOURCESYSTEM as SourceSystem		
,       '' as PLCY_NBR
,       ibnr.TransactionICP as TRANSACTIONICP
,       0 as CommissionICP
,       0 as FetICP
,       0 as ReportingAmount_3
--,       (ROUND(IBNR.ReportingAmount_3  * AM.Multiplier,2))  AS ReportingAmount_3    -- Value 3 in SunGL
,       0 as ReportingAmount_4    -- Value 4 in SunGL
,       ibnr.GD1 as GeneralDesc
,       0 as AUDIT_NBR
,       null as GD8
,       null as GD9 
from  (
select 
SRC.CATAICPACCOUNTINGTREATMENTID  ACCOUNTINGTREATMENTID
,S.PERIOD
,CONT.ACCOUNTCODE
,[TRANSACTIONDATE]
,sum(S.AMOUNT * CONT.MULTIPLIER) as AMOUNT
,case when sum(S.AMOUNT ) > 0 then CONT.ContraCreditDebit else CONT.CreditDebit end as CREDITDEBIT   -- updated CreditCebit from orig
,[CONVERSIONCODE]
,[CONVERSIONRATE]
,sum(S.OTHERAMOUNT * CONT.MULTIPLIER) as OTHERAMOUNT
,case when substring(S.PERIOD,5,3) = '012' then CUST.JOURNALTYPEYE  else  CUST.JOURNALTYPE end	as JOURNALTYPE
,CUST.JOURNALSOURCE
, case when CONT.LEGALENTITY= 'CATA' then CONT.SUNGARDACCOUNTCODE
else CUST.TRANSACTIONREFERENCE 
end [TRANSACTIONREFERENCE]
,case when CONT.LEGALENTITY ='CATA' then S.DESCRIPTION else CUST.DESCRIPTION end as DESCRIPTION	
,S.[LEGALENTITY]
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
,[SUBJECTTOPOOLING]
,[SUBJECTTOICP]
,[SUBJECTTOICPASSUMPTION]
,[DUEDATE]
,[DATEADDED]
,[CATA_LOB]
,CUST.SOURCESYSTEM
,[POLICY_NUMBER]
,[PAYMENTMETHOD]
,[ICPPERCENTAGE] TransactionICP
,[COMMISSIONICPPERCENT]
,[FETICPPERCENT]
,[REPORTINGAMOUNT_3]
,[REPORTINGAMOUNT_4]
,[GENERALDESC] GD1
from   AT.ACCOUNTINGTREATMENT SRC -- DEFINES OUR SOURCE DATA SELECTION
inner join  AT.SubLedger_Details S -- HOLDS OUR SOURCE DATA
on S.ACCOUNTINGTREATMENTID = SRC.ACCOUNTINGTREATMENTID -- LIMIT SUBLEDGER TO DATA THAT IS TO BE POOLED
left join   AT.ACCOUNTINGTREATMENTCONTROL CONT -- ACCOUNTS FOR OUR DESTINATION
on CONT.ACCOUNTINGTREATMENTID = SRC.CATAICPACCOUNTINGTREATMENTID -- LOAD ACCOUNT DATA FOR THE POOLING ACCOUNTING TREATMENTS
inner join AT.ACCOUNTINGTREATMENTCUSTOMIZATIONS CUST -- CUSTOMIZATIONS FOR OUR DESTINATION
on CUST.ACCOUNTINGTREATMENTID = SRC.CATAICPACCOUNTINGTREATMENTID      -- LOAD ACCOUNT CUSTOMOIZATIONS FOR THE POOLING ACCOUNTING TREATMENTS
and CUST.LEGALENTITY = S.LEGALENTITY
and CONT.ACTIVE = 1
and CONT.LEGALENTITY  != 'DNA' 
where
PERIOD = @Period_V -- 2020008  -- SENT BY PACKAGE, THIS IS NOT AN ACCRUAL PACKAGE, JUST SEND MONTHLY CHANGES
and SRC.CATAICPACCOUNTINGTREATMENTID is not null -- THIS WILL LIMIT TO ALL CATA POOLING
and CUST.LEGALENTITY = S.LEGALENTITY -- MATCH THE CUSTOMIZATIONS ADMIN TABLE'S LEGAL ENTITY WITH THE SOURCE DATA
and left(S.ACCOUNTCODE,1) in ('4','5') -- ONLY LOAD ONE SIDE OF THE TRANSACTION (DON'T LOAD THE CONTRA ENTRY)
and CUST.SOURCESYSTEM  in ( 'DRAGON', 'IVOS')
and SRC.CATAICPACCOUNTINGTREATMENTID not in (100084,100083,100190,100142) ---REMOVED 100142 IN SUN6 01/29/2016 SYEDA
and CONT.ACTIVE = 1 -- ADDED THIS TO ONLY PICK UP ACTIVE TREATMENTS. THIS WAS ADDED WHEN TRYING TO DISABLE DATA FOR TREATMENT ID 104 - 07/11 - VB
and S.L_01 != 'USP'
and S.L_01 in ('DCS','DPR','DCI')

group by   
SRC.CATAICPACCOUNTINGTREATMENTID 
,CONT.LEGALENTITY 
,S.PERIOD
,CONT.ACCOUNTCODE
,[TRANSACTIONDATE]
,[CONVERSIONCODE]
,[CONVERSIONRATE]
,CONTRACREDITDEBIT
,CONT.CREDITDEBIT
,CUST.JOURNALTYPEYE
,CUST.JOURNALTYPE
,CUST.JOURNALSOURCE
,S.TRANSACTIONREFERENCE
,CONT.SUNGARDACCOUNTCODE
,S.DESCRIPTION
,S.[LEGALENTITY]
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
,[SUBJECTTOPOOLING]
,[SUBJECTTOICP]
,[SUBJECTTOICPASSUMPTION]
,[DUEDATE]
,[DATEADDED]
,[CATA_LOB]
,CUST.SOURCESYSTEM
,[POLICY_NUMBER]
,[PAYMENTMETHOD]
,[ICPPERCENTAGE]
,[COMMISSIONICPPERCENT]
,[FETICPPERCENT]
,[REPORTINGAMOUNT_3]
,[REPORTINGAMOUNT_4]
,[GENERALDESC]
,CUST.TRANSACTIONREFERENCE 
,CUST.DESCRIPTION


union 


select 
SRC.CATAICPACCOUNTINGTREATMENTID 
,S.PERIOD
,CONT.ACCOUNTCODE
,[TRANSACTIONDATE]
,sum(S.AMOUNT * CONT.MULTIPLIER) as AMOUNT
,case when sum(S.AMOUNT *CONT.MULTIPLIER) > 0 then CONT.ContraCreditDebit else CONT.CREDITDEBIT end as CREDITDEBIT  -- updated CreditCebit from orig
,[CONVERSIONCODE]
,[CONVERSIONRATE]
,sum(S.OTHERAMOUNT * CONT.MULTIPLIER) as OTHERAMOUNT
,case when substring(S.PERIOD,5,3) = '012' then CUST.JOURNALTYPEYE  else  CUST.JOURNALTYPE end	as JOURNALTYPE
,CUST.JOURNALSOURCE
, case when CONT.LEGALENTITY= 'CATA' then CONT.SUNGARDACCOUNTCODE
else CUST.TRANSACTIONREFERENCE 
end [TRANSACTIONREFERENCE]
,case when CONT.LEGALENTITY ='CATA' then S.DESCRIPTION else CUST.DESCRIPTION end as DESCRIPTION	,
'USC' as LEGALENTITY
,'USP' as [L_01]
,[L_02]
,[L_03]
,[L_04]
,[L_05]
,[L_06]
,[L_07]
,[L_08]
,[L_09]
,[L_10]
,[SUBJECTTOPOOLING]
,[SUBJECTTOICP]
,[SUBJECTTOICPASSUMPTION]
,[DUEDATE]
,[DATEADDED]
,[CATA_LOB]
,CUST.SOURCESYSTEM
,[POLICY_NUMBER]
,[PAYMENTMETHOD]
,[ICPPERCENTAGE]
,[COMMISSIONICPPERCENT]
,[FETICPPERCENT]
,[REPORTINGAMOUNT_3]
,[REPORTINGAMOUNT_4]
,[GENERALDESC]
from   AT.ACCOUNTINGTREATMENT SRC -- DEFINES OUR SOURCE DATA SELECTION
inner join  AT.SubLedger_Details S -- HOLDS OUR SOURCE DATA
on S.ACCOUNTINGTREATMENTID = SRC.ACCOUNTINGTREATMENTID -- LIMIT SUBLEDGER TO DATA THAT IS TO BE POOLED
left join   AT.ACCOUNTINGTREATMENTCONTROL CONT -- ACCOUNTS FOR OUR DESTINATION
on CONT.ACCOUNTINGTREATMENTID = SRC.CATAICPACCOUNTINGTREATMENTID -- LOAD ACCOUNT DATA FOR THE POOLING ACCOUNTING TREATMENTS
inner join AT.ACCOUNTINGTREATMENTCUSTOMIZATIONS CUST -- CUSTOMIZATIONS FOR OUR DESTINATION
on CUST.ACCOUNTINGTREATMENTID = SRC.CATAICPACCOUNTINGTREATMENTID      -- LOAD ACCOUNT CUSTOMOIZATIONS FOR THE POOLING ACCOUNTING TREATMENTS
and CUST.LEGALENTITY = S.LEGALENTITY
and CONT.ACTIVE = 1
and CONT.LEGALENTITY = 'DNA' 

where
PERIOD = @Period_V -- 2020008-- SENT BY PACKAGE, THIS IS NOT AN ACCRUAL PACKAGE, JUST SEND MONTHLY CHANGES
and SRC.CATAICPACCOUNTINGTREATMENTID is not null -- THIS WILL LIMIT TO ALL CATA POOLING
--AND CUST.LEGALENTITY = S.LEGALENTITY -- MATCH THE CUSTOMIZATIONS ADMIN TABLE'S LEGAL ENTITY WITH THE SOURCE DATA
and left(S.ACCOUNTCODE,1) in ('4','5') -- ONLY LOAD ONE SIDE OF THE TRANSACTION (DON'T LOAD THE CONTRA ENTRY)
and CUST.SOURCESYSTEM  in ( 'DRAGON', 'IVOS')
and SRC.CATAICPACCOUNTINGTREATMENTID not in (100084,100083,100190,100142) ---REMOVED 100142 IN SUN6 01/29/2016 SYEDA
and CONT.ACTIVE = 1 -- ADDED THIS TO ONLY PICK UP ACTIVE TREATMENTS. THIS WAS ADDED WHEN TRYING TO DISABLE DATA FOR TREATMENT ID 104 - 07/11 - VB
and S.L_01 != 'USP'
and S.L_01 in ('DCS','DPR','DCI')

group by   
SRC.CATAICPACCOUNTINGTREATMENTID 
,CONT.LEGALENTITY 
,S.PERIOD
,CONT.ACCOUNTCODE
,[TRANSACTIONDATE]
,[CONVERSIONCODE]
,[CONVERSIONRATE]
,CONTRACREDITDEBIT
,CONT.CREDITDEBIT
,CUST.JOURNALTYPEYE
,CUST.JOURNALTYPE
,CUST.JOURNALSOURCE
,S.TRANSACTIONREFERENCE
,CONT.SUNGARDACCOUNTCODE
,S.DESCRIPTION
,S.[LEGALENTITY]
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
,[SUBJECTTOPOOLING]
,[SUBJECTTOICP]
,[SUBJECTTOICPASSUMPTION]
,[DUEDATE]
,[DATEADDED]
,[CATA_LOB]
,CUST.SOURCESYSTEM
,[POLICY_NUMBER]
,[PAYMENTMETHOD]
,[ICPPERCENTAGE]
,[COMMISSIONICPPERCENT]
,[FETICPPERCENT]
,[REPORTINGAMOUNT_3]
,[REPORTINGAMOUNT_4]
,[GENERALDESC]
,CUST.TRANSACTIONREFERENCE 
,CUST.DESCRIPTION
                                             

)  ibnr	
      --            INNER JOIN at.[UTF_Get_AT_Meta_AllSources] (900073) AM
      --             ON AM.LegalEntity COLLATE Latin1_General_CI_AI = ibnr.MBU
      --            --AND NULLIF(AM.SunGardAccountCode, '') IS NOT NULL
				  --AND AM.PolicySource COLLATE Latin1_General_CI_AI = IBNR.PolicySource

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
--                sub.ContraCreditDebit ,
                SubjectToICPAssumption,
				sub.dateadded
				, sub.GD8  	
				 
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
