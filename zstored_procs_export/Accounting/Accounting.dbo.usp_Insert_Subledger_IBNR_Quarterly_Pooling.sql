-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Quarterly_Pooling


















CREATE Procedure [dbo].[usp_Insert_Subledger_IBNR_Quarterly_Pooling]
		 @Period varchar(07)
	
	 

				
as				

Begin Try 
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_IBNR_Quarterly_Pooling]  for a specific period
**     Desc:    Inserts to the dbo Sub Ledger table 
**                 By Accounting Period = the Monthto be loaded
**                 Schedule Quaterly Day 5
** 
**     Tables: Accounting.dbo.SubLedger
**                Accounting.admin.AccountingTreatment 
**                Accounting.admin.AccountingTreatmentCustomizations
**                Accounting.admin.AccountingTreatmentControl
**             
**
**      Treatments:
**
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     01/13/2011   CJ                        Updated for SourceSystem
**
**********************************************************************************/
Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@Accounting_Period datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0	 

----------------------------------------  Insert IBNR Pooling -----------------------------------------
Insert into dbo.SubLedger (
AccountingTreatmentID, 
Period, 
AccountCode, 
TransactionReference, 
TransactionDate, 
Amount, 
DebitCredit, 
ConversionCode, 
ConversionRate, 
OtherAmount, 
JournalType, 
JournalSource, 
Description, 
LegalEntity, 
ANAL_T0, 
ANAL_T1, 
ANAL_T2, 
ANAL_T3, 
ANAL_T4, 
ANAL_T5, 
ANAL_T6, 
ANAL_T7, 
ANAL_T8, 
ANAL_T9, 
SubjectToPooling, 
DueDate,
SourceSystem,
Policy_Number)
select 
at2.AccountingTreatmentID,	
s.Period,	
cont.AccountCode, 
s.TransactionReference,	
s.TransactionDate,	
Round(CAST(Amount * .90000 AS decimal(15,3)) * cont.Multiplier,2) as Amount,	
Case when s.LegalEntity = p.LegalEntity and cont.CreditDebit = s.DebitCredit 
					then cont.ContraCreditDebit 
	    when s.LegalEntity = p.LegalEntity and cont.CreditDebit <> s.DebitCredit 
					then cont.creditdebit
	     when s.LegalEntity <> p.LegalEntity and cont.CreditDebit = s.DebitCredit 
					then cont.creditdebit
		else cont.contraCreditDebit 
end															as CreditDebit,
s.ConversionCode,	
s.ConversionRate,	
Round(CAST(OtherAmount  * .90000 as decimal(15,3)),2) as OtherAmount,	
s.JournalType,	
cust.JournalSource,	
s.[Description],	
p.LegalEntity,	
s.ANAL_T0,	
s.ANAL_T1,	
s.ANAL_T2,	
s.ANAL_T3,	
s.ANAL_T4,	
s.ANAL_T5,	
s.ANAL_T6,	
s.ANAL_T7,	
s.ANAL_T8,	
s.ANAL_T9,	
s.SubjectToPooling,	
s.DueDate,
s.SourceSystem,
s.Policy_Number
from SubLedger s
				join admin.AccountingTreatment at
						on at.AccountingTreatmentID = s.AccountingTreatmentID	
				join admin.AccountingTreatmentControl cont1 
						on at.AccountingTreatmentID = cont1.AccountingTreatmentID
						and s.AccountCode = cont1.AccountCode
				join admin.AccountingTreatment at2	
						on at2.AccountingTreatmentID = at.PoolingAccountingTreatmentID
				join admin.AccountingTreatmentControl cont
						on cont.AccountingTreatmentID = at2.AccountingTreatmentID
				join admin.AccountingTreatmentPooling p
						on at2.AccountingTreatmentID = p.AccountingTreatmentID
						and cont.AccountingTreatmentControlID = p.AccountingTreatmentControlID
						and cont1.AccountingTreatmentControlID = p.AccountingTreatmentControlIDSource
				join admin.AccountingTreatmentCustomizations cust 
						on cust.AccountingTreatmentID = cont.AccountingTreatmentID
						and cust.LegalEntity = p.LegalEntity
where Period = @Period
  and SubjectToPooling = 1
  and substring(s.accountcode,1,1) in ('1','2','3','4','5') 
  and at.SubjectArea = 'IBNR' 
  and s.LegalEntity = 'DSI'
  and at.PoolingAccountingTreatmentID is not null
  and substring(cont.AccountCode,1,1) in ('1','2','3','4','5') 
  and cust.frequency = 7 -- Quarterly


union all

select 
at2.AccountingTreatmentID,	
s.Period,	
cont.AccountCode, 
s.TransactionReference,	
s.TransactionDate,	
Round(CAST(Amount * .90000 AS decimal(15,3)) * cont.Multiplier,2) as Amount,	
Case when s.LegalEntity = p.LegalEntity and cont.CreditDebit = s.DebitCredit 
							then cont.ContraCreditDebit 
		when s.LegalEntity = p.LegalEntity and cont.CreditDebit <> s.DebitCredit 
							then cont.creditdebit
		when s.LegalEntity <> p.LegalEntity and cont.CreditDebit = s.DebitCredit 
							then cont.creditdebit
		else cont.contraCreditDebit 
end as CreditDebit,
s.ConversionCode,	
s.ConversionRate,
Round(CAST(OtherAmount  * .90000 as decimal(15,3)),2) as OtherAmount,	
s.JournalType,	
cust.JournalSource,	
s.[Description],	
p.LegalEntity,	
s.ANAL_T0,	
s.ANAL_T1,	
s.ANAL_T2,	
s.ANAL_T3,	
s.ANAL_T4,	
s.ANAL_T5,	
s.ANAL_T6,	
s.ANAL_T7,	
s.ANAL_T8,	
s.ANAL_T9,	
s.SubjectToPooling,	
s.DueDate,
s.SourceSystem,
s.Policy_Number
from SubLedger s
				join admin.AccountingTreatment at
						on at.AccountingTreatmentID = s.AccountingTreatmentID	
				join admin.AccountingTreatmentControl cont1 
						on  at.AccountingTreatmentID = cont1.AccountingTreatmentID
						and s.AccountCode = cont1.AccountCode
				join admin.AccountingTreatment at2	
						on 	at2.AccountingTreatmentID = at.PoolingAccountingTreatmentID
				join admin.AccountingTreatmentControl cont
						on cont.AccountingTreatmentID = at2.AccountingTreatmentID
				join admin.AccountingTreatmentPooling p
						on at2.AccountingTreatmentID = p.AccountingTreatmentID
						and cont.AccountingTreatmentControlID = p.AccountingTreatmentControlID
						and cont1.AccountingTreatmentControlID = p.AccountingTreatmentControlIDSource
				join admin.AccountingTreatmentCustomizations cust 
						on cust.AccountingTreatmentID = cont.AccountingTreatmentID
						and cust.LegalEntity = p.LegalEntity
where Period = @Period
  and SubjectToPooling = 1
  and substring(s.accountcode,1,1) in ('6','7','8','9') 
  and at.SubjectArea = 'IBNR' 
  and s.LegalEntity = 'DSI'
  and at.PoolingAccountingTreatmentID is not null
  and substring(cont.AccountCode,1,1) in ('6','7','8','9')
  and cust.frequency = 7 -- Quarterly


  
		
If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed dbo.SunGL.usp_Subledger_IBNR Pooling Quarterly'  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	   	  	   
-------------------------------------------------------------------------------------------------------------------------------------------	  	  
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 






































