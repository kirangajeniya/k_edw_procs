-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Reconcile_Premium



CREATE PROCEDURE [dbo].[usp_Dashboard_Reconcile_Premium]  (@DetailFlag varchar(1) = 'N', @RunPeriod VARCHAR(7) = NULL)
AS  


/**************************************************************************************************
**     Name:    usp_Dashboard_Reconcile_Premium
**     Desc:    Report for reconciliation of Dashboard (allocated) premium vs Dashboard performance
**     Tables:  dbo.StagePolicy
**              dbo.StagePerformance
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     08/20/2010    Brent Dej            Initial Version
**     04/16/2014    Brent Dej            SQL 12 Migration
**     10/1o/2014    Brent Dej            Cleanup for migration to Cognos reports
**
**************************************************************************************************/

   -- Get rid of performance killing displays
   SET nocount ON



   IF @RunPeriod IS NULL
      -- default to last month if no period parm passed
      BEGIN
          SELECT @RunPeriod = CONVERT(CHAR(4),YEAR(DATEADD(month,-1,getdate())))+RIGHT('000'+CONVERT(VARCHAR(2),MONTH(DATEADD(month,-1,getdate()))),3)
      END
   ELSE
      -- validate passed parm
      BEGIN
         IF IsDate (substring(@RunPeriod,1,4)+'-'+substring(@RunPeriod,6,2)+'-01') != 1
            BEGIN
               SELECT 'Invalid Reporting Period - No Results Returned'
               RETURN
            END
      END


   -- Sum policy level premium for the period
   SELECT a.DimensionID, 
       PolicyPremium = SUM(convert(numeric(12,2),round(a.Allocation * ISNULL(c.Measure,0.00),2)))
   INTO #tmpDBPolPrem
   FROM dbo.StagePolicy a
      INNER JOIN dbo.StageDimension b ON  a.DimensionID = b.DimensionID
      LEFT OUTER JOIN dbo.StagePerformance c 
         ON  a.DimensionID = c.DimensionID AND c.IsActual = 1 AND c.MeasureType = 'Premiums Written - Gross'
   WHERE b.Period = @RunPeriod
   GROUP BY a.DimensionID

   -- Get GL premium (performance page) for the period
   SELECT a.DimensionID, GLPremium = a.Measure
   INTO #tmpDBGLPrem
   FROM dbo.StagePerformance a
      INNER JOIN dbo.StageDimension b ON  a.DimensionID = b.DimensionID
   WHERE a.IsActual = 1
      AND a.MeasureType = 'Premiums Written - Gross'
      AND b.Period = @RunPeriod
      AND a.Measure != 0.00

   -- Compare policy level premium with aggregate GL level premium
   SELECT a.Period, a.Segment, a.Region, a.Office, a.BusinessType, a.LineOfBusiness, 
       b.PolicyPremium, c.GLPremium,
       Match = CASE WHEN ISNULL(b.PolicyPremium,0.00) = ISNULL(c.GLPremium,0.00) THEN '' ELSE 'MISMATCH' END,
       Delta = (ISNULL(b.PolicyPremium,0.00) - ISNULL(c.GLPremium,0.00))
   FROM dbo.StageDimension a
      LEFT OUTER JOIN #tmpDBPolPrem b on a.DimensionID = b.DimensionID
      LEFT OUTER JOIN #tmpDBGLPrem c on a.DimensionID = c.DimensionID
    WHERE a.Period = @RunPeriod 
       AND (ISNULL(b.PolicyPremium,0.00) <> 0 OR ISNULL(c.GLPremium,0.00) <> 0)

   IF UPPER(@DetailFlag) = 'Y'
   BEGIN
   -- Display policy detail for any mismatched dimensions
   SELECT b.Period, b.Segment, b.Region, b.Office, b.BusinessType, b.LineOfBusiness, 
      a.Broker, a.Assured, a.PolicyNumber, 
      PolicyPremium = convert(numeric(12,2),round(a.Allocation * ISNULL(c.Measure,0.00),2)),
      GLPremium = c.Measure
   FROM dbo.StagePolicy a
      INNER JOIN dbo.StageDimension b ON  a.DimensionID = b.DimensionID
      LEFT OUTER JOIN dbo.StagePerformance c 
         ON a.DimensionID = c.DimensionID
         AND c.IsActual = 1
         AND c.MeasureType = 'Premiums Written - Gross'
   WHERE a.DimensionID IN
      (SELECT a.DimensionID
         FROM dbo.StageDimension a
          LEFT OUTER JOIN #tmpDBPolPrem b on a.DimensionID = b.DimensionID
          LEFT OUTER JOIN #tmpDBGLPrem c on a.DimensionID = c.DimensionID
         WHERE a.Period = @RunPeriod 
            AND ABS(ISNULL(b.PolicyPremium,0.00) - ISNULL(c.GLPremium,0.00)) >= 1.00)
   ORDER BY b.Period, b.Segment, b.Region, b.Office, b.BusinessType, b.LineOfBusiness, 
      a.Broker, a.Assured, a.PolicyNumber
   END


   SET nocount OFF


