CREATE View [dbo].[vw_AR_Allocation_Bank_Acct_Name]
As
	/**********************************************************************************
**     Name:   [dbo].[vw_AR_Allocation_Bank_Acct_Name]
**     Desc:    Summarizes the Applied Payments by Bank Account as Legal Entity
**                 using Applied Payment Amounts 
**                
** 
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     02/14/2011   CJ                        Updated to calculate Accounting Period 
**                                                  from Payment Applied Date not Payment Deposit Date 
**     06/08/2011   VB                        For Payment Applied Date, instead of getting the month end date, get the ACTUAL Payment Applied Date
**												And also updated the Group by to use the accounting period.
**     03/14/2013   VB                        Update the Join condition with Legal Entity Map to use the Carrier column instead of Bank Account Name
**     04/23/2013   VB				          Added ,bank_account.CARRIER BankAccountCarrier to select
**********************************************************************************/
select		 '22' as queryid ,
					bill_payment.Payment_ID,
					bill_payment.Customer_ID,
					--customer_bill.SUBID, 
					--customer_bill.BILL_ID, 
					--customer_bill_item.BILL_ITEM_ID,
					--customer_bill_item.Policy_Number,
					Convert(Varchar(08),sandbox.dbo.GetLastDateMonth(Payment_Deposit_Date),112) as Payment_Deposit_Date, 
					Convert(Varchar(08),sandbox.dbo.GetLastDateMonth(Payment_Entered_Date),112) as Payment_Entered_Date,  
					Convert(Varchar(08),Payment_Applied_Date,112)  as Payment_Applied_Date, 
					--PAYMENT_TYPE_DESC						as payment_type, 
					BANK_ACCT_NAME,
					Cast(' '   as Varchar(15))					as FinProdGrpCd,
					Cast(' '   as Varchar(15))  					as BranchCD,
					Cast(' '   as Varchar(15))					as ASLOB,
					Cast(' '   as Varchar(15))					as PolicyState,
					Cast(' '   as Varchar(15))					as BusinessType,	
   				    cast(' '   as Varchar(15))					as  AssumedDirect, 
					cast(' '   as Varchar(15))	                as Line_Of_Business, 
					legal.LegalEntityCode						as SourceLegalEntity,	
					legal.SUNGLLegalEntityCode				as LegalEntity,	
					Customer_Bill_Item.carrier					as Company,	
					DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_Applied_DATE)), DATEADD(m,1,PAYMENT_Applied_DATE)) as accounting_period,   
					Sum(Cast(PAYMENT_APPLIED.PAYMENT_APPLIED_AMT as Decimal(16,2))) * -1 as Amount
					,BANK_ACCT_GL_NUMBER
					,bank_account.CARRIER BankAccountCarrier
		from	SRC_DRW_DB.dbo.EDW_AR_BILL_PAYMENT bill_payment 
		--join	SRC_DRW_DB.dbo.EDW_AR_PAYMENT_TYPE payment_type
		--		on bill_payment.payment_type = payment_type.payment_type_id 
    	join	SRC_DRW_DB.dbo.EDW_AR_BANK_ACCOUNT bank_account
				on  bill_payment.bank_acct_id = bank_account.bank_acct_id
		join	SRC_DRW_DB.dbo.EDW_AR_PAYMENT_APPLIED payment_applied
				on  bill_payment.payment_id = PAYMENT_APPLIED.PAYMENT_ID
		join	SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL_ITEM customer_bill_item
				on PAYMENT_APPLIED.bill_item_id = CUSTOMER_BILL_ITEM.bill_item_id
		join 	SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL customer_bill
				on customer_bill_item.BILL_ID = customer_bill.BILL_ID	
  	--left join  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_ALL submission
	--			on customer_bill.SubID =  	submission.SUBID	
	left	 join DM_DataStandard.AR.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
						ON legal.LegalEntityCode = bank_account.carrier	-- Updated to use Carrier from Bill Item instead of Bank Account Name	
where bill_payment.payment_type between 1 and 4
    and Customer_Bill_Item.carrier	is not null
    
group by BANK_ACCT_NAME, 
			bill_payment.Payment_ID,
			bill_payment.Customer_ID,
			--customer_bill.SUBID, 
			--customer_bill.BILL_ID, 
			--customer_bill_item.BILL_ITEM_ID,
			--customer_bill_item.Policy_Number,
			-- payment_type, 
			 Customer_Bill_Item.carrier, 
			 legal.LegalEntityCode,
			 legal.SUNGLLegalEntityCode,
			Convert(Varchar(08),dbo.GetLastDateMonth(Payment_Deposit_Date),112), 
			Convert(Varchar(08),dbo.GetLastDateMonth(Payment_Entered_Date),112),  
			Convert(Varchar(08),Payment_Applied_Date,112),
			DATEADD(dd, -DAY(DATEADD(m,1,PAYMENT_Applied_DATE)), DATEADD(m,1,PAYMENT_Applied_DATE))
			--PAYMENT_Applied_DATE
			,BANK_ACCT_GL_NUMBER
			,bank_account.CARRIER

