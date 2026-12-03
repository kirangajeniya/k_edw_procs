-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SUNGL_GetQuaterlyFlag






CREATE Procedure [dbo].[usp_SUNGL_GetQuaterlyFlag] 
					@LogicalDate datetime				
					
						
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetQuaterlyFlag] 
**     Desc:    Gets the Quaterly Flag for the Accounting Period being sent in 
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


Select Case 
	When Datepart(day,@LogicalDate) = '31' and 		datepart(month,@LogicalDate)= '3' then '01'
	When Datepart(day,@LogicalDate) = '30' and 		datepart(month,@LogicalDate)= '6' then '01'
	When Datepart(day,@LogicalDate) = '30' and 		datepart(month,@LogicalDate)= '9' then '01'
	When Datepart(day,@LogicalDate) = '31' and 		datepart(month,@LogicalDate)= '12' then '01'
	else '00'
          end  
          
          
 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage
End Catch 









