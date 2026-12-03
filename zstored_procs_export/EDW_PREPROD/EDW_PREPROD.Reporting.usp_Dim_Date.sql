-- Database: EDW_PREPROD
-- Schema: Reporting
-- Procedure: usp_Dim_Date


--Reporting.usp_Dim_Date

 
CREATE   PROCEDURE Reporting.usp_Dim_Date (
    @earliestDate         DATE = '2000-01-01',
    @numberOfFutureYears  INT  = 10
)
AS 


DECLARE 
    @latestDate       DATE = DATEFROMPARTS(YEAR(GETDATE()) + @numberOfFutureYears, 12, 31),
    @LatestClosedDate DATE;

    SELECT @LatestClosedDate = CAST(MAX(CloseDate) AS DATE)
    FROM dbo.LOOKUP_MONTH_END WITH (NOLOCK)
    WHERE CloseDate <= GETDATE();

SET DATEFIRST 1; -- To Set Monday as First Day of Week



TRUNCATE TABLE Reporting.Dim_Date;

WITH Q_generate_dates AS (
            SELECT [Date] = @earliestDate

              UNION ALL 

            SELECT [Date] = DATEADD(DAY, 1, [Date])
            FROM Q_generate_dates
            WHERE [Date] < @latestDate
)

INSERT INTO Reporting.Dim_Date ([Date], [Date_Rel], [Day], [Day_of_Week_No], [Day_of_Week_Name], [Month], [Month_Rel], [Month_Rel___Latest_Closed], [MonthNo], [Start_of_Month], [End_of_Month], [Period_Year_Month], [Period_Year_Month_Rel], [Period_Year_Month_Rel__Rolling_12_month_period_], [Official_Accounting_Period], [Qtr], [Qtr_Rel], [QuarterNo], [Year], [Year_Rel], [Year_Rel___Latest_Closed], [Year_Rel__Rolling_12_month_period_], [Relative_Year], [Week__Starting_Monday_], [Week_Sort], [Week_Start_Date], [Week_End_Date], [BE_ID])

SELECT
    -- Day -------------------------------------------------------------
    d.[Date],
    DATEDIFF(DAY, GETDATE(), d.[Date])                   AS 'Date_Rel',
    DAY(d.[Date])                                        AS 'Day',
	DATEPART(DW, d.[Date])                               AS 'Day_of_Week_No',
	DATENAME(WEEKDAY,d.[Date])                           AS 'Day_of_Week_Name',

    -- Month -------------------------------------------------------------
    FORMAT(d.[Date], 'MMM')                              AS 'Month',
    DATEPART(Month,d.[Date]) - DATEPART(Month,GETDATE()) AS 'Month_Rel',
    MONTH(d.[Date]) - Month(@LatestClosedDate)           AS 'Month_Rel___Latest_Closed',
    MONTH(d.[Date])                                      AS 'MonthNo',
    DATEADD(DAY,1,EOMONTH(d.[Date],-1))                  AS 'Start_of_Month',
    EOMONTH(d.[Date])                                    AS 'End_of_Month',
    
    -- Period -----------------------------------------------------------
    FORMAT(d.Date, 'yyyy/MM')                            AS 'Period_Year_Month',
    DATEDIFF(MONTH, @LatestClosedDate, d.Date)           AS 'Period_Year_Month_Rel',
    DATEDIFF(MONTH, @LatestClosedDate, d.Date) % -12     AS 'Period_Year_Month_Rel__Rolling_12_month_period_',
    (
        SELECT MIN(ReportingMonth) AS LatestClosedDate
        FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END With (Nolock)
        WHERE CloseDate > d.Date
    ) AS 'Official_Accounting_Period',    

    -- Quarter ----------------------------------------------------------
    'Q' + Cast(DATEPART(QUARTER, d.[Date]) AS CHAR(1))   AS 'Qtr',
    DATEDIFF(QUARTER, GETDATE(), d.[Date])               AS 'Qtr_Rel',
    DATEPART(QUARTER, d.[Date])                          AS 'QuarterNo',

    -- Year -------------------------------------------------------------
    YEAR(d.[Date])                                                 AS 'Year',
    YEAR(d.[Date]) - YEAR(GETDATE())                               AS 'Year_Rel',
    YEAR(d.[Date]) - YEAR(@LatestClosedDate)                       AS 'Year_Rel___Latest_Closed',
    FLOOR(DATEDIFF(MONTH, @LatestClosedDate, d.[Date])/-12) * -1   AS 'Year_Rel__Rolling_12_month_period_',
    CASE 
        WHEN (YEAR(d.[Date]) - YEAR(GETDATE())) =  0 THEN 'Curr'
        WHEN (YEAR(d.[Date]) - YEAR(GETDATE())) = -1 THEN 'Prev'
        ELSE FORMAT(YEAR(d.[Date]) - YEAR(GETDATE()), '+#;-#')
    END                                                                         
      AS 'Relative_Year',

    -- Week -------------------------------------------------------------
    DATEPART(WEEK, d.[Date])                                      AS 'Week__Starting_Monday_',
    (YEAR(d.[Date]) * 100) + DATEPART(WEEK, d.[Date])             AS 'Week_Sort',
    DATEADD(dd,  -(DATEPART(dw, d.[Date])-1), d.[Date])           AS 'Week_Start_Date',
    DATEADD(dd,  7-(DATEPART(dw, d.[Date])), d.[Date])            AS 'Week_End_Date',
      
    -- Legacy lookup_time_period --------------------------------
    ltp.BE_ID
    -------------------------------------------------------------
    
FROM (
        SELECT [Date] 
        FROM Q_generate_dates

        UNION SELECT '1900-01-01'
        UNION SELECT '2100-12-31'
    ) d
    
        INNER JOIN 
    EDW_PREPROD.dbo.lookup_time_period     ltp       WITH (NOLOCK) 
        ON Cast(ltp.K2PERIOD_OF_TIME as Date) = d.[Date]

OPTION (MAXRECURSION 0);
        
