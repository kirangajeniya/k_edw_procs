CREATE View [dbo].[vw_AR_Cash_Receipts_Bank_Acct_Name] 
as 
/**********************************************************************************
**     Name:  dbo.vw_AR_Cash_Receipts_Bank_Acct_Name 
**     Desc:    This summarizes Cash Recepts using the 
**                 Bill Payment Amount from the Bill Payment table as a source for the totals.
**				
**                      
**		Used By the usp_Insert_Subledger_DRW to insert summarized Cash AR Treatments to the SubLedger Table    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     03/14/2013   VB				          Update the Join condition with Legal Entity Map to use 
**											  the Carrier column from Bank Account Table instead of Bank Account Name
**											  Added bank_account.Bank_Acct_GL_Number and to Select
**     04/23/2013   VB				          Added ,bank_account.CARRIER BankAccountCarrier to select

**********************************************************************************/
select '11' as queryid ,
		 Payment_ID,
		 Customer_ID, 
		 Payment_Deposit_Date, 
		 Payment_Entered_Date,
		 Payment_Type_Desc			as Payment_Type, 
		 Bank_Acct_Name, 
		 legal.SUNGLLegalEntityCode	as	LegalEntity,	
		Cast(' ' as varchar(15))         as Line_Of_Business, 	
		Cast(' ' as varchar(15))			as FinProdGrpCd,
		Cast(' ' as varchar(15))			as BranchCD,
		Cast(' ' as varchar(15))			as ASLOB,
		Cast(' ' as varchar(15))			as PolicyState,
		Cast(' ' as varchar(15))			as BusinessType,  
	    Cast(' ' as Varchar(15))         as AssumedDirect, 
		 DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_DEPOSIT_DATE)), DATEADD(m,1,PAYMENT_DEPOSIT_DATE)) as Accounting_Period	,
		Case 
			When bill_payment.payment_amt is null then 0 
			else Cast(bill_payment.payment_amt as decimal(16,2)) 
		end as Amount,
		bank_account.Bank_Acct_GL_Number
		--,Company
		,bank_account.CARRIER BankAccountCarrier			
from  SRC_DRW_DB.dbo.EDW_AR_BILL_PAYMENT bill_payment 
join	SRC_DRW_DB.dbo.EDW_AR_PAYMENT_TYPE payment_type
			on bill_payment.payment_type = payment_type.payment_type_id  
join	SRC_DRW_DB.dbo.EDW_AR_BANK_ACCOUNT bank_account
			on bill_payment.bank_acct_id = bank_account.bank_acct_id			 
join DM_DataStandard.AR.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
			ON legal.LegalEntityCode = bank_account.CARRIER
		Where bill_payment.payment_type between 1 and 4
		group by BANK_ACCT_NAME, 
					 Payment_ID,
					Customer_ID, 
					legal.SUNGLLegalEntityCode,
					payment_type, 
					PAYMENT_DEPOSIT_DATE,
					PAYMENT_ENTERED_DATE, 
					PAYMENT_TYPE_DESC,
					bill_payment.payment_amt,
					bank_account.Bank_Acct_GL_Number
					--,Company
					,bank_account.CARRIER

