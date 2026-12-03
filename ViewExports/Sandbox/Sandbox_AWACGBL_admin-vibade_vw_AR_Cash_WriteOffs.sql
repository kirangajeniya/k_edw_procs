CREATE View [vw_AR_Cash_WriteOffs] 
as 
/**********************************************************************************
**     Name:  dbo.vw_AR_Cash_WriteOffs 
**     Desc:    This summarizes Cash Write Offs using the 
**                 Bill Payment Amount from the Bill Payment table as a source for the totals
				and using the WRITE_OFF Column and BILL_ITEM_ID column
** 
**                      
**		Used By the usp_Insert_Subledger_DRW to insert summarized Cash AR Treatments to the SubLedger Table    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     10/13/2011   Vikram Bade	          Initial Version
**     10/21/2011   Vikram Bade	          Commented the Code for OverPayment and added Fin Prod, Branch CD and Business Type for UnderPayments.
**     12/01/2011   Vikram Bade	          Commented out the Join to Customer Table as it was filtering out some records.
**     05/13/2013   Vikram Bade	          Added b.POLICY_NUMBER,c.SUBID
**
**********************************************************************************/
select 
	 '44' as queryid ,
	a.PAYMENT_ID,
	Convert(Varchar(08),Accounting.dbo.GetLastDateMonth(NULL),112) as Payment_Deposit_Date, 
	Convert(Varchar(08),Accounting.dbo.GetLastDateMonth(write_off_date),112) as Payment_Entered_Date,  
	Convert(Varchar(08),Accounting.dbo.GetLastDateMonth(Payment_Applied_Date),112)  as Payment_Applied_Date, 
	Cast(b.DEPARTMENT_CODE  as Varchar(15))					as FinProdGrpCd,
	Cast(b.BUSINESSUNITCODE   as Varchar(15))  					as BranchCD,
	Cast(' '   as Varchar(15))					as ASLOB,
	Cast(' '   as Varchar(15))					as PolicyState,
	Cast(b.BUSINESS_TYPE as Varchar(15))					as BusinessType,	
    cast(' '   as Varchar(15))					as  AssumedDirect, 
	cast(' '   as Varchar(15))	                as Line_Of_Business,
	legal.SUNGLLegalEntityCode				as LegalEntity,
	DATEADD(dd, -DAY(DATEADD(m,1,Payment_Applied_Date)), DATEADD(m,1,Payment_Applied_Date)) as accounting_period,
	SUM(Cast(a.payment_applied_amt as Decimal(16,2))) * -1 as Amount
	,'UnderPayment' WriteOffType
	,a.bill_item_id,b.POLICY_NUMBER,c.SUBID,bank_account.BANK_ACCT_GL_NUMBER
From 
	SRC_DRW_DB.dbo.EDW_AR_PAYMENT_APPLIED a
		INNER JOIN SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL_ITEM b
			ON b.bill_item_id = a.bill_item_id
		INNER JOIN SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL c
			ON c.bill_id = b.bill_id
		LEFT JOIN DM_DataStandard.AR.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
			ON legal.LegalEntityCode = carrier
				Left join	SRC_DRW_DB.dbo.EDW_AR_BILL_PAYMENT bill_payment 
				on  bill_payment.payment_id = a.PAYMENT_ID
		    	Left join	SRC_DRW_DB.dbo.EDW_AR_BANK_ACCOUNT bank_account
				on  bill_payment.bank_acct_id = bank_account.bank_acct_id			
	Where  write_off = 'Y'
	Group BY 
			a.PAYMENT_ID,
			b.DEPARTMENT_CODE,
			b.BUSINESSUNITCODE,
			b.BUSINESS_TYPE,
			legal.SUNGLLegalEntityCode,
			Payment_Applied_Date,
			WRITE_OFF,
			write_off_date
			,a.bill_item_id
			,b.POLICY_NUMBER,c.SUBID,bank_account.BANK_ACCT_GL_NUMBER



