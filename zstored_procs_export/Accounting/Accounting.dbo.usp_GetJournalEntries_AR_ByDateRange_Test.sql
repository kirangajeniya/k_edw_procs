-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetJournalEntries_AR_ByDateRange_Test








CREATE Procedure [dbo].[usp_GetJournalEntries_AR_ByDateRange_Test] 								
				@RunDate		 datetime
			
				
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetJournalEntries_AR_ByDateRange_Test] 
**     Desc:    Gets the AR Journal Entries  results for any given 
**                 By Payment Entered Date and Payment Deposit Date
**               
** 
**     Tables:  dbo.vw_SunGL_JournalEntries_AR - View of dbo subledger_AR 
**            
**		Used By the LG_SUNGL SSIS Packages    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**
**********************************************************************************/
Begin Try 

Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@Accounting_Period datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0		

SELECT [Account Code] 
      , [Filler1] 
      , [Account Period] 
      , [Transaction Date] 
      , [Filler2]
      , [Record Type]  
      , [Source] 
      , [Journal #] 
      , [Line] 
      , [Filler3] 
      , [Amount]    
      , [DR\CR] 
      , [Alloc Mark] 
      , [Journal Type] 
      , [Journal Source]  
      , [Trans Ref] 
      , [Filler4] 
      , Cast([Description] AS CHAR(25))  
      , [Entry Date] 
      , [Entry Period] 
      , [Due Date] 
      , [Payment] 
      , [Alloc ref] 
      , [P\A date] 
      , [P\A Period] 
      , [Filler7]
      , [Asset Code] 
      , [Filler5] 
      , [Conversion Code] 
      , [Conversion Rate]  
      , [Filler8] 
      , [Other Amount] 
      , [Filler10]
      , [Dec Places]
      , [Operator ID] 
      , [Nxt Pd Rev] 
      , [text linked] 
      , [Rough] 
      , [In Use] 
      , [Analysis Code 0] 
      , [Analysis Code 1] 
      , [Analysis Code 2] 
      , [Analysis Code 3] 
      , [Analysis Code 4] 
      , [Analysis Code 5] 
      , [Analysis Code 6] 
      , [Analysis Code 7]  
      , [Analysis Code 8] 
      , [Analysis Code 9] 
      , [Post Date] 
      , [Filler6]  
      ,Payment_Deposit_Date
      ,Payment_Entered_Date
      ,Bank_Acct_Name
      ,Company
      ,QueryID
   FROM [dbo].[vw_SunGL_JournalEntries_AR]
Where SubjectArea =  'Cash'
 and AccountingTreatmentID in (8, 32, 51, 52, 53, 54)    
 and ((payment_entered_date = @RunDate and payment_deposit_date <= @RunDate) 
    or (payment_entered_date < @RunDate and payment_deposit_date = @RunDate))
ORDER BY
      [Analysis Code 0]
      ,[Analysis Code 1]
      ,[Analysis Code 2]
      ,[Analysis Code 3]
      ,[Analysis Code 4]
      ,[Analysis Code 5]
      ,[Analysis Code 6]
      ,[Analysis Code 7]
      ,[Analysis Code 8]
      ,[Analysis Code 9]
      ,[DR\CR]


If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Select Failed for Query from dbo.[usp_GetJournalEntries_AR_ByDateRange_Test]'  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 






