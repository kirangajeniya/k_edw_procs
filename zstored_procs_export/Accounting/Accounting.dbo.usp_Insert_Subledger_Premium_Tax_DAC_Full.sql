-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_Premium_Tax_DAC_Full















CREATE Procedure [dbo].[usp_Insert_Subledger_Premium_Tax_DAC_Full]
	  
		
		 
	
	 

				
as				

Begin Try 
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_Premium_Tax_DAC]  for a specific period
**     Desc:    Inserts to the dbo Sub Ledger table 
**                 By Accounting Period = the data to be loaded
**                 Schedule Monthly 
** 
**     Tables:   dbo.vw_SUNGL_Premium_Tax_DAC 
**
**      Treatments:
**                 'Premium Tax DAC'           AccountingTreatmentid = 30  
**
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     12/01/2010   CJ                        Created Procedure  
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

  	      
----------------------------------------  Insert Monthly Premium Tax DAC -------------------------------------------
---------------------------------------  Prem Amt ----------------------------------------------------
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
           ,[DateAdded]
           ,CATA_LOB
           ,SourceSystem
           ,Policy_Number  )
select 
		CT.AccountingTreatmentID,
		CR.Accounting_Period                                 as AccountingPeriod,
		CT.AccountCode,
       Convert(int,(Convert(Varchar(08),GETDATE(),112))	)		as TransactionDate,  --convert today to an int date
       CR.Amount	* CT.Multiplier												as Amount,							--Misc Fee Amt
       case when CR.Amount  > 0 
			   then CT.CreditDebit 
			   else CT.ContraCreditDebit 
		end															as CreditDebit,
		'USD'															as ConvesrionCode,			--This isn't multi currency yet, so this is hard coded
       1.00															as ConverationRate,			--same as above,
       CR.Amount * CT.Multiplier								as OtherAmount,				--Misc Fee Other Amount
       CT.JournalType                                            as JournalType,				--From Accounting customizations
       CT.JournalSource											as JournalSource,				--From Accounting customizations 
       CT.SunGardAccountCode								as TransactionReference,	--From Accounting Customizations	
       Case when FinProdGroupCd is null then ' ' else FinProdGroupCd end as Description,	--From Darwin based on SUBID
       CR.LegalEntity												as LegalEntity,					--Derrived from Account Treatment table
	   PolicyState													as [ANAL_T0],					--State from policy Darwin Derrived from SUBID
	   BusinessType    											as [ANAL_T1],					--US Business Type Darwin Derrived from SubID
	  Case 
				when CR.LegalEntity in ('DCI', 'DCS', 'DPR')  then CR.FinProdGroupCd 
				Else   REPLACE(Line_Of_Business,'P1','GEN') 				
	   end																as [ANAL_T2],					--Line of Business Non-Cata FinProd for Cata
       ' '																as [ANAL_T3],					--Stays blank
       ' '																as [ANAL_T4],   --Stays blank
       ' '																as [ANAL_T5],   --Stays blank
       ' '																as [ANAL_T6],   --Stays blank
        BranchCD  	     											as [ANAL_T7],   --Branch/office
       Case 
			When AssumedDirect = 'ASSUMED' then 'A'
			When AssumedDirect = 'DIRECT' then 'D'  
			Else '               '
			end                                                       as [ANAL_T8],   --Assumed/Direct
       ASLOB															as [ANAL_T9],   -- ASLOB Code
       null																as DueDate,		-- We don't need to use this field
      GETDATE()													as DateAdded,
      REPLACE(Line_Of_Business,'P1','GEN')					as CATA_LOB,
      CT.SourceSystem                                           as SourceSystem,
      Null                                                              as Policy_Number
  
	 FROM (SELECT tax.Accounting_Period, 
						  tax.FinProdGroupCd, 
						  tax.BranchCD, 
						  tax.ASLOB, 
						  tax.PolicyState, 
						  tax.BusinessType, 
						  tax.AssumedDirect, 
						  tax.Line_Of_Business, 
						  tax.LegalEntity, 
						 Sum(Amount) as Amount
						from  Accounting.dbo.vw_SUNGL_Premium_Tax_DAC 	 tax -- Fact table
			--			WHERE ACCOUNTING_PERIOD = @PERIOD 
						Group By
						  tax.Accounting_Period,
						  tax.LegalEntity, 
						  tax.FinProdGroupCd, 
						  tax.BranchCD, 
						  tax.ASLOB, 
						  tax.PolicyState, 
						  tax.BusinessType, 
						  tax.AssumedDirect, 
						  tax.Line_Of_Business				   
						) AS  CR 
				JOIN (SELECT AT.AccountingTreatmentID, 
									cnt.AccountCode, 
									cnt.Multiplier, 
									cnt.CreditDebit, 
									cnt.ContraCreditDebit,
								    'USD' AS CONVERSIONCODE, 
								    1.00 AS CONVERSIONRATE, 
								    cus.JournalType, 
								    cus.JournalSource, 
								    cus.SourceSystem, 
								    cnt.SunGardAccountCode,
								    cus.LegalEntity	
							FROM admin.AccountingTreatmentCustomizations cus
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and   cus.LegalEntity   =  cnt.LegalEntity
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
					where  at.SubjectArea     = 'Premium'
					AND cus.SourceSystem = 'DRAGON'		
					AND at.Treatment = 'Premium Tax DAC'
					 ) CT  -- Premium Tax Dac
					ON CR.LegalEntity = CT.LegalEntity
 
 If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for Premium  Tax DAC table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_DRW] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	     
	   

	   	  	   
-------------------------------------------------------------------------------------------------------------------------------------------	  	  
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 












































