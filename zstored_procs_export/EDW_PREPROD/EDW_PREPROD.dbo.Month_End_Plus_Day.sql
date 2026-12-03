-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: Month_End_Plus_Day


/*
DECLARE @MonthEndPlusDay int = 0

EXEC dbo.Month_End_Plus_Day @MonthEndPlusDay=@MonthEndPlusDay OUTPUT

SELECT @MonthEndPlusDay
*/

CREATE PROCEDURE dbo.Month_End_Plus_Day @MonthEndPlusDay int OUTPUT
AS /*****************************************************************************
	**		Name:	dbo.Month_End_Plus_Day
	**		Desc:	This procedure is used to determine if we are in month end +1 or +2.
	**          i.e. the day after month end, or two days after month end.
	**          
	**		Date:		    Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**    02/12/16    Robert Mc Gonigle  Initial creation.
	**                                   AccuRev #3088. INC0331217, CCB #7873.
	******************************************************************************/
BEGIN
  DECLARE @vdt_process_start_datetime DATETIME = GETDATE(),
        @MonthEndDate DATE ,
        @MonthNumberAsString VARCHAR(2),
        @YearNumberAsString VARCHAR(4),
        @MonthNumber INT = -1, -- -1 indicates previous month, 0 = current month
        @WorkingMonth DATETIME--,
        --@MonthEndPlusDay BIT = 0

--debug line
--SELECT @vdt_process_start_datetime = '2016-11-30'

--get the end dates of the current and previous months, and store the +1, +2 dates in a table and use that
-- to decide if we are in one of those dates. 

    IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#MonthEndDays'))  
     DROP TABLE #MonthEndDays  
    
    CREATE TABLE #MonthEndDays (  
      month_end_day DATE NULL,
      month_end_day_number int null
    )

SET NOCOUNT ON

WHILE @MonthNumber < 1
BEGIN

  SELECT @WorkingMonth = DATEADD(mm, @MonthNumber, @vdt_process_start_datetime)

  SELECT @YearNumberAsString = CAST(DATEPART(yyyy, @WorkingMonth) AS VARCHAR(4))

  SELECT @MonthNumberAsString = CAST(DATEPART(mm, @WorkingMonth) AS VARCHAR(2))

  SELECT @MonthNumberAsString = 
    CASE WHEN @MonthNumberAsString IN ('10', '11', '12')
      THEN @MonthNumberAsString
      ELSE '0' + @MonthNumberAsString
    END

  SELECT @MonthEndDate = CAST(CloseDate AS DATE)
  FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END
  WHERE ReportingMonth = (@YearNumberAsString + '/' + @MonthNumberAsString)--'2016/11'

  INSERT #MonthEndDays ( month_end_day, month_end_day_number ) VALUES  ( DATEADD(dd, 1, @MonthEndDate), 1)
  INSERT #MonthEndDays ( month_end_day, month_end_day_number ) VALUES  ( DATEADD(dd, 2, @MonthEndDate), 2)--23:59:59 on +2

  SET @MonthNumber = @MonthNumber + 1
END

SET NOCOUNT OFF

--SELECT * FROM #MonthEndDays

IF(CAST(@vdt_process_start_datetime AS DATE) IN (SELECT month_end_day FROM #MonthEndDays))
BEGIN
  SELECT @MonthEndPlusDay = month_end_day_number
  FROM #MonthEndDays
  WHERE CAST(@vdt_process_start_datetime AS DATE) = month_end_day
END

END