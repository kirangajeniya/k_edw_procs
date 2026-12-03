-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_ICP





CREATE Procedure [dbo].[usp_Insert_Subledger_ICP] 
				@SubjectArea varchar(50),
				@Period varchar(10),
				@FileSuffix varchar(03),
				@LegalEntity varchar(25)
				
as				

Begin Try 
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_ICP]  
**     Desc:    Inserts to the dbo Sub Ledger table 
**                 By Subject Area.  Subject Area is passed in as a variable. 
**                 By Accounting Period = the month to be loaded
** 
**     Tables: dbo.SubLedger, admin.AccountingTreatment, admin.AccountingTreatmentCustomizations
**                admin.AccountingTreatmentControl
**
**                      
**		Used By the SUNGL_Claim_Entries and SUNGL_Journal_Entries SSIS Packages    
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

-----------------------------------------------------------------------------------------
----  Testing only -reset when your done
---------------------------------------------------------------------------------------
--    --          Declare  	@SubjectArea varchar(50),
--				--			@Period varchar(10),
--				--			@LegalEntity varchar(15)	
--				--Set @SubjectArea = 'CASH'
--				--Set @Period = '2009012'
--				----Set @LegalEntity = 'DNA'  			
							      
			      
							      
---------------------------------------------------------------------------------------------------
-----  The accounting period input parameter should be a valid date                   
-----  If it is not a valid date then return and error and exit
-----------------------------------------------------------------------------------------------------                           
----        if (isdate(@period)  <> 1) and (LEN(@period) <> 8)  
----			Begin 
----			  Set @ErrorMessage = 	 'The Accounting Period Input Parameter' + @period  + ' date must be a valid date - Please re-enter date';
----			  Set @ErrorSeverity = 16
----			  Set @ErrorState = 1	
----              RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
----             end 
   
----         if (isdate(@period) = 1) and (LEN(@period) = 8)  
----				Begin
----				Set @Accounting_Period = Cast(@Period as datetime)   
----				End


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
	   at.ICPAccountingTreatmentID,																--Use the ICP Account Treatment Control ID to create the ICP transaction 
	   ar.Period,																						    --The period the treansaction was entered in  
		(Select b.AccountCode																		--Get the ICP Account Code from
			from admin.AccountingTreatment a													--The Accounting Treatment Control Table for the ICP Treatment ID
			join  admin.AccountingTreatmentControl b											
			  on  a.AccountingTreatmentID = at.ICPAccountingTreatmentID            -- Go get the ICP Account Code that relates to the base  
			  and a.AccountingTreatmentID = b.AccountingTreatmentID					 -- Accounting Treatment table self referencing  
			  Where b.AccountingTreatmentControlID =										 -- guarentees one row returned per coorilated subquery 
						(Select min(AccountingTreatmentControlID) 
						  from admin.AccountingTreatmentControl x
						  Where x.AccountingTreatmentID = a.AccountingTreatmentID) )  as AccountCode,															
        Convert(int,(Convert(Varchar(08),GETDATE(),112))	)			as TransactionDate,  --convert today to an int date
        Case 
			When Anal_T0 = 'FL'																		   --Florida gets a 50% while all other states get 85% of the amount	
				Then ar.Amount * .50											
			Else
				ar.Amount * .85	 
        End																				as Amount,
        ar.DebitCredit																	as CreditDebit,				
        ar.ConversionCode															as ConvesrionCode,		-- This isn't multi currency yet, so this is hard coded
        ar.ConversionRate															as ConverationRate,		-- same as above,
        Case 
			When Anal_T0 = 'FL'
				Then ar.Amount * .50
			Else
				ar.Amount * .85	 
       End																					as OtherAmount,			-- Same calc since there is no multi currency
       'ICP'																				as JournalType,			-- ICP Transactions
       'EDW'																				as JournalSource,			-- TheSource is always EDW 
       ar.TransactionReference														as TransactionReference,		
       ar.Description																	as Description,
       cus.LegalEntity																	as LegalEntity,		--Derrived from Account Treatment table
       Anal_T0																			as [ANAL_T0],   -- State from policy Darwin Derrived from SUBID
       Anal_T1																			as [ANAL_T1],   -- US Business Type Darwin Derrived from SubID
	   Anal_T2																			as [ANAL_T2],   -- Line of Business Darwin Derrived from Subid
       Anal_T3																			as [ANAL_T3],   -- Stays blank
       Anal_T4																			as [ANAL_T4],   -- Stays blank
       Anal_T5																			as [ANAL_T5],   -- Stays blank
       Anal_T6																			as [ANAL_T6],   -- Stays blank
       Anal_T7																			as [ANAL_T7],   -- Branch/office
       Anal_T8																			as [ANAL_T8],   -- Assumed/Direct
       Anal_T9																			as [ANAL_T9],   -- ASLOB Code
       null																					as DueDate, -- We don't need to use this field
      GETDATE()																		as DateAdded
from dbo.subledger ar
join  admin.AccountingTreatmentControl cnt                   -- Load our accounting treatment
              on ar.AccountingTreatmentID = cnt.AccountingTreatmentID
join  admin.AccountingTreatment at                                  -- Accounting Treatment
              on cnt.AccountingTreatmentID = at.AccountingTreatmentID           
              and  at.SubjectArea = @SubjectArea					--Limit to the Subject Area passed in
              and  at.FileSuffix = @FileSuffix							--Limit to the File Suffix Passed in             
join  admin.AccountingTreatmentCustomizations cus
              on cus.AccountingTreatmentID = at.AccountingTreatmentID
              and cus.LegalEntity = @LegalEntity					--Limit to the LegalEntity Passed in 
where cnt.AccountingTreatmentControlID = (Select min(AccountingTreatmentControlID) 
															from admin.AccountingTreatmentControl x
															Where x.AccountingTreatmentID = cnt.AccountingTreatmentID) 
 and substring(ar.Period,6,2)  = Substring(@Period,6,2)	   --  Limit to the Accounting Period Month	
 and substring(ar.Period,1,4)  = Substring(@Period,1,4) 	   --  Limit to the Accounting Period Year 
  Group by 	at.AccountingTreatmentID,
				at.ICPAccountingTreatmentID, 
				at.Treatment, 
				ar.Period,
				cnt.AccountCode,
				ar.Amount,
				ar.DebitCredit,
				ar.ConversionCode,		
				ar.ConversionRate,
				ar.OtherAmount,
				ar.TransactionReference,
				ar.Description,
				cus.legalEntity,
				Anal_T0,																	 
				Anal_T1,																	 
				Anal_T2,																 
				Anal_T3,																 
				Anal_T4,																 
				Anal_T5,																 
				Anal_T6,																	 
				Anal_T7,																	 
				Anal_T8,																	 
				Anal_T9	
Order By 	at.AccountingTreatmentID,
				at.ICPAccountingTreatmentID, 
				at.Treatment,
				ar.Period,
				cnt.AccountCode,
				ar.Amount,
				ar.DebitCredit,
				ar.ConversionCode,		
				ar.ConversionRate,
				ar.OtherAmount,
				ar.TransactionReference,
				ar.Description,
				cus.legalEntity,
				Anal_T0,																	 
				Anal_T1,																	 
				Anal_T2,																 
				Anal_T3,																 
				Anal_T4,																 
				Anal_T5,																 
				Anal_T6,																	 
				Anal_T7,																	 
				Anal_T8,																	 
				Anal_T9	
								
          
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








