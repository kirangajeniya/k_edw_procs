-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_ClaimLosses



CREATE Procedure [dbo].[usp_Insert_Subledger_ClaimLosses] 
						@Period varchar(10)  --format 2010001 
				
as				

Begin Try 
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_ClaimLosses]  
**     Desc:    Inserts to the dbo Sub Ledger table 
**                 By Accounting Period = the month to be loaded
** 
**     Tables: Accounting.dbo.Vendor
**
**     Views:	
**					 
**                      
**		Used By the PKG_ETL_SUNGL_ClaimLosses SSIS Packages    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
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
--  Use this procedure to Insert New Claim Losses entries to the Accounting Database dbo.Subledger table
--  Pass in the AccountingPeriod.
--  Insert the rows from dbo.Vendor Table 
--  Pass back the SQLCode returned
----------------------------------------------------------------------------------------

			      


INSERT INTO [Accounting].[dbo].[SubLedger]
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
           ,[DateAdded])
select 
		at.AccountingTreatmentID,
		v.Period								                        as AccountingPeriod,
		v.AccountCode,
       Convert(int,(v.TransactionDate))						as TransactionDate,  --convert today to an int date
       v.Amount														as Amount,							--Misc Fee Amt
       case when v.Amount  > 0 
			   then cnt.CreditDebit 
			   else cnt.ContraCreditDebit 
		end															as CreditDebit,
		'USD'															as ConvesrionCode,			--This isn't multi currency yet, so this is hard coded
       1.00															as ConverationRate,			--same as above,
       v.Amount * cnt.Multiplier								as OtherAmount,				--Misc Fee Other Amount
       cus.JournalType                                            as JournalType,				--From Accounting customizations
       cus.JournalSource											as JournalSource,				--From Accounting customizations 
      Case 
			When  v.InvoiceNumber is null then DateofLoss
			When  v.InvoiceType = 'IND'	then DateofLoss
 			else	 v.InvoiceNumber 
		end 															as TransactionReference,	 --Transaction Reference
       v.PolicyNumber + v.CLAIMNUMBER					as Description,					--Policy Number + Claim Number 
       v.LegalEntity												as LegalEntity,					--Derrived from Account Treatment table
	   v.STATECODE   											as [ANAL_T0],					--State from policy Darwin Derrived from SUBID
	   v.BUSINESS_TYPE    										as [ANAL_T1],					--US Business Type Darwin Derrived from SubID
	   v.LineOfBusiness 										    as [ANAL_T2],					--Line of Business Darwin Derrived from Subid
       v.AnalysisCode3	  										as [ANAL_T3],					--CostCenterCode
       v.ACCIDENTYEAR 											as [ANAL_T4],					--AccidentYear
       Substring(v.AccountCode,2,1)							as [ANAL_T5],					--1099 payment Type
       v.AnalysisCode6 											as [ANAL_T6],					--Stays blank
       v.BRANCH		  	     									as [ANAL_T7],					--Branch/office
       v.ASSMD_DIRECT_CD                                     as [ANAL_T8],					--Assumed/Direct
       v.ASLOB_CODE												as [ANAL_T9],					-- ASLOB Code
       null																as DueDate,		-- We don't need to use this field
      GETDATE()													as DateAdded
from  Accounting.dbo.Vendor V												-- Fact table
inner join admin.AccountingTreatmentCustomizations cus
		on   cus.SourceSystem = 'iVOS'									-- This could be added to the view or just hard coded		
Inner Join admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
        on cus.AccountingTreatmentID = cnt.AccountingTreatmentID
inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
       on cnt.AccountingTreatmentID = at.AccountingTreatmentID
       and at.Treatment = 'Losses'
where  at.SubjectArea     = 'Claims'									-- This will usually be 'Claim' for Claim Losses
 and v.Period = @Period										--  The Accounting Period being loaded  
Group by v.Period, 
			v.AccountCode,			
			at.AccountingTreatmentID, 
			cnt.AccountCode,
			v.TransactionDate, 
			v.Amount,
			cnt.CreditDebit,
			CNT.ContraCreditDebit,
			cus.JournalType,                                           
			cus.JournalSource,										 
			cus.TransactionReference,
			cnt.Multiplier,
			v.InvoiceNumber,
			v.PolicyNumber, 
			v.CLAIMNUMBER,
			v.LegalEntity,												 
			v.STATECODE,   									 
			v.BUSINESS_TYPE,  
			v.Branch,  										 
			v.LineOfBusiness ,										 
			v.AnalysisCode3,	  									 
			v.ACCIDENTYEAR, 										  
			v.AnalysisCode3, 											 
			v.AnalysisCode6,
			v.ASSMD_DIRECT_CD,  
			v.ASLOB_Code,
			v.DateofLoss,
			v.InvoiceType 											 
	Order by 	at.AccountingTreatmentID,
		v.Period	,							                         
		v.AccountCode,
       Convert(int,(v.TransactionDate))						 												
			 											 
 

 
          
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











