-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_Time_Stage


CREATE PROCEDURE dbo.usp_Dashboard_Load_Time_Stage (@Verbose CHAR = NULL)
AS 


BEGIN TRY

   -- Get rid of performance killing displays
   SET nocount ON
    

   /*
    * 
    * Step 01 - Add any new time dimension members to StageTime
    *           (Moved to the end of the Dashboard build)
    *
    */

   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT 'Updating (append) table dbo.StageTime'
      END
	    
   INSERT INTO dbo.StageTime
   SELECT 
      DISTINCT(Period) AS Period,
      DATE,
      CASE (RIGHT(Period,2))
         WHEN 01 THEN 'Q1' + RIGHT(LEFT(Period,4),2)
         WHEN 02 THEN 'Q1' + RIGHT(LEFT(Period,4),2)
         WHEN 03 THEN 'Q1' + RIGHT(LEFT(Period,4),2)
         WHEN 04 THEN 'Q2' + RIGHT(LEFT(Period,4),2)
         WHEN 05 THEN 'Q2' + RIGHT(LEFT(Period,4),2)
         WHEN 06 THEN 'Q2' + RIGHT(LEFT(Period,4),2)
         WHEN 07 THEN 'Q3' + RIGHT(LEFT(Period,4),2)
         WHEN 08 THEN 'Q3' + RIGHT(LEFT(Period,4),2)
         WHEN 09 THEN 'Q3' + RIGHT(LEFT(Period,4),2)
         WHEN 10 THEN 'Q4' + RIGHT(LEFT(Period,4),2)
         WHEN 11 THEN 'Q4' + RIGHT(LEFT(Period,4),2)
         WHEN 12 THEN 'Q4' + RIGHT(LEFT(Period,4),2)
      END AS QtrYr,
      LEFT(Period,4) AS Yr,
      CASE (RIGHT(Period,2))
         WHEN 01 THEN 'Q1'
         WHEN 02 THEN 'Q1'
         WHEN 03 THEN 'Q1'
         WHEN 04 THEN 'Q2'
         WHEN 05 THEN 'Q2'
         WHEN 06 THEN 'Q2'
         WHEN 07 THEN 'Q3'
         WHEN 08 THEN 'Q3'
         WHEN 09 THEN 'Q3'
         WHEN 10 THEN 'Q4'
         WHEN 11 THEN 'Q4'
         WHEN 12 THEN 'Q4'
      END AS Qtr
   FROM dbo.StageDimension
   WHERE Period NOT IN (SELECT Period FROM dbo.StageTime)
   ORDER BY Yr,Qtr
 


   /*
    * 
    * Step 02 - Update the current period indicator - used for Rolling13 charts, etc
    *
    */

   UPDATE admin.BuildParameters
   SET ParameterValue = (SELECT CONVERT(varchar(4),YEAR(etlData)) + RIGHT('00'
		 + CONVERT(varchar,MONTH(etlData)),3) FROM EDW_Staging.dbo._ETLControl WHERE etlKey = 'CDC_Date')
   WHERE ParameterName = 'CurrentPeriod'

   --
   -- Logic Complete
   --	
   SET nocount OFF

 END TRY

 BEGIN CATCH

   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Loading StageTime failed!'
      END

 END CATCH

