-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_Expense_Allocations_Stage


CREATE	PROCEDURE dbo.usp_Dashboard_Load_Expense_Allocations_Stage (@Verbose CHAR = NULL)
AS 


/**************************************************************************************************************************
**     Name:    usp_Dashboard_Load_Expense_Allocations_Stage
**     Desc:    Loads expense allocations data for the detail expense page
**     Tables:  
**
** 		dbo.StageAllocations
** 			Cognos Analysts expense allocations loaded via spreadsheet
**
**		dbo.StageExpenses
**			Transform expense allocaction data 
**
**		Date:			Author:				Description:
**		----------		------------		----------------------------------------
**		06/23/2010		Brent Dej		Initial Version
**              10/15/2010              Brent Dej               Incoporate budget & forecast allocations
**              02/18/2011              Brent Dej               Incorporate DIRECT allocations for AWAH Holding Co.
**              06/30/2011              Brent Dej               Fix HoldCo forecast allocations, both direct and general
**              07/12/2011              Brent Dej               Filter plan allocation periods for which no direct 
**                                                               expense plan (SUN GL) data exists
**              08/06/2015              Brent Dej               Conversion for Anaplan implementation (map table)
**              02/16/2016              Brent Dej               SUN6 implementation
**
**************************************************************************************************************************/

 -- Get rid of performance killing displays
 SET nocount ON


 DECLARE @GeneralSortOrder int = 16
 DECLARE @DirectSortOrder int = 17
 DECLARE @NumberFormat varchar(25) = '#,##0'
 DECLARE @Multiplier decimal(9,4) = 1.0000
 DECLARE @Negate bit = 0
 DECLARE @BoldReportLine bit = 0
 DECLARE @CurrentPeriod varchar(7)
 DECLARE @LastPlanPeriod varchar(7)


 BEGIN TRY

   /*
    * 
    * Step 0 - Determine what the current period is so we can select actuals/forecast
    *
    */

    SELECT @CurrentPeriod = ParameterValue
         FROM admin.BuildParameters
         WHERE ParameterName = 'GLActualsStop'


   /*
    * 
    * Step 1 - Clear out any residual expense allocation data in the expenses staging table (should not be any, cleared out by Expenses load)
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT 'Deleting expense allocations from table dbo.StageExpenses'
      END
	
   delete dbo.StageExpenses 
   where Reference = 'XLS Load'


   /*
    * 
    * Step 2 - Clear out any post-2009 GL expense allocation entries created during the Expense load (replaced by Cognos Analyst extract)
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Deleting GL expense allocation entries for 2010 onward from table dbo.Expenses'
      END

   -- direct expense allocations
   delete dbo.StageExpenses
   from dbo.StageExpenses a
      INNER JOIN dbo.StageDimension b 
         ON a.DimensionID = b.DimensionID AND b.Period >= '2010001'
   where a.ExpenseCategory = 'Direct Allocated Expenses' and Name = 'Direct Allocated Expenses'

   -- general expense allocation 
   delete dbo.StageExpenses
   from dbo.StageExpenses a
      INNER JOIN dbo.StageDimension b 
         ON a.DimensionID = b.DimensionID AND b.Period >= '2010001'
   where a.ExpenseCategory = 'Allocated Expenses' and Name = 'P&L Reallocation Account'

   /*
    * 
    * Step 3 - Fix discrepancy in naming convention for plan expense category
    *
    */
   update dbo.StageAllocations 
   set BusinessUnit = 'Administration reallocation'
   where IsBudget = 1 and BusinessUnit = 'Admin reallocation'



   /*
    * 
    * Step 3.1 - Determine last period for which direct expense plan data (from SUN GL) exists
    *
    */
    SELECT @LastPlanPeriod =  MAX(d.Period) 
         FROM dbo.StageExpenses e
         INNER JOIN dbo.StageDimension d
         ON e.DimensionID = d.DimensionID
         AND e.IsBudget = 1 and e.Reference != 'XLS Load'


   /*
    * 
    * Step 4 - Create any missing dbo.StageDimension members (not created via GL Stage Load)
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Create any missing dbo.StageDimension entries that did not result from GL Stage Load'
      END

   INSERT INTO dbo.StageDimension (Period, Date, Segment, Region, Office, BusinessType, LineOfBusiness) 
      --
      SELECT distinct ea.AllocationDate as Period, 
         CONVERT(varchar,RIGHT(ea.AllocationDate,2)) + '/01/' + CONVERT(varchar,LEFT(ea.AllocationDate,4)) as [Date],
         ISNULL(seg.Segment,'Not Coded') as Segment,
         ISNULL(brn.Region, 'Not Coded') as Region,
         ISNULL(brn.Branch, 'Not Coded') as Office,
         ISNULL(seg.BusinessType, 'Not Coded') as BusinessType,
         ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded')  as LineOfBusiness

      FROM dbo.StageAllocations ea
         INNER JOIN map.AnalystLineOfBusiness a
            ON ea.LineOfBusiness = a.AnalystLineOfBusiness
         INNER JOIN map.SunLineOfBusiness lob
            ON a.SunLineOfBusiness = lob.SunLineOfBusiness 
         INNER JOIN map.SunSegmentBusType  seg
            ON a.GLSegment = seg.GLSegment 
         INNER JOIN map.SunBranch brn
            ON a.GLBranch = brn.GLBranch 
         LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
            ON a.GLSegment = lo.Segment
            AND a.SunLineOfBusiness = lo.LineOfBusiness
         LEFT OUTER JOIN dbo.StageDimension d
            ON ISNULL(seg.Segment,'Not Coded') = d.Segment 
            AND ISNULL(brn.Region, 'Not Coded') = d.Region 
            AND ISNULL(brn.Branch, 'Not Coded') = d.Office 
            AND ISNULL(seg.BusinessType, 'Not Coded') = d.BusinessType 
            AND ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') = d.LineOfBusiness 
            AND ea.AllocationDate = d.Period

      WHERE ea.Amount != 0  
        AND ea.Active = 1
        AND d.Segment is NULL 
      ORDER BY 1,3,4,5,6,7


   /*
    * 
    * Step 5 - Create any missing HOLDING COMPANY dbo.StageDimension members (not created via GL Stage Load)
    *
    */
   INSERT INTO dbo.StageDimension (Period, Date, Segment, Region, Office, BusinessType, LineOfBusiness) 
      --
   SELECT DISTINCT
      ea.AllocationDate,
      CONVERT(varchar,RIGHT(ea.AllocationDate,2)) + '/01/' + CONVERT(varchar,LEFT(ea.AllocationDate,4)) as [Date],
      alloc.Segment,
      'Not Coded',
      'Not Coded',
      'Not Coded',
      'Holding Company' as LineOfBusiness
   FROM dbo.StageAllocations ea
      INNER JOIN admin.HoldingCompanyExpenseAllocations alloc
         ON alloc.IsForecast = 1
         AND ea.AllocationDate between alloc.PeriodStart and alloc.PeriodEnd
      LEFT OUTER JOIN dbo.StageDimension d
         ON alloc.Segment = d.Segment 
         AND 'Not Coded' = d.Region 
         AND 'Not Coded' = d.Office 
         AND 'Not Coded' = d.BusinessType 
         AND 'Holding Company' = d.LineOfBusiness 
         AND ea.AllocationDate = d.Period
    WHERE  ea.Amount != 0 
       AND ea.Active = 1
       AND ea.LineOfBusiness = 'AWAH Corporate'
       AND d.DimensionID IS NULL


   /*
    * 
    * Step 6 - Load all Actual GENERAL Expense Allocations from StageAllocations for 2010 onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Actual General Expense Allocations from StageAllocations for 2010 onwards'
      END

   -- general allocation actual
   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT d.DimensionID,
      ea.BusinessUnit,
      'General Allocation',
      'XLS Load', 
      ea.BusinessUnit,
      ea.Amount,
      @NumberFormat,
      @Multiplier,
      ea.IsActual,
      ea.IsBudget,
      @Negate,
      @GeneralSortOrder,
      @BoldReportLine
   FROM dbo.StageAllocations ea
      INNER JOIN map.AnalystLineOfBusiness a
         ON ea.LineOfBusiness = a.AnalystLineOfBusiness
      INNER JOIN map.SunLineOfBusiness lob
         ON a.SunLineOfBusiness = lob.SunLineOfBusiness 
      INNER JOIN map.SunSegmentBusType  seg
         ON a.GLSegment = seg.GLSegment 
      INNER JOIN map.SunBranch brn
         ON a.GLBranch = brn.GLBranch 
      LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
         ON a.GLSegment = lo.Segment
         AND a.SunLineOfBusiness = lo.LineOfBusiness
      INNER JOIN dbo.StageDimension d
         ON ISNULL(seg.Segment,'Not Coded') = d.Segment 
         AND ISNULL(brn.Region, 'Not Coded') = d.Region 
         AND ISNULL(brn.Branch, 'Not Coded') = d.Office 
         AND ISNULL(seg.BusinessType, 'Not Coded') = d.BusinessType 
         AND ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') = d.LineOfBusiness 
        AND ea.AllocationDate = d.Period
   WHERE ea.Amount != 0 
      AND ea.IsDirect = 0
      AND ea.IsActual = 1
      AND ea.Active = 1
      AND ea.AllocationDate <= @CurrentPeriod
  		   


   /*
    * 
    * Step 7 - Load all Actual DIRECT Expense Allocations from StageAllocations for 2010 onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Actual Direct Expense Allocations from StageAllocations for 2010 onwards'
      END

   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT d.DimensionID,
      ea.BusinessUnit,
      'Direct Allocation',
      'XLS Load', 
      ea.BusinessUnit,
      ea.Amount,
      @NumberFormat,
      @Multiplier, 
      ea.IsActual,
      ea.IsBudget,
      @Negate,
      @DirectSortOrder,
      @BoldReportLine
   FROM dbo.StageAllocations ea
      INNER JOIN map.AnalystLineOfBusiness a
         ON ea.LineOfBusiness = a.AnalystLineOfBusiness
      INNER JOIN map.SunLineOfBusiness lob
         ON a.SunLineOfBusiness = lob.SunLineOfBusiness 
      INNER JOIN map.SunSegmentBusType  seg
         ON a.GLSegment = seg.GLSegment 
      INNER JOIN map.SunBranch brn
         ON a.GLBranch = brn.GLBranch 
      LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
         ON a.GLSegment = lo.Segment
         AND a.SunLineOfBusiness = lo.LineOfBusiness
      INNER JOIN dbo.StageDimension d
         ON ISNULL(seg.Segment,'Not Coded') = d.Segment 
         AND ISNULL(brn.Region, 'Not Coded') = d.Region 
         AND ISNULL(brn.Branch, 'Not Coded') = d.Office 
         AND ISNULL(seg.BusinessType, 'Not Coded') = d.BusinessType 
         AND ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') = d.LineOfBusiness 
        AND ea.AllocationDate = d.Period

   WHERE  ea.Amount != 0 
      AND ea.IsDirect = 1
      AND ea.IsActual = 1
      AND ea.Active = 1
      AND ea.AllocationDate <= @CurrentPeriod


   /*
    * 
    * Step 8 - Load all Budget GENERAL Expense Allocations from StageAllocations for 2010 onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Budget General Expense Allocations from StageAllocations for 2010 onwards'
      END

   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT d.DimensionID,
      ea.BusinessUnit,
      'General Allocation',
      'XLS Load', 
      ea.BusinessUnit,
      ea.Amount,
      @NumberFormat,
      @Multiplier, 
      ea.IsActual,
      ea.IsBudget,
      @Negate,
      @GeneralSortOrder,
      @BoldReportLine
   FROM dbo.StageAllocations ea
      INNER JOIN map.AnalystLineOfBusiness a
         ON ea.LineOfBusiness = a.AnalystLineOfBusiness
      INNER JOIN map.SunLineOfBusiness lob
         ON a.SunLineOfBusiness = lob.SunLineOfBusiness 
      INNER JOIN map.SunSegmentBusType  seg
         ON a.GLSegment = seg.GLSegment 
      INNER JOIN map.SunBranch brn
         ON a.GLBranch = brn.GLBranch 
      LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
         ON a.GLSegment = lo.Segment
         AND a.SunLineOfBusiness = lo.LineOfBusiness
      INNER JOIN dbo.StageDimension d
         ON ISNULL(seg.Segment,'Not Coded') = d.Segment 
         AND ISNULL(brn.Region, 'Not Coded') = d.Region 
         AND ISNULL(brn.Branch, 'Not Coded') = d.Office 
         AND ISNULL(seg.BusinessType, 'Not Coded') = d.BusinessType 
         AND ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') = d.LineOfBusiness 
        AND ea.AllocationDate = d.Period

   WHERE ea.Amount != 0 
         AND ea.IsBudget = 1
         AND ea.IsDirect= 0
         AND ea.Active = 1
         AND ea.AllocationDate <= @LastPlanPeriod  -- July 12, 2011


   /*
    * 
    * Step 9 - Load all Budget DIRECT Expense Allocations from StageAllocations for 2010 onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Budget Direct Expense Allocations from StageAllocations for 2010 onwards'
      END

   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT d.DimensionID,
      ea.BusinessUnit,
      'Direct Allocation',
      'XLS Load', 
      ea.BusinessUnit,
      ea.Amount,
      @NumberFormat,
      @Multiplier, 
      ea.IsActual,
      ea.IsBudget, 
      @Negate,
      @DirectSortOrder,
      @BoldReportLine
   FROM dbo.StageAllocations ea
      INNER JOIN map.AnalystLineOfBusiness a
         ON ea.LineOfBusiness = a.AnalystLineOfBusiness
      INNER JOIN map.SunLineOfBusiness lob
         ON a.SunLineOfBusiness = lob.SunLineOfBusiness 
      INNER JOIN map.SunSegmentBusType  seg
         ON a.GLSegment = seg.GLSegment 
      INNER JOIN map.SunBranch brn
         ON a.GLBranch = brn.GLBranch 
      LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
         ON a.GLSegment = lo.Segment
         AND a.SunLineOfBusiness = lo.LineOfBusiness
      INNER JOIN dbo.StageDimension d
         ON ISNULL(seg.Segment,'Not Coded') = d.Segment 
         AND ISNULL(brn.Region, 'Not Coded') = d.Region 
         AND ISNULL(brn.Branch, 'Not Coded') = d.Office 
         AND ISNULL(seg.BusinessType, 'Not Coded') = d.BusinessType 
         AND ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') = d.LineOfBusiness 
        AND ea.AllocationDate = d.Period
   WHERE  ea.Amount != 0 
         AND ea.IsBudget = 1
         AND ea.IsDirect= 1
         AND ea.Active = 1
         AND ea.AllocationDate <= @LastPlanPeriod  -- July 12, 2011

   /*
    * 
    * Step 10 - Load all Forecast GENERAL Expense Allocations from StageAllocations for 2010 onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Forecast General Expense Allocations from StageAllocations for 2010 onwards'
      END

   -- general allocation actual
   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT d.DimensionID,
      ea.BusinessUnit,
      'General Allocation',
      'XLS Load', 
      ea.BusinessUnit,
      ea.Amount,
      @NumberFormat,
      @Multiplier,
      ea.IsForecast,
      ea.IsBudget,
      @Negate,
      @GeneralSortOrder,
      @BoldReportLine
   FROM dbo.StageAllocations ea
      INNER JOIN map.AnalystLineOfBusiness a
         ON ea.LineOfBusiness = a.AnalystLineOfBusiness
      INNER JOIN map.SunLineOfBusiness lob
         ON a.SunLineOfBusiness = lob.SunLineOfBusiness 
      INNER JOIN map.SunSegmentBusType  seg
         ON a.GLSegment = seg.GLSegment 
      INNER JOIN map.SunBranch brn
         ON a.GLBranch = brn.GLBranch 
      LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
         ON a.GLSegment = lo.Segment
         AND a.SunLineOfBusiness = lo.LineOfBusiness
      INNER JOIN dbo.StageDimension d
         ON ISNULL(seg.Segment,'Not Coded') = d.Segment 
         AND ISNULL(brn.Region, 'Not Coded') = d.Region 
         AND ISNULL(brn.Branch, 'Not Coded') = d.Office 
         AND ISNULL(seg.BusinessType, 'Not Coded') = d.BusinessType 
         AND ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') = d.LineOfBusiness 
        AND ea.AllocationDate = d.Period
   WHERE ea.Amount != 0 
      AND ea.IsDirect = 0
      AND ea.IsForecast = 1
      AND ea.Active = 1
      AND ea.AllocationDate > @CurrentPeriod		   


   /*
    * 
    * Step 11 - Load all Forecast DIRECT Expense Allocations from StageAllocations for 2010 onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Forecast Direct Expense Allocations from StageAllocations for 2010 onwards'
      END

   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT d.DimensionID,
      ea.BusinessUnit,
      'Direct Allocation',
      'XLS Load', 
      ea.BusinessUnit,
      ea.Amount,
      @NumberFormat,
      @Multiplier, 
      ea.IsForecast,
      ea.IsBudget,
      @Negate,
      @DirectSortOrder,
      @BoldReportLine
   FROM dbo.StageAllocations ea
      INNER JOIN map.AnalystLineOfBusiness a
         ON ea.LineOfBusiness = a.AnalystLineOfBusiness
      INNER JOIN map.SunLineOfBusiness lob
         ON a.SunLineOfBusiness = lob.SunLineOfBusiness 
      INNER JOIN map.SunSegmentBusType  seg
         ON a.GLSegment = seg.GLSegment 
      INNER JOIN map.SunBranch brn
         ON a.GLBranch = brn.GLBranch 
      LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
         ON a.GLSegment = lo.Segment
         AND a.SunLineOfBusiness = lo.LineOfBusiness
      INNER JOIN dbo.StageDimension d
         ON ISNULL(seg.Segment,'Not Coded') = d.Segment 
         AND ISNULL(brn.Region, 'Not Coded') = d.Region 
         AND ISNULL(brn.Branch, 'Not Coded') = d.Office 
         AND ISNULL(seg.BusinessType, 'Not Coded') = d.BusinessType 
         AND ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') = d.LineOfBusiness 
        AND ea.AllocationDate = d.Period

   WHERE  ea.Amount != 0 
      AND ea.IsDirect = 1
      AND ea.IsForecast = 1
      AND ea.Active = 1
      AND ea.AllocationDate > @CurrentPeriod	


   /*
    * 
    * Step 12 - Load all Holding Company ACTUAL General Expense Allocations from StageAllocations for 2010 onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Holding Company Actual General Expense Allocations from StageAllocations for 2010 onwards'
      END

   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT d.DimensionID,
      ea.BusinessUnit,
      'General Allocation',
      'XLS Load', 
      ea.BusinessUnit,
      ea.Amount * alloc.Allocation,
      @NumberFormat,
      @Multiplier, 
      ea.IsActual,
      ea.IsBudget,
      @Negate,
      @GeneralSortOrder,
      @BoldReportLine
   FROM dbo.StageAllocations ea
      INNER JOIN dbo.StageDimension d
         ON d.LineOfBusiness = 'Holding Company'
         AND ea.AllocationDate = d.Period
      INNER JOIN admin.HoldingCompanyExpenseAllocations alloc
         ON  alloc.IsActual = 1
         AND d.Segment = alloc.Segment
         AND d.Period between alloc.PeriodStart and alloc.PeriodEnd
   WHERE ea.Amount != 0 
      AND ea.LineOfBusiness = 'AWAH Corporate'
      AND ea.IsDirect = 0 
      AND ea.IsActual = 1 
      AND ea.Active = 1
      AND ea.AllocationDate <= @CurrentPeriod	


   /*
    * 
    * Step 13 - Load all Holding Company ACTUAL DIRECT Expense Allocations from StageAllocations for 2010 onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Holding Company Actual Direct Expense Allocations from StageAllocations for 2010 onwards'
      END

   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT d.DimensionID,
      ea.BusinessUnit,
      'Direct Allocation',
      'XLS Load', 
      ea.BusinessUnit,
      ea.Amount * alloc.Allocation,
      @NumberFormat,
      @Multiplier, 
      ea.IsActual,
      ea.IsBudget,
      @Negate,
      @DirectSortOrder,
      @BoldReportLine
   FROM dbo.StageAllocations ea
      INNER JOIN dbo.StageDimension d
         ON d.LineOfBusiness = 'Holding Company'
         AND ea.AllocationDate = d.Period
      INNER JOIN admin.HoldingCompanyExpenseAllocations alloc
         ON  alloc.IsActual = 1
         AND d.Segment = alloc.Segment
         AND d.Period between alloc.PeriodStart and alloc.PeriodEnd
   WHERE ea.Amount != 0 
      AND ea.LineOfBusiness = 'AWAH Corporate'
      AND ea.IsDirect = 1 
      AND ea.IsActual = 1 
      AND ea.Active = 1
      AND ea.AllocationDate <= @CurrentPeriod	

   /*
    * 
    * Step 14 - Load all Holding Company BUDGET General Expense Allocations from StageAllocations for 2010 onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Holding Company Budget General Expense Allocations from StageAllocations for 2010 onwards'
      END

   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT d.DimensionID,
      ea.BusinessUnit,
      'General Allocation',
      'XLS Load', 
      ea.BusinessUnit,
      ea.Amount * alloc.Allocation,
      @NumberFormat,
      @Multiplier, 
      ea.IsActual,
      ea.IsBudget,
      @Negate,
      @GeneralSortOrder,
      @BoldReportLine
   FROM dbo.StageAllocations ea
      INNER JOIN dbo.StageDimension d  
         ON d.LineOfBusiness = 'Holding Company' 
         AND ea.AllocationDate = d.Period
      INNER JOIN admin.HoldingCompanyExpenseAllocations alloc
         ON  alloc.IsBudget = 1
         AND d.Segment = alloc.Segment
         AND d.Period between alloc.PeriodStart and alloc.PeriodEnd
   WHERE ea.Amount != 0 
      AND ea.LineOfBusiness = 'AWAH Corporate'
      AND ea.IsDirect = 0 
      AND ea.IsBudget = 1 
      AND ea.Active = 1
      AND ea.AllocationDate <= @LastPlanPeriod  -- July 12, 2011


   /*
    * 
    * Step 15 - Load all Holding Company BUDGET DIRECT Expense Allocations from StageAllocations for 2010 onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Holding Company Budget Direct Expense Allocations from StageAllocations for 2010 onwards'
      END

   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT d.DimensionID,
      ea.BusinessUnit,
      'Direct Allocation',
      'XLS Load', 
      ea.BusinessUnit,
      ea.Amount * alloc.Allocation,
      @NumberFormat,
      @Multiplier, 
      ea.IsActual,
      ea.IsBudget,
      @Negate,
      @DirectSortOrder,
      @BoldReportLine
   FROM dbo.StageAllocations ea
      INNER JOIN dbo.StageDimension d  
         ON d.LineOfBusiness = 'Holding Company' 
         AND ea.AllocationDate = d.Period
      INNER JOIN admin.HoldingCompanyExpenseAllocations alloc
         ON  alloc.IsBudget = 1
         AND d.Segment = alloc.Segment
         AND d.Period between alloc.PeriodStart and alloc.PeriodEnd
   WHERE ea.Amount != 0 
      AND ea.LineOfBusiness = 'AWAH Corporate'
      AND ea.IsDirect = 1 
      AND ea.IsBudget = 1 
      AND ea.Active = 1
      AND ea.AllocationDate <= @LastPlanPeriod  -- July 12, 2011


   /*
    * 
    * Step 16 - Load all Holding Company FORECAST General Expense Allocations from StageAllocations for 2010 onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Holding Company Forecast General Expense Allocations from StageAllocations for 2010 onwards'
      END

   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT d.DimensionID,
      ea.BusinessUnit,
      'General Allocation',
      'XLS Load', 
      ea.BusinessUnit,
      ea.Amount * alloc.Allocation,
      @NumberFormat,
      @Multiplier, 
      ea.IsForecast,
      ea.IsBudget,
      @Negate,
      @GeneralSortOrder,
      @BoldReportLine
   FROM dbo.StageAllocations ea
      INNER JOIN dbo.StageDimension d
         ON d.LineOfBusiness = 'Holding Company'
         AND ea.AllocationDate = d.Period
      INNER JOIN admin.HoldingCompanyExpenseAllocations alloc
         ON  alloc.IsForecast = 1
         AND d.Segment = alloc.Segment
         AND d.Period between alloc.PeriodStart and alloc.PeriodEnd
   WHERE ea.Amount != 0 
      AND ea.LineOfBusiness = 'AWAH Corporate'
      AND ea.IsDirect = 0 
      AND ea.IsForecast = 1 
      AND ea.Active = 1
      AND ea.AllocationDate > @CurrentPeriod	

   /*
    * 
    * Step 17 - Load all Holding Company FORECAST DIRECT Expense Allocations from StageAllocations for 2010 onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Holding Company Forecast Direct Expense Allocations from StageAllocations for 2010 onwards'
      END

   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT d.DimensionID,
      ea.BusinessUnit,
      'Direct Allocation',
      'XLS Load', 
      ea.BusinessUnit,
      ea.Amount * alloc.Allocation,
      @NumberFormat,
      @Multiplier, 
      ea.IsForecast,
      ea.IsBudget,
      @Negate,
      @DirectSortOrder,
      @BoldReportLine
   FROM dbo.StageAllocations ea
      INNER JOIN dbo.StageDimension d
         ON d.LineOfBusiness = 'Holding Company'
         AND ea.AllocationDate = d.Period
      INNER JOIN admin.HoldingCompanyExpenseAllocations alloc
         ON  alloc.IsForecast = 1
         AND d.Segment = alloc.Segment
         AND d.Period between alloc.PeriodStart and alloc.PeriodEnd
   WHERE ea.Amount != 0 
      AND ea.LineOfBusiness = 'AWAH Corporate'
      AND ea.IsDirect = 1 
      AND ea.IsForecast = 1 
      AND ea.Active = 1
      AND ea.AllocationDate > @CurrentPeriod	


   /*
    * 
    * Step 18 - Create offsetting Claims to ULAE entry
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Offsetting Claims to ULAE allocations'
      END

   insert dbo.StageExpenses 
   (DimensionID, ExpenseCategory,[Description], Reference,Name, Amount, NumberFormat, Multiplier,IsActual, IsBudget, Negate, SortOrder, BoldReportLine)
   --
   SELECT DimensionID,
      'Less Claims Reallocated to ULAE' as ExpenseCategory, -- Makes a new report row
      Description,
      Reference,
      Name,
      Amount,
      NumberFormat,
      -1 as Multiplier, -- This will make contra entries for all Claim Re-Allocations
      IsActual,
      IsBudget,
      Negate,
      250 as SortOrder, -- Make this show up last in the report
      BoldReportLine
   FROM dbo.StageExpenses     
   WHERE ExpenseCategory = 'Claims reallocation'

   --
   -- Logic Complete
   --
   SET nocount OFF


 END TRY

 BEGIN CATCH

   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Loading Expense Allocations failed!'
      END

 END CATCH


