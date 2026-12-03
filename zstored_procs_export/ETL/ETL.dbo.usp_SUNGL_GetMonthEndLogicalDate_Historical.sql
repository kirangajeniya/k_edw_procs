-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SUNGL_GetMonthEndLogicalDate_Historical









Create Procedure [dbo].[usp_SUNGL_GetMonthEndLogicalDate_Historical] 
					@LogicalDate datetime				
					
						
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetMonthEndLogicalDate_Historical] 
**     Desc:    Gets the Month End Accounting Period being sent in 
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
**     12/01/2010   CJ                        Updated to set the incoming Logical Date to current data - overriding   
**													  the incoming parameter value	
**********************************************************************************/
Begin Try 

Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@AccountingPeriod datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0		


--Declare @LogicalDate datetime
--Set @LogicalDate = '2010-11-01'
Declare @Logical_MonthEndDate datetime

Select @Logical_MonthEndDate = Dateadd(Month, -1,@LogicalDate) 
Select @Logical_MonthEndDate 


 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage
End Catch 












