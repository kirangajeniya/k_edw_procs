-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SUNGL_GetMonthEndDay






CREATE Procedure [dbo].[usp_SUNGL_GetMonthEndDay] 				
					@LogicalDate datetime
						
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetMonthEndDay] 
**     Desc:    Gets the Month End Day for the Accounting Period being sent in 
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


Select  REPLICATE('0',2 - LEN(Datepart(day,@LogicalDate))) +  Cast(Datepart(day,@LogicalDate) as char(02)) 
    

 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage
End Catch 









