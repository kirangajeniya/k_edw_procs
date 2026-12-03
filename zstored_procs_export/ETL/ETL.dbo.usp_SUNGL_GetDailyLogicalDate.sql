-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SUNGL_GetDailyLogicalDate









CREATE Procedure [dbo].[usp_SUNGL_GetDailyLogicalDate] 
								
					
						
as				
/**********************************************************************************
**     Name:    dbo.[usp_GetDailyLogicalDate] 
**     Desc:    Gets the Daily Logical Date (Yesterday)  
** 
**     Tables: Earnings.dbo.stg_tds_ep_time
**            
**		Used By the LG_AccountingTreatments_Daily    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     12/01/2010   CJ                        Updated to set the incoming Logical Date to Yesterday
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
Declare @Logical_DailyDate datetime
--Declare @CDCDate datetime
--Declare @Year varchar(04)
--Declare @Period varchar(07)
--Declare @Month varchar(02)

Select @Logical_DailyDate = Dateadd(day, -1,getdate()) 
--Select @Year = datepart(Year,@Logical_DailyDate)
--Select @Month = datepart(Month, @Logical_DailyDate)
--Select @Period = @Year + '0' + @Month
--Select @CDCDate = @Logical_DailyDate
Select @Logical_DailyDate		as vdtLogicalDate
--Select @CDCDate					as vdtCDCDate
--Select @Period					as vsPeriod
--Select @Year						as vsYear


 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage
End Catch 












