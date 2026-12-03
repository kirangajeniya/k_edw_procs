-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_AR_Full




















CREATE Procedure [dbo].[usp_Insert_Subledger_AR_Full]
	 
		 
						
as				

Begin Try 
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_AR]  
**     Desc:    Inserts to the dbo Sub Ledger table 
**                 By Subject Area.  Subject Area is passed in as a variable. 
**                 By Accounting Period = the month to be loaded
** 
**     Tables: dbo.SubLedger, admin.AccountingTreatment, admin.AccountingTreatmentCustomizations
**                admin.AccountingTreatmentControl
**
**     Views:	
**					dbo.vw_AR_Payments_By_Account_Debit			-- Applied and Unapplied Payments
**					dbo.vw_AR_Payments_By_Account_Credit			-- Applied and Unapplied Payments
**					dbo.vw_AR_RecType3_Payments_By_Account   -- Intercompany Transfers
**					dbo.vw_AR_RecType4_Payments_By_Account   -- Intercompany Transfers
**					dbo.vw_AR_RecType5_Payments_By_Account   -- Intercompany Transfers
**                      
**		Used By the SUNGL_Claim_Entries and SUNGL_Journal_Entries SSIS Packages    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     01/13/2011   CJ                        Updated for Source System
**
**********************************************************************************/
Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@Accounting_Period datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0					  
----------------------------------------------------------------------------------------
--  Use this procedure to Insert New Darwin Cash entries to the Accounting Database dbo.Subledger_AR table
--  Pass in the Subject Area and AccountingPeriod.
--  Insert the rows from Darwin using the following views:
--       dbo.vw_AR_Cash_Receipts  - Records Cash Received to the Bank Account
--       dbo.vw_AR_Allocations - Records Paymets Applied by Carrier
--       dbo.vw_AR_Applied - When the Payment Applied Date is for a prior period deposit date
--                                    create needed postings to move the cash to the proper accounts 
----------------------------------------------------------------------------------------

---------------------------------------------------------------------------------------
--  Testing only -reset when your done
-------------------------------------------------------------------------------------
    --          Declare  	@Period varchar(10),
				--Set @Period = '2009012'
 			
	      
							      


INSERT INTO [Accounting].[dbo].[SubLedger_AR]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
           ,[ANAL_T1]
           ,[ANAL_T2]
           ,[ANAL_T3]
           ,[ANAL_T4]
           ,[ANAL_T5]
           ,[ANAL_T6]
           ,[ANAL_T7]
           ,[ANAL_T8]
           ,[ANAL_T9]
           ,[DueDate]
           ,[DateAdded]
           ,Payment_Deposit_Date
           ,Payment_Entered_Date
           ,Bank_Acct_Name
           ,Company
           ,QueryID
           ,Payment_ID
           ,Payment_Applied_Date
           ,SourceSystem
           ,Policy_Number   )    
          
----------------------------------------------------------------------------------------------------------------------                 
------------------------------------------------ Cash Receipts -------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------
           
select 
		admn.AccountingTreatmentID,
	Cast(Datepart(year,ar.Accounting_Period) as Char(04))  + '0' +	
	REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  Cast(Datepart(month,ar.Accounting_Period) as char(02)) 
																		 as AccountingPeriod,
		admn.AccountCode											 As AccountCode,
       Convert(int,(Convert(Varchar(08),ar.Payment_Entered_Date,112))	)		as TransactionDate,  --convert today to an int date
       ar.Amount	* admn.multiplier							as Amount,
        case when ar.Amount  > 0 
			   then  admn.CreditDebit
			   else admn.ContraCreditDebit
		end															as CreditDebit,
       'USD'															as ConvesrionCode,		-- This isn't multi currency yet, so this is hard coded
       1.00															as ConverationRate,		-- same as above,
       ar.Amount	* admn.multiplier							as OtherAmount,			-- Same calc since there is no multi currency
       admn.JournalType                                         as JournalType,			-- From Darwin Gross Earnings Table
       admn.JournalSource									    as JournalSource,			-- From Darwin Gross Earnings Table 
       Convert(Varchar(08),ar.Payment_Deposit_Date,112)		as TransactionReference,		
       FinProdGrpCd												as Description,    	--From Darwin based on SUBID
       admn.LegalEntity												as LegalEntity,		--Derrived from Account Treatment table
       ' '																as [ANAL_T0],   -- State from policy Darwin Derrived from SUBID
       ' '																as [ANAL_T1],   -- US Business Type Darwin Derrived from SubID
	   ' '   															as [ANAL_T2],   -- Line of Business Darwin Derrived from Subid
       ' '																as [ANAL_T3],   -- Stays blank
       ' '																as [ANAL_T4],   -- Stays blank
       ' '																as [ANAL_T5],   -- Stays blank
       ' '																as [ANAL_T6],   -- Stays blank
	   ' '			  													as [ANAL_T7],   -- Branch/office
		' '																as [ANAL_T8],   -- Assumed/Direct
		' '																as [ANAL_T9],   -- ASLOB Code
       null																as DueDate, -- We don't need to use this field
      GETDATE()
      ,Payment_Deposit_Date
      ,Payment_Entered_Date
      ,ar.Bank_Acct_Name
      ,ar.Bank_Acct_Name as Company
      ,QueryID
      ,Payment_ID	
      ,null
      ,admn.SourceSystem
      ,null
  FROM Accounting.dbo.vw_AR_Cash_Receipts_Bank_Acct_Name  ar
  JOIN (SELECT AT.AccountingTreatmentID, 
 					cnt.AccountCode, 
					cnt.Multiplier, 
					cnt.CreditDebit, 
					cnt.ContraCreditDebit,
					'USD' AS CONVERSIONCODE, 
					1.00 AS CONVERSIONRATE, 
					cus.JournalType, 
					cus.JournalTypeYE, 
					cus.JournalSource, 
					cus.SourceSystem,
					cnt.SunGardAccountCode,
					cnt.Bank_Acct_Name,
					cnt.Company,
					cus.LegalEntity as legalEntity,
					legal.LegalEntityCode	as SourceLegalEntity		
			FROM  admin.AccountingTreatmentCustomizations cus
			inner join DM_DataStandard.AR.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
						ON legal.SUNGLLegalEntityCode = cus.LegalEntity  						
			Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
						on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
     					and    cnt.LegalEntity = legal.SunGLLegalEntityCode   					   
			inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
						on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
			where  at.SubjectArea     = 'AR'
			   AND at.Treatment = 'AR Receipts'
				AND cnt.Company is null )  admn --  AccountingTreatmentid = 73 
 --ON ar.Legalentity = admn.SourceLegalEntity
 ON ar.Legalentity = admn.LegalEntity 
  --and ar.Bank_Acct_Name = admn.Bank_Acct_Name	
   Where   ar.Accounting_Period >= '2009-09-30' 
       and ar.Amount <> 0              
	--and	REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  
    -- 		Cast(Datepart(month,ar.Accounting_Period) as char(02))  = Substring(@Period,6,2)
	 --and	Cast(Datepart(year,ar.Accounting_Period) as Char(04)) = Substring(@Period,1,4) 	   --  The Accounting Period being loaded


-------------------------------------------------------------------------------------------------------------------
----------------------- Cash Allocation  - Part 1 - Who is Sending the Cash -----------------------------------------
-------------------------------------------------------------------------------------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger_AR]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
           ,[ANAL_T1]
           ,[ANAL_T2]
           ,[ANAL_T3]
           ,[ANAL_T4]
           ,[ANAL_T5]
           ,[ANAL_T6]
           ,[ANAL_T7]
           ,[ANAL_T8]
           ,[ANAL_T9]
           ,[DueDate]
           ,[DateAdded]
           ,Payment_Deposit_Date
           ,Payment_Entered_Date
           ,Bank_Acct_Name
           ,Company
           ,QueryID
          ,Payment_ID
           ,Payment_Applied_Date 	
          ,SourceSystem
           ,Policy_Number   )          
  select 
		admn.AccountingTreatmentID,
	Cast(Datepart(year,ar.Accounting_Period) as Char(04))  + '0' +	
	REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  Cast(Datepart(month,ar.Accounting_Period) as char(02)) 
																		as AccountingPeriod,
		admn.AccountCode										as AccountCode,
       Convert(int,(Convert(Varchar(08),Payment_Entered_Date,112))	)		as TransactionDate,  --convert today to an int date
       ar.Amount * admn.Multiplier							as Amount,
        admn.CreditDebit											as CreditDebit,
       'USD'															as ConvesrionCode,		-- This isn't multi currency yet, so this is hard coded
       1.00															as ConverationRate,		-- same as above,
       ar.Amount* admn.Multiplier								as OtherAmount,			-- Same calc since there is no multi currency
       admn.JournalType                                         as JournalType,			-- From Darwin Gross Earnings Table
       admn.JournalSource										as JournalSource,			-- From Darwin Gross Earnings Table 
       Convert(Varchar(08),ar.Payment_Deposit_Date,112)							as TransactionReference,		
       FinProdGrpCd												as Description,    	--From Darwin based on SUBID
       admn.LegalEntity											as LegalEntity,		--Derrived from Account Treatment table
       ' '																as [ANAL_T0],   -- State from policy Darwin Derrived from SUBID
       ' '																as [ANAL_T1],   -- US Business Type Darwin Derrived from SubID
       ' '									 							as [ANAL_T2],   -- Line of Business Darwin Derrived from Subid
       ' '																as [ANAL_T3],   -- Stays blank
       ' '																as [ANAL_T4],   -- Stays blank
       ' '																as [ANAL_T5],   -- Stays blank
       ' '																as [ANAL_T6],   -- Stays blank
	   ' '			  													as [ANAL_T7],   -- Branch/office
	   ' '																as [ANAL_T8],   -- Assumed/Direct
	   ' '																as [ANAL_T9],   -- ASLOB Code
       null																as DueDate, -- We don't need to use this field
      GETDATE()
      ,Payment_Deposit_Date
      ,Payment_Entered_Date
      ,admn.Bank_Acct_Name
      ,admn.Company as Company
      ,QueryID
      ,Payment_ID	
      ,Payment_Applied_Date 
      ,admn.SourceSystem
      ,null		
  FROM Accounting.dbo.vw_AR_Allocation_Bank_Acct_Name ar
 JOIN (SELECT AT.AccountingTreatmentID, 
 					cnt.AccountCode, 
					cnt.Multiplier, 
					cnt.CreditDebit, 
					cnt.ContraCreditDebit,
					'USD' AS CONVERSIONCODE, 
					1.00 AS CONVERSIONRATE, 
					cus.JournalType, 
					cus.JournalTypeYE, 
					cus.JournalSource, 
					cus.SourceSystem,
					cnt.SunGardAccountCode,
					cnt.LegalEntity as legalEntity,
					cnt.Bank_Acct_Name as Bank_Acct_Name,
					cnt.Company as Company,
					legal.LegalEntityCode	as SourceLegalEntity					
			FROM  admin.AccountingTreatmentCustomizations cus
			inner join DM_DataStandard.AR.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
						ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
			Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
						on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
     					and    cnt.LegalEntity = legal.SUNGLLegalEntityCode      		   
			inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
						on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
			where  at.SubjectArea     = 'AR'
			   AND at.Treatment = 'AR Allocations'
			  and cnt.Company is not null )  admn --  AccountingTreatmentid = 74
 	ON  ar.LegalEntity = admn.LegalEntity
 	and ar.SourceLegalEntity = admn.SourceLegalEntity 
 	and ar.Bank_Acct_Name = admn.Bank_Acct_Name
 	and ar.Company = admn.Company
 Where   ar.Accounting_Period >= '2009-09-30' 
 --  and ar.Bank_Acct_Name = 'DPUI'   
   and ar.Bank_Acct_Name <> ar.Company
   and ar.Amount <> 0              
 --  and	 REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  
--			Cast(Datepart(month,ar.Accounting_Period) as char(02))  = Substring(@Period,6,2)
--   and	 Cast(Datepart(year,ar.Accounting_Period) as Char(04)) = Substring(@Period,1,4) 	   --  The Accounting Period being loaded
 
---------------------------------------------------------------------------------------------------------------------- 
----------------------------- Allocations -Part 2  ----  Who is Receiving the Cash   -----------------------------------  
--------------------------------------------------------------------------------------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger_AR]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
           ,[ANAL_T1]
           ,[ANAL_T2]
           ,[ANAL_T3]
           ,[ANAL_T4]
           ,[ANAL_T5]
           ,[ANAL_T6]
           ,[ANAL_T7]
           ,[ANAL_T8]
           ,[ANAL_T9]
           ,[DueDate]
           ,[DateAdded]
           ,Payment_Deposit_Date
           ,Payment_Entered_Date
           ,Bank_Acct_Name
           ,Company
           ,QueryID
          ,Payment_ID
           ,Payment_Applied_Date
          ,SourceSystem
          ,Policy_Number   	 )          
  select 
		admn.AccountingTreatmentID,
	Cast(Datepart(year,ar.Accounting_Period) as Char(04))  + '0' +	
	REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  Cast(Datepart(month,ar.Accounting_Period) as char(02)) 
																		as AccountingPeriod,
		admn.AccountCode										as AccountCode,
       Convert(int,(Convert(Varchar(08),Payment_Entered_Date,112))	)		as TransactionDate,  --convert today to an int date
       ar.Amount * admn.Multiplier							as Amount,
        admn.CreditDebit											as CreditDebit,
       'USD'															as ConvesrionCode,		-- This isn't multi currency yet, so this is hard coded
       1.00															as ConverationRate,		-- same as above,
       ar.Amount* admn.Multiplier								as OtherAmount,			-- Same calc since there is no multi currency
       admn.JournalType                                         as JournalType,			-- From Darwin Gross Earnings Table
       admn.JournalSource										as JournalSource,			-- From Darwin Gross Earnings Table 
       Convert(Varchar(08),ar.Payment_Deposit_Date,112)							as TransactionReference,		
       FinProdGrpCd												as Description,    	--From Darwin based on SUBID
       admn.LegalEntity											as LegalEntity,		--Derrived from Account Treatment table
       ' '																as [ANAL_T0],   -- State from policy Darwin Derrived from SUBID
       ' '																as [ANAL_T1],   -- US Business Type Darwin Derrived from SubID
       ' '									 							as [ANAL_T2],   -- Line of Business Darwin Derrived from Subid
       ' '																as [ANAL_T3],   -- Stays blank
       ' '																as [ANAL_T4],   -- Stays blank
       ' '																as [ANAL_T5],   -- Stays blank
       ' '																as [ANAL_T6],   -- Stays blank
	   ' '			  													as [ANAL_T7],   -- Branch/office
	   ' '																as [ANAL_T8],   -- Assumed/Direct
	   ' '																as [ANAL_T9],   -- ASLOB Code
       null																as DueDate, -- We don't need to use this field
      GETDATE()
      ,Payment_Deposit_Date
      ,Payment_Entered_Date
      ,admn.Bank_Acct_Name
      ,admn.Company as Company
      ,QueryID
      ,Payment_ID	
      ,Payment_Applied_Date 
       ,admn.SourceSystem
      ,null 		
  FROM Accounting.dbo.vw_AR_Allocation_Carrier ar
 JOIN (SELECT AT.AccountingTreatmentID, 
 					cnt.AccountCode, 
					cnt.Multiplier, 
					cnt.CreditDebit, 
					cnt.ContraCreditDebit,
					'USD' AS CONVERSIONCODE, 
					1.00 AS CONVERSIONRATE, 
					cus.JournalType, 
					cus.JournalTypeYE, 
					cus.JournalSource, 
					cus.SourceSystem,
					cnt.SunGardAccountCode,
					cnt.LegalEntity as legalEntity,
					cnt.Bank_Acct_name   as Bank_Acct_Name,
					cnt.Company               as Company,
					legal.LegalEntityCode	as SourceLegalEntity
			FROM  admin.AccountingTreatmentCustomizations cus
			inner join DM_DataStandard.AR.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
						ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
			Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
						on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
     					and    cnt.LegalEntity = legal.SUNGLLegalEntityCode   
			inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
						on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
			where  at.SubjectArea     = 'AR'
			   AND at.Treatment = 'AR Allocations'
			   and cnt.Company is not null )  admn --  AccountingTreatmentid = 74
-- ON ar.Bank_Acct_Name = admn.SourceLegalEntity		
 	ON  ar.Company = admn.Company
 	and ar.Bank_Acct_Name = admn.Bank_Acct_Name
 	and ar.LegalEntity = admn.LegalEntity
	and ar.SourceLegalEntity = admn.SourceLegalEntity 
 Where   ar.Accounting_Period >= '2009-09-30'  
   and ar.Bank_Acct_Name <> ar.Company
   and ar.Amount <> 0             
--	and	REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  
--			Cast(Datepart(month,ar.Accounting_Period) as char(02))  = Substring(@Period,6,2)
--	 and	Cast(Datepart(year,ar.Accounting_Period) as Char(04)) = Substring(@Period,1,4) 	   --  The Accounting Period being loaded
 



  
----------------------------------------------------------------------------------------------------------------------                                                                                                         
          
 If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_DRW] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 



































