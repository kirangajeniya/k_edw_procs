-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Reconcile_Policy



CREATE PROCEDURE [dbo].[usp_Dashboard_Reconcile_Policy]  (@RunPeriod VARCHAR(7) = NULL)
AS  

/******************************************************************************************
**     Name:    usp_Dashboard_Reconcile_Policy
**     Desc:    Report for policy level reconciliation of Dashboard premium vs EDW Premium 
**     Tables:  dbo.StagePolicy
**              dbo.StagePerformance
**              EARNINGS.dbo.TBL_EP_GP
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     08/20/2010    Brent Dej            Initial Version
**     10/1o/2014    Brent Dej            Cleanup for migration to Cognos reports
**
*******************************************************************************************/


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

   -- get dashboard premium by policy and period
   SELECT Source = 'Dashboard Premium', 
      b.Period, 
      a.PolicySource, 
      a.PolicyNumber, 
      Premium = SUM(convert(numeric(12,2),round(a.Allocation * ISNULL(c.Measure,0.00),2) ))
   INTO #tmpDBPremium
   FROM dbo.StagePolicy a
      INNER JOIN dbo.StageDimension b 
         ON  a.DimensionID = b.DimensionID
      LEFT OUTER JOIN dbo.StagePerformance c
         ON  a.DimensionID = c.DimensionID
         AND c.IsActual = 1
         AND c.MeasureType = 'Premiums Written - Gross'
   WHERE b.Period = @RunPeriod
   GROUP BY b.Period, a.PolicySource, a.PolicyNumber

   CREATE INDEX tmp_DBPrem_Idx ON [#tmpDBPremium] (Period,PolicyNumber)


   -- get EDW premium by policy and period
   SELECT Source = 'EDW Premium', 
      Period = REPLACE(a.AdjAccountPeriod,'/','0'),
      PolicySource = a.PolicySource,
      PolicyNumber = a.[Policy Number],
      Premium = SUM(a.[Premium (USD)])
   INTO #tmpWHPremium
   FROM EARNINGS.dbo.TBL_EP_GP a
   WHERE REPLACE(a.AdjAccountPeriod,'/','0') = @RunPeriod
   GROUP BY REPLACE(a.AdjAccountPeriod,'/','0'), a.PolicySource, a.[Policy Number]
      HAVING SUM(a.[Premium (USD)]) <> 0.00

   CREATE INDEX tmp_WHPrem_Idx ON [#tmpWHPremium] (Period,PolicyNumber)

   -- calculate mismatches between EDW and dashboard
   SELECT '1) Premium Mismatches: ' as MisMatch, a.Period as Period, a.PolicyNumber as PolicyNumber, a.PolicySource as PolicySource,
          Description1 = a.Source, Premium1 = a.Premium, 
          Description2 = b.Source, Premiim2 = b.Premium, Delta = (a.Premium - b.Premium)
   FROM #tmpDBPremium a 
      INNER JOIN #tmpWHPremium b
         ON a.PolicyNumber = b.PolicyNumber AND a.Period = b.Period
            AND ISNULL(a.Premium,0.00) <> ISNULL(b.Premium,0.00)
   --
   UNION 
   --
   SELECT '2) No EDW Premium: ' as MisMatch,a.Period, a.PolicyNumber, a.PolicySource,
          Description1 = a.Source, Premium1 = a.Premium, 
          Description2 = b.Source, Premium2 = b.Premium, Delta = a.Premium 
   FROM #tmpDBPremium a 
      LEFT OUTER JOIN #tmpWHPremium b
         ON a.PolicyNumber = b.PolicyNumber and a.Period = b.Period
   WHERE b.Premium is NULL AND a.Premium <> 0 
      AND a.PolicySource  IN ('DRAGON','GENIUS','SunGL')
   --
   UNION
   --
   SELECT '3) No Dashboard Premium: '  as MisMatch, b.Period, b.PolicyNumber, b.PolicySource,
          Description1 = a.Source, Premium1 = a.Premium,
          Description2 = b.Source, Premium2 = b.Premium, Delta = (-1 * b.Premium) 
   FROM #tmpWHPremium b 
      LEFT OUTER JOIN #tmpDBPremium a
         ON a.PolicyNumber = b.PolicyNumber and a.Period = b.Period
   WHERE a.Premium is NULL
   ORDER BY 1,2,3

   SET nocount OFF


