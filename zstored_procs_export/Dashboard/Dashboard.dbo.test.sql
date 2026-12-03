-- Database: Dashboard
-- Schema: dbo
-- Procedure: test


CREATE proc [dbo].[test] as


	/*
         * Step 16 - Update the current period indicators - used for Rolling13 charts, etc
         */
       UPDATE admin.BuildParameters2
          SET ParameterValue = (SELECT CONVERT(varchar(4),YEAR(etlData)) + RIGHT('00'
		 + CONVERT(varchar,MONTH(etlData)),3) FROM EDW_Staging.dbo._ETLControl WHERE etlKey = 'CDC_Date'),
           CreationDate = GETDATE()
       -- limit update to given parameter
       WHERE ParameterName = 'CurrentPeriod'
print @@rowcount

       UPDATE admin.BuildParameters2
          SET ParameterValue = GETDATE(), CreationDate = GETDATE()
       -- limit update to given parameter
       WHERE ParameterName = 'DashboardRefresh'
print @@rowcount


       UPDATE admin.BuildParameters2
          SET ParameterValue = (SELECT MAX(TimeStamp) FROM dbo.StageForecastPerformance), CreationDate = GETDATE()
       -- limit update to given parameter
       WHERE ParameterName = 'ForecastRefresh'
print @@rowcount


	/*
         * Step 17 - break out Professional Lines business unit into E&O and D&O Public in the resultant dimension table
         */
       UPDATE dbo.StageDimension2
          SET LineOfBusiness = 'E&O'
       -- data fix for US Professional Lines only, override based on business type
       WHERE Segment = 'US Insurance'
          AND LineOfBusiness = 'Professional Lines'
          AND BusinessType = 'Specialty'
print @@rowcount
       --
       UPDATE dbo.StageDimension2
          SET LineOfBusiness = 'D&O Public'
       -- data fix for US Professional Lines only, override based on business type
       WHERE Segment = 'US Insurance'
          AND LineOfBusiness = 'Professional Lines'
          AND BusinessType in ('Brokerage','Not Coded','Runoff')
print @@rowcount


	
