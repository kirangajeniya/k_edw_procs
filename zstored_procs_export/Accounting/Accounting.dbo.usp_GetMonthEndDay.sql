-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_GetMonthEndDay




CREATE Procedure [dbo].[usp_GetMonthEndDay] 				
					
						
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

Set @AccountingPeriod = dateadd(day,-1,getdate())


--Select @MonthEndDay = (
--					Select Cast(substring(day_code,9,2) as int)				 as DayCode 
--					from earnings.dbo.stg_tds_ep_time
--					where datepart(year,date_time) = datepart(year,cast(@AccountingPeriod as datetime))
--						and datepart(month, date_time) = datepart(month, cast(@AccountingPeriod as datetime))
--						and datepart(day, date_time) = datepart(day, cast(@AccountingPeriod as datetime))
--						) 

--Select @LogicalDate = @AccountingPeriod

--Select @CDCDate = @AccountingPeriod

Declare @vdtLogicalDate datetime 
Select @vdtLogicalDate = CAST(CONVERT(VARCHAR,etldata,120) AS datetime)
FROM EDW_Staging.dbo._ETLControl WHERE etlkey='BUILD_DATE'

SELECT 'BuildDate '				as 'ControlType', 
			'  '							as 'ControlFlag', 
			CAST(CONVERT(VARCHAR,etldata,120) AS datetime) as 'ControlDate'
			FROM EDW_Staging.dbo._ETLControl 
			WHERE etlkey='BUILD_DATE' 
union all
SELECT 'CDCDate  '				as 'ControlType',
		    '  '							as 'ControlFlag', 
		   CAST(CONVERT(VARCHAR,etldata,120) AS datetime) as 'ControlDate'
			FROM EDW_Staging.dbo._ETLControl WHERE etlkey='CDC_DATE' 
union all
SELECT 'MonthEnd '				as 'ControlType', 
			CAST(CONVERT(VARCHAR,etldata,120) AS varchar(02)) as 'ControlFlag',
			'1900-01-01'			as 'ControlDate'
	FROM EDW_Staging.dbo._ETLControl WHERE etlkey='Month_End_Day' 
union all	
Select 'Quarterly '					as 'ControlType',   
			Case 
				When Datepart(day,@vdtLogicalDate) = '31' and datepart(month,@vdtLogicalDate)= '3' then '01'
				When Datepart(day,@vdtLogicalDate) = '30' and datepart(month,@vdtLogicalDate)= '6' then '01'
				When Datepart(day,@vdtLogicalDate) = '30' and datepart(month,@vdtLogicalDate)= '9' then '01'
				When Datepart(day,@vdtLogicalDate) = '31' and datepart(month,@vdtLogicalDate)= '12' then '01'
				else '00'
			 end						as  'ControlFlag',  
			 '1900-01-01'			as 'ControlDate'	

    
 End Try
 
Begin Catch     
       EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage
End Catch 







