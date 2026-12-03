-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SUNGL_GetTransactionDate







CREATE Procedure [dbo].[usp_SUNGL_GetTransactionDate] 
					@LogicalDate datetime				
					
						
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetTransactionDate] 
**     Desc:    Gets the TransactionDate for the Accounting Period being sent in 
**                 By Accounting Period Date.  Accounting Period Date is passed in as a variable.
**                 Format Accounting Period 
** 
**     Tables: Earnings.dbo.stg_tds_ep_time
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
		  ,@AccountingPeriod datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0		

--Declare @LogicalDate datetime = '01-01-2010'

Select Convert(varchar(08),@LogicalDate,112)  
    
 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage
End Catch 










