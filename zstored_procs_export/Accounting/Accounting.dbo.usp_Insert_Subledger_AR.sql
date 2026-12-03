-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_AR



CREATE PROCEDURE [dbo].[usp_Insert_Subledger_AR]
		@Period varchar(07)
AS 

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
**     06/08/2011   VB                        Updated for Transaction date for Allocations (CASHA) from Payment_Entered_Date to Payment_Applied_Date
**     10/14/2011   VB                        Added Insert STatements for Underpayment and Overpayment of AR
**     10/21/2011   VB                        KILLED OVERPAYMENT as FINANCE DOES NOT WANT IT. Deleted the code for OVERPAYMENT. Look for PREV VER in SVN for Code.
**     12/21/2011   VB                        Updated WriteOff Query for Legal Entity
**     04/22/2013   VB                        Updated Cash R and Cash A Accounting treatments for multiple bank accounts.
**     05/06/2013   VB                        Commented CASHA and move both of them to SSIS due to severe performance issue during ME.
**     05/13/2013   VB                        Added AWW Logic to WRITE OFF as we are sending T1 for this. Other Treatments do not need AWW Logic.
**     01/08/2014   DZ                        Add condition to filter out canada data
**********************************************************************************/


    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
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
				  --,ar.Bank_Acct_Name as Company
				  ,ar.BankAccountCarrier as Company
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
					ON ar.Legalentity = admn.LegalEntity
			  --and ar.LegalEntity = admn.SourceLegalEntity  
				and ar.BankAccountCarrier = admn.SourceLegalEntity             
				and ar.Bank_Acct_GL_Number = admn.AccountCode -- Create Cash Account Transactions
			   Where   ar.Accounting_Period >= '2009-09-30' 
				   and ar.Amount <> 0 
				   and ar.BANK_ACCT_GL_NUMBER not in ('10357', '10363')             
				and	REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  
						Cast(Datepart(month,ar.Accounting_Period) as char(02))  = Substring(@Period,6,2)
				 and	Cast(Datepart(year,ar.Accounting_Period) as Char(04)) = Substring(@Period,1,4) 	   --  The Accounting Period being loaded
		UNION ALL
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
				  --,ar.Bank_Acct_Name as Company
				  ,ar.BankAccountCarrier as Company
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
						   And cnt.AccountCode = '21111' -- ONLY Create Unapplied Cash Transactions
							AND cnt.Company is null )  admn --  AccountingTreatmentid = 73 
			 ON ar.Legalentity = admn.LegalEntity 
				--and ar.LegalEntity = admn.SourceLegalEntity  
				and ar.BankAccountCarrier = admn.SourceLegalEntity
			   Where   ar.Accounting_Period >= '2009-09-30' 
				   and ar.Amount <> 0     
				    and ar.BANK_ACCT_GL_NUMBER not in ('10357', '10363')            
				and	REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  
						Cast(Datepart(month,ar.Accounting_Period) as char(02))  = Substring(@Period,6,2)
				 and	Cast(Datepart(year,ar.Accounting_Period) as Char(04)) = Substring(@Period,1,4) 	   --  The Accounting Period being loaded


			-------------------------------------------------------------------------------------------------------------------
			----------------------- Cash Allocation  - Part 1 - Who is Sending the Cash -----------------------------------------
			-------------------------------------------------------------------------------------------------------------------
			--Moved this to SSIS Package
			/*INSERT INTO [Accounting].[dbo].[SubLedger_AR]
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
				   Convert(int,(Convert(Varchar(08),Payment_Applied_Date,112))	)		as TransactionDate,  --convert today to an int date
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
				ON  ar.LegalEntity = admn.LegalEntity -- Join Columns between AR table and the Accounting Treatment Data.
				and ar.SourceLegalEntity = admn.SourceLegalEntity 
				and ar.Bank_Acct_Name = admn.Bank_Acct_Name
				and ar.Company = admn.Company
			 Where   ar.Accounting_Period >= '2009-09-30' 
			   and ar.BankAccountCarrier <> ar.Company
			   and ar.Amount <> 0              
			   and	 REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  
						Cast(Datepart(month,ar.Accounting_Period) as char(02))  = Substring(@Period,6,2)
			   and	 Cast(Datepart(year,ar.Accounting_Period) as Char(04)) = Substring(@Period,1,4) 	   --  The Accounting Period being loaded
			*/
			---------------------------------------------------------------------------------------------------------------------- 
			----------------------------- Allocations -Part 2  ----  Who is Receiving the Cash   -----------------------------------  
			--------------------------------------------------------------------------------------------------------------------
			--Moved this to SSIS Package
			/*INSERT INTO [Accounting].[dbo].[SubLedger_AR]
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
				   Convert(int,(Convert(Varchar(08),Payment_Applied_Date,112))	)		as TransactionDate,  --convert today to an int date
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
				ON  ar.Company = admn.Company -- Join Columns between AR table and the Accounting Treatment Data from above Sub Query
				and ar.Bank_Acct_Name = admn.Bank_Acct_Name
				and ar.LegalEntity = admn.LegalEntity
				and ar.SourceLegalEntity = admn.SourceLegalEntity 
			 Where   ar.Accounting_Period >= '2009-09-30'  
			   and ar.BankAccountCarrier <> ar.Company
			   and ar.Amount <> 0             
				and	REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  
						Cast(Datepart(month,ar.Accounting_Period) as char(02))  = Substring(@Period,6,2)
				 and	Cast(Datepart(year,ar.Accounting_Period) as Char(04)) = Substring(@Period,1,4) 	   --  The Accounting Period being loaded
			*/
			 
			----------------------------------------------------------------------------------------------------------------------                                                                                                         
			---------------------------------------------------------------------------------------------------------------------- 
			----------------------------- Write Off -Part 1  ----  UnderPayment -----------------------------------  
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
				   'WRITE-OFF' as TransactionReference,
				   LOBM.LineOfBusinessCode												as Description,    	--From Darwin based on SUBID
				   admn.LegalEntity												as LegalEntity,		--Derrived from Account Treatment table
				   ' '																as [ANAL_T0],   -- State from policy Darwin Derrived from SUBID
				   --BTM.BusinessTypeCode												as [ANAL_T1],   -- US Business Type Darwin Derrived from SubID
				   Convert(Varchar(15),Case
							When isNULL(AP.AwwFlag,'N') = 'Y' Then
								--AWW Policy
								Case 
									When AP.MasterAffiliateFlag = 'M' Then
										BTM.BusinessTypeCode + 'M'
									When AP.MasterAffiliateFlag = 'A' Then
										--Need to know the Branch of Master Policy
										APAE.AFFILIATE_GL_T1CODE Collate Latin1_General_CI_AI
								End
							Else
								--Not AWW Policy
								--Do the Regular thing for T1
								BTM.BusinessTypeCode
						End)
					as [ANAL_T1],
				   LOBM.LineOfBusinessCode											as [ANAL_T2],   -- Line of Business Darwin Derrived from Subid
				   ' '																as [ANAL_T3],   -- Stays blank
				   ' '																as [ANAL_T4],   -- Stays blank
				   ' '																as [ANAL_T5],   -- Stays blank
				   ' '																as [ANAL_T6],   -- Stays blank
				   BM.BranchCode			  										as [ANAL_T7],   -- Branch/office
					' '																as [ANAL_T8],   -- Assumed/Direct
					' '																as [ANAL_T9],   -- ASLOB Code
				   null																as DueDate, -- We don't need to use this field
				  GETDATE() [DateAdded]
				  ,Payment_Deposit_Date
				  ,Payment_Entered_Date
				  ,NULL Bank_Acct_Name
				  ,NULL as Company
				  ,QueryID
				  ,Payment_ID	
				  ,null Payment_Applied_Date
				  ,admn.SourceSystem
				  ,null Policy_Number
			  FROM Accounting.[dbo].[vw_AR_Cash_WriteOffs]   ar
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
								cus.LegalEntity as legalEntity
						FROM  admin.AccountingTreatmentCustomizations cus
						Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment on Accounting Treatment ID and Legal Entity
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity
						inner join  admin.AccountingTreatment at  -- Join to Accounting Treatment Table on Accounting Treatment ID
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
						where  at.SubjectArea     = 'AR'
						   AND at.Treatment = 'AR Write Off'
							AND cnt.Company is NOT null
						)  admn --  AccountingTreatmentid = 244 
						ON ar.Legalentity = admn.LegalEntity 
				Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM -- Join to Business Type Map to get the Business Tyupe
					on BTM.EDWBusinessTypeCode = ar.BusinessType
				Left Outer Join DM_DataStandard.SunGL.BranchMap BM -- Join to Branch Mapping Table
					on BM.EDWBusinessType = ar.BusinessType And BM.EDWBranchCode = ar.BranchCD	
				Left Outer Join DM_DataStandard.SunGL.LineOfBusinessMap LOBM -- Join to Line of Business Mapping Table
					on LOBM.EDWLineOfBusinessCode = ar.FinProdGrpCd
				--AWW Logic Tables
					Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
						ON ar.POLICY_NUMBER + '/' + ar.SUBID = AP.PLCY_NBR	Collate SQL_Latin1_General_CP1_CI_AS		
					Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
						on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI	
								
			   Where   ar.Accounting_Period >= '2009-09-30' 
				   and ar.Amount <> 0    
				  And WriteOffType ='UnderPayment'
				and	REPLICATE('0',2 - LEN(Datepart(month,ar.Accounting_Period))) +  
						Cast(Datepart(month,ar.Accounting_Period) as char(02))  = Substring(@Period,6,2)
				 and	Cast(Datepart(year,ar.Accounting_Period) as Char(04)) = Substring(@Period,1,4) 	   --  The Accounting Period being loaded 	 

						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


