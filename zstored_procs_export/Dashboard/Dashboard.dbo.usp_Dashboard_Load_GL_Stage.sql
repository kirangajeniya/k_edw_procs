-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_GL_Stage


CREATE	PROCEDURE dbo.usp_Dashboard_Load_GL_Stage (@Verbose CHAR = NULL)
AS 

/************************************************************************************************************
**     Name:    usp_Dashboard_Load_GL_Stage
**     Desc:    Loads alls data needed for the dashboard from SunGL
**     Tables:  
** 		dbo.StageGL
** 		dbo.StagePerformance
**
**     Date:         Author:              DescriptiON:
**     ----------    ------------         -------------------------------------
**     09/24/2009    Jeff Devine          Initial VersiON
**     07/06/2010    Brent Dej            Gross performance changes
**     11/09/2010    Brent Dej            Implement configurable starting cutoff
**     11/10/2010    Brent Dej            Remove dbo.StageTime update 
**     11/29/2010    Brent Dej            Incorporate forecast data
**     01/13/2011    Brent Dej            Incorporate new Swiss Holding Co.
**     04/13/2011    Brent Dej            Exclude T3=A5520 for Swiss Holding Co. Direct Expenses
**     04/25/2011    Brent Dej            Change current period indicator to use admin.BuildParameters table
**     05/12/2011    Brent Dej            Avoid double counting of new Net Loss Excl measures in PPD calcs
**     05/18/2011    Brent Dej            Exclude T3=A5430 for Swiss Holding Co. Direct Expenses
**     11/17/2011    Brent Dej            Exclude T3=A5432 for Swiss Holding Co. Direct Expenses
**     02/16/2012    Brent Dej            Fix issue with GLAdjustments (primary key was not unique across ledgers)
**     04/09/2013    Brent Dej            Exclude T3=A5530 for Swiss Holding Co. Direct Expenses
**     04/10/2013    Brent Dej            Make the T3 exclusions for Swiss Hold Co. Direct Expenses table driven
**     05/20/2013    Brent Dej            Pick up 2010 allocated expenses from journal ZZAHC
**     01/13/2015    Brent Dej            Exclude Segment Corp from holding co. allocation routines for AWH
**     02/03/2015    Brent Dej            Exclude Segment Corp from holding co. Allocated Expenses allocation routines 
**     07/08/2015    Brent Dej            Allow for partial Dashboard build
**     12/16/2015    Brent Dej            SUN 6 Implementation
**     05/29/2016    Brent Dej            Fix issue with long journal reference values
**     06/03/2016    Brent Dej            Fix issue with long journal description values
**     06/06/2016    Brent Dej            Changes to Prior Year Development
**     06/07/2016    Brent Dej            Further changes to Prior Year Development
**     07/07/2016    Brent Dej            Make PY Development calc table driven
**     07/18/2016    Brent Dej            Add YOA (L10)
**     11/02/2016    Brent Dej            Add SUN Accident Year (L04)
**     09/12/2017    Brent Dej            Changes to the PY Development calculation
**     04/12/2018    Brent Dej            CY Development measures (net & gross) added
**     05/13/2019    Brent Dej            Adjust PY & CY measure calcs - add MUW journal type
**     08/16/2019    Brent Dej            Adjust PY & CY measure calcs - add MFEDA journal type
**     11/27/2020    Brent Dej            Filter out Fairfax WorldWide transactions
**     02/23/2021    Brent Dej            Load only latest GL Period data from SUN
**     03/02/2021    Brent Dej            Process rejectionlogic for current period onwards
**     07/23/2021    Brent Dej            Do not truncate StageDimension for a regular build
**     09/07/2021    Brent Dej            Add Fairfax Reporting Group dimension mapped via L03
*************************************************************************************************************/


   -- Get rid of performance killing displays
   SET nocount ON

    DECLARE @fwwL02 VARCHAR(20)
    SELECT  @fwwL02 = 'ZFW'

   /*
    * 
    * Step 0 - Determine build starting point
    *
    */
   DECLARE @StartYear int
   SELECT @StartYear = CONVERT(INT,ParameterValue)*1000 + 1
      FROM admin.BuildParameters
      WHERE ParameterName = 'BuildStart'

   /*
    * 
    * Step 1 - Determine what the current period to minimize data loaded from SUN
    *
    */
   DECLARE @CurrentPeriod INT
   SELECT @CurrentPeriod = CONVERT(INT, [ParameterValue])
       FROM [Dashboard].[admin].[BuildParameters]
       WHERE ParameterName = 'GLActualsStop'

	
 
  /*
    * 
    * Step 2 - Clear out the staging table, latest period onwards
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT 'Deleting from table dbo.StageGL'
      END

   -- remove latest month and onwards, to reload and catch any changes
   DELETE FROM dbo.StageGL WHERE Period >= @CurrentPeriod

   -- remove data prior to Dash starting cut-off (on necessary when the parm moves up)
   DELETE FROM dbo.StageGL WHERE Period < @StartYear

 
   /*
    * 
    * Step 3 - Load all NON-Budget Data from the FRG for the ** latest period ** based ON all of the account codes listed in admin.DataImportAccountCodes
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Loading NON-Budget GL Data'
      END

   INSERT INTO dbo.StageGL (Period,Segment,Region,LegalEntity,Office,BusinessType,LineOfBusiness,JournalType,JournalNumber,JournalLine,JournalDesc,JournalRef,ANAL_T0,ANAL_T1,ANAL_T2,ANAL_T3,ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T9,Acode,AccountCode,MeasureType,Measure,IsActual,IsBudget,IsRejected,JournalSource)
   --
   SELECT PERIOD as Period,
      ISNULL(seg.Segment,'Not Coded') as Segment,
      ISNULL(brn.Region, 'Not Coded') as Region,
      src.ANAL_T0 as LegalEntity,
      ISNULL(brn.Branch, 'Not Coded') as Office,
      ISNULL(seg.BusinessType, 'Not Coded') as BusinessType,
      ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded')  as LineOfBusiness,
      src.JRNAL_TYPE,
      src.JRNAL_NO,
      src.JRNAL_LINE,
      LEFT(src.DESCRIPTN,25),
      LEFT(src.TREFERENCE,15),
      src.ANAL_T0,
      src.ANAL_T1,
      src.ANAL_T2,
      src.ANAL_T3,
      src.ANAL_T4,
      src.ANAL_T5,
      src.ANAL_T6,
      src.ANAL_T7,
      src.ANAL_T9,
      code.Acode,
      LEFT(src.ACCNT_CODE,5) as AccountCode,
      ISNULL(code.Measure, 'Not Coded') as MeasureType,
      ISNULL(Amount, 0) as Measure,
      1 as IsActual,
      0 as IsBudget,
      0 as IsRejected,
      src.JRNAL_SRCE
   FROM AW_SRC.sun.FRG_A_SALFLDG src
   INNER JOIN AW_SRC.sun.FRG_ACNT acc
      ON src.ACCNT_CODE = acc.ACNT_CODE
   INNER JOIN admin.DataImportAccountCodes code
      ON LEFT(src.ACCNT_CODE,5) = code.AccountCode
   LEFT OUTER JOIN map.SunLineOfBusiness lob
      ON src.ANAL_T2 = lob.SunLineOfBusiness 
   LEFT OUTER JOIN map.SunSegmentBusType  seg
      ON src.ANAL_T1 = seg.GLSegment 
   LEFT OUTER JOIN map.SunBranch brn
      ON LEFT(src.ANAL_T5,4) = brn.GLBranch 
   LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
      ON src.ANAL_T1 = lo.Segment
      AND src.ANAL_T2 = lo.LineOfBusiness
   WHERE src.PERIOD = @CurrentPeriod 

   /*
    * 
    * Step 4 - Load all Budget Figures from the FRG for the ** latest period onwards ** based ON all of the account codes listed in admin.DataImportAccountCodes
    *			-- Note that budget informatiON is loaded from a different table in SunGL, SABFLDGFRG
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Loading Budget GL Data'
      END
	
   INSERT INTO dbo.StageGL (Period,Segment,Region,LegalEntity,Office,BusinessType,LineOfBusiness,JournalType,JournalNumber,JournalLine,JournalDesc,JournalRef,ANAL_T0,ANAL_T1,ANAL_T2,ANAL_T3,ANAL_T4,ANAL_T5,ANAL_T6,ANAL_T7,ANAL_T9,Acode,AccountCode,MeasureType,Measure,IsActual,IsBudget,IsRejected,JournalSource)
   --
   SELECT PERIOD as Period,
      ISNULL(seg.Segment,'Not Coded') as Segment,
      ISNULL(brn.Region, 'Not Coded') as Region,
      src.ANAL_T0 as LegalEntity,
      ISNULL(brn.Branch, 'Not Coded') as Office,
      ISNULL(seg.BusinessType, 'Not Coded') as BusinessType,
      ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded')  as LineOfBusiness,
      src.JRNAL_TYPE,
      src.JRNAL_NO,
      src.JRNAL_LINE,
      LEFT(src.DESCRIPTN,25),
      LEFT(src.TREFERENCE,15),
      src.ANAL_T0,
      src.ANAL_T1,
      src.ANAL_T2,
      src.ANAL_T3,
      src.ANAL_T4,
      src.ANAL_T5,
      src.ANAL_T6,
      src.ANAL_T7,
      src.ANAL_T9,
      code.Acode,
      LEFT(src.ACCNT_CODE,5) as AccountCode,
      ISNULL(code.Measure, 'Not Coded') as MeasureType,
      ISNULL(Amount, 0) as Measure,
      0 as IsActual,
      1 as IsBudget,
      0 as IsRejected,
      src.JRNAL_SRCE
   FROM AW_SRC.sun.FRG_B_SALFLDG src
   INNER JOIN AW_SRC.sun.FRG_ACNT acc
      ON src.ACCNT_CODE = acc.ACNT_CODE
   INNER JOIN admin.DataImportAccountCodes code
      ON LEFT(src.ACCNT_CODE,5) = code.AccountCode
   LEFT OUTER JOIN map.SunLineOfBusiness lob
      ON src.ANAL_T2 = lob.SunLineOfBusiness 
   LEFT OUTER JOIN map.SunSegmentBusType  seg
      ON src.ANAL_T1 = seg.GLSegment 
   LEFT OUTER JOIN map.SunBranch brn
      ON LEFT(src.ANAL_T5,4) = brn.GLBranch 
   LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
      ON src.ANAL_T1 = lo.Segment
      AND src.ANAL_T2 = lo.LineOfBusiness
   WHERE src.PERIOD >= @CurrentPeriod

   /*
    * 
    * Step 5 - Process Finnace business rules to reject invald or unwanted records
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Rejecting unwanted or invalid transactions'
      END
	
   -- Next we start to weed out accounts we know we don't want to deal with first is unused Lines Of Business
   UPDATE dbo.StageGL SET IsRejected = 1
      FROM dbo.StageGL g
        INNER JOIN admin.GLExclusions e
           ON  g.ANAL_T2 = e.CodeValue
           AND e.CodeType = 'L03'
           AND e.Active = 1
 
   -- Exclude data missing valid Line of Business (L03) 
   UPDATE dbo.StageGL SET IsRejected = 1 WHERE ANAL_T2 LIKE 'A%' AND Period >= @CurrentPeriod
   UPDATE dbo.StageGL SET IsRejected = 1 WHERE ANAL_T2 = ''      AND Period >= @CurrentPeriod

   -- Exclude Fairfax WorldWide
   UPDATE dbo.StageGL SET IsRejected = 1 WHERE ANAL_T1 = @fwwL02  AND Period >= @CurrentPeriod

   /*
    * 
    * Step 6 - Calculate Holding Company Operating Expenses by Segment Percentage
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Storing Holding Company Operating Expenses by Segment'
      END
		
   INSERT INTO dbo.StageGL
   --
   SELECT CONVERT(smalldatetime,GETDATE()) as EntryDate,
      gl.Period,
      alloc.Segment,
      'Not Coded' as Region, 
      'Allied World Holding Co - '+LEFT(gl.ANAL_T5,4) as LegalEntity, 
      'Not Coded' as Office, 
      'Not Coded' as BusinessType, 
      'Holding Company' as LineOfBusiness,
      JournalType,
      0 as JournalNumber, 
      0 as JournalLine,
      'Allocation' as JournalDesc,
      'Holdco' as JournalRef,
      '' as ANAL_T0, '' as ANAL_T1, '' as ANAL_T2, '' as ANAL_T3, '' as ANAL_T4, '' as ANAL_T5, '' as ANAL_T6, '' as ANAL_T7, '' as ANAL_T9,
      '12800' as Acode, 
      AccountCode,
      gl.MeasureType,
      ROUND(SUM(Measure * alloc.Allocation),2) as Measure,
      gl.IsActual,
      CASE gl.IsActual WHEN 0 THEN 1 ELSE 0 END as IsBudget, 
      0 as IsRejected,
      JournalSource
   FROM dbo.StageGL gl
      INNER JOIN admin.HoldingCompanyExpenseAllocations alloc
         ON  gl.IsActual = alloc.IsActual
         AND gl.IsBudget = alloc.IsBudget
         AND gl.Period between alloc.PeriodStart and alloc.PeriodEnd
   WHERE gl.ANAL_T1 = 'ADM'
      AND gl.ANAL_T2 = 'A0201'
      AND LEFT(gl.ANAL_T5,4) IN ('BBHC','ESHC')
      AND gl.Period >= @CurrentPeriod
   GROUP BY
      gl.Period,
      alloc.Segment,
      LEFT(gl.ANAL_T5,4),
      gl.JournalType,
      gl.AccountCode,
      gl.MeasureType,
      gl.IsActual,
      gl.JournalSource

	
	/*
	* 
	* Step 7 - Truncate our map.DimensionKey Table  ** for FULL Dashboard build only **
	*
	*/

	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT 'Truncating table dbo.StageDimension'
		END
 	
        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue = 'REDO')
           BEGIN
	      TRUNCATE TABLE dbo.StageDimension
           END

	
	/*
	* 
	* Step 8 - Create a unique key that combines all of the measures into a single ID
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Load map.DimensionKey with all possible combos'
		END	
	
        INSERT INTO dbo.StageDimension
        SELECT DISTINCT 
           gl.Period,
           CONVERT(varchar,RIGHT(gl.Period,2)) + '/01/' + CONVERT(varchar,LEFT(gl.Period,4)) as Date, 
           gl.Segment, 
           gl.Region, 
           gl.Office, 
           gl.BusinessType, 
           gl.LineOfBusiness
        FROM Dashboard.dbo.StageGL gl
             LEFT OUTER JOIN dashboard.dbo.stagedimension d
                ON  gl.Segment = d.Segment 
                AND gl.Region = d.Region 
                AND gl.Office = d.Office 
                AND gl.BusinessType = d.BusinessType 
                AND gl.LineOfBusiness = d.LineOfBusiness 
                AND gl.Period = d.Period
        WHERE d.Segment IS NULL
          AND IsRejected = 0

	
	
	/*
	* 
	* Step 9 - Truncate Staging Table
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Truncating dbo.StagePerformance'
		END	
	
	TRUNCATE TABLE dbo.StagePerformance

	/*
	* 
	* Step 10 - Loading StagePerformance in multiple stages to include Period Period Development
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Loading NON-Budget Prior Period Loss Data'
		END

	INSERT INTO dbo.StagePerformance
	SELECT
		dim.DimensionID,
		MeasureType,
		SUM(gl.Measure) as Measure,
		IsActual,
		IsBudget,
                CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	FROM dbo.StageGL gl
	INNER JOIN Dashboard.dbo.StageDimension dim
			ON gl.Period = dim.Period
			AND gl.Segment = dim.Segment
			AND gl.Region = dim.Region
			AND gl.Office = dim.Office
			AND gl.BusinessType = dim.BusinessType
			AND gl.LineOfBusiness = dim.LineOfBusiness
         -- Fairfax Reporting Group, new dimension
         LEFT OUTER JOIN map.SunLineOfBusiness lob
              ON gl.ANAL_T2 = lob.SunLineOfBusiness 	
	WHERE
		IsRejected = 0
	GROUP BY 
		dim.DimensionID,MeasureType,IsActual,IsBudget, CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END, 
                                                               CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                                                               ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	ORDER BY
		dim.DimensionID,MeasureType,IsBudget
	
	
	/*
	* 
	* Step 11 - Calculate the Prior Period Development 
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Calculating Prior Period Development'
		END
		
	INSERT INTO dbo.StagePerformance
	SELECT
		dim.DimensionID,
		'Prior Period Development' as MeasureType,
		SUM(gl.Measure) as Measure,
		IsActual,
		IsBudget,
                CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	FROM
		dbo.StageGL gl
	INNER JOIN
		Dashboard.dbo.StageDimension dim
			ON gl.Period = dim.Period
			AND gl.Segment = dim.Segment
			AND gl.Region = dim.Region
			AND gl.Office = dim.Office
			AND gl.BusinessType = dim.BusinessType
			AND gl.LineOfBusiness = dim.LineOfBusiness
        INNER JOIN Dashboard.admin.GLInclusions gi
                ON gl.AccountCode = gi.CodeValue
                AND gi.CodeType = 'AccountCode'
                AND gi.MeasureType = 'Prior Period Development'
                AND dim.Period between gi.PeriodStart AND gi.PeriodEnd
                AND gi.Active = 1
         -- Fairfax Reporting Group, new dimension
         LEFT OUTER JOIN map.SunLineOfBusiness lob
              ON gl.ANAL_T2 = lob.SunLineOfBusiness 	
	WHERE
		gl.IsRejected = 0
		AND gl.ANAL_T0 NOT IN ('NHB', 'SHC')                                                 -- Exclude the holding Company 
		AND gl.ANAL_T3 <> ''
		AND CONVERT(INT,LEFT(gl.ANAL_T3,4)) <  CONVERT(INT,LEFT(dim.Period,4))               -- Include PRIOR AY's only
                AND dim.Period <= '2017006'
 
	GROUP BY 
		dim.DimensionID,IsActual,IsBudget, CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                                                   CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                                                   ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	ORDER BY
		dim.DimensionID

	
	/*
 	 * 
	 * Step 12 - Calculate the GROSS Prior Period Development 
 	 *
 	 */
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Calcing Gross Prior Period Development'
		END
		
	INSERT INTO dbo.StagePerformance
	SELECT
		dim.DimensionID,
		'Prior Period Development - Gross' as MeasureType,
		SUM(gl.Measure) as Measure,
		IsActual,
		IsBudget,
                CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	FROM
		dbo.StageGL gl
	INNER JOIN
		Dashboard.dbo.StageDimension dim
			ON gl.Period = dim.Period
			AND gl.Segment = dim.Segment
			AND gl.Region = dim.Region
			AND gl.Office = dim.Office
			AND gl.BusinessType = dim.BusinessType
			AND gl.LineOfBusiness = dim.LineOfBusiness
        INNER JOIN Dashboard.admin.GLInclusions gi
                ON gl.AccountCode = gi.CodeValue
                AND gi.CodeType = 'AccountCode'
                AND gi.MeasureType = 'Prior Period Development - Gross'
                AND dim.Period between gi.PeriodStart AND gi.PeriodEnd
                AND gi.Active = 1
         -- Fairfax Reporting Group, new dimension
         LEFT OUTER JOIN map.SunLineOfBusiness lob
              ON gl.ANAL_T2 = lob.SunLineOfBusiness 	
	WHERE
		gl.IsRejected = 0
		AND gl.ANAL_T0 NOT IN ('NHB', 'SHC') -- Exclude the holding Company 
		AND gl.ANAL_T3 <> ''
		AND CONVERT(INT,LEFT(gl.ANAL_T3,4)) <  CONVERT(INT,LEFT(dim.Period,4))               -- Exclude current AY
                AND dim.Period <= '2017006'

	GROUP BY 
		dim.DimensionID,IsActual,IsBudget, CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                                                   CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                                                   ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	ORDER BY
		dim.DimensionID



	/*
	* 
	* Step 13 - Calculate the Prior Period Development (July 2017 onwards - add filters)
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Calculating Prior Period Development'
		END
		
	INSERT INTO dbo.StagePerformance
	SELECT
		dim.DimensionID,
		'Prior Period Development' as MeasureType,
		SUM(gl.Measure) as Measure,
		IsActual,
		IsBudget,
                CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	FROM
		dbo.StageGL gl
	INNER JOIN
		Dashboard.dbo.StageDimension dim
			ON gl.Period = dim.Period
			AND gl.Segment = dim.Segment
			AND gl.Region = dim.Region
			AND gl.Office = dim.Office
			AND gl.BusinessType = dim.BusinessType
			AND gl.LineOfBusiness = dim.LineOfBusiness
        INNER JOIN Dashboard.admin.GLInclusions gi
                ON gl.AccountCode = gi.CodeValue
                AND gi.CodeType = 'AccountCode'
                AND gi.MeasureType = 'Prior Period Development'
                AND dim.Period between gi.PeriodStart AND gi.PeriodEnd
                AND gi.Active = 1
         -- Fairfax Reporting Group, new dimension
         LEFT OUTER JOIN map.SunLineOfBusiness lob
              ON gl.ANAL_T2 = lob.SunLineOfBusiness 	

        WHERE
		gl.IsRejected = 0
		AND gl.ANAL_T0 NOT IN ('NHB', 'SHC')                                                 -- Exclude the holding Company 
		AND gl.ANAL_T3 <> ''
		AND CONVERT(INT,LEFT(gl.ANAL_T3,4)) <  CONVERT(INT,LEFT(dim.Period,4))               -- Include PRIOR AY's only
                AND dim.Period > '2017006'
                AND gl.JournalType IN ('FEED','MFEED','MUW','MFEDA')
                AND gl.JournalSource IN ('IBQGR','ICCIQ','PROIQ')
	GROUP BY 
		dim.DimensionID,IsActual,IsBudget, CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                                                   CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                                                   ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	ORDER BY
		dim.DimensionID

	
	/*
 	 * 
	 * Step 14 - Calculate the GROSS Prior Period Development (July 2017 onwards)
 	 *
 	 */
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Calcing Gross Prior Period Development'
		END
		
	INSERT INTO dbo.StagePerformance
	SELECT
		dim.DimensionID,
		'Prior Period Development - Gross' as MeasureType,
		SUM(gl.Measure) as Measure,
		IsActual,
		IsBudget,
                CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	FROM
		dbo.StageGL gl
	INNER JOIN
		Dashboard.dbo.StageDimension dim
			ON gl.Period = dim.Period
			AND gl.Segment = dim.Segment
			AND gl.Region = dim.Region
			AND gl.Office = dim.Office
			AND gl.BusinessType = dim.BusinessType
			AND gl.LineOfBusiness = dim.LineOfBusiness
        INNER JOIN Dashboard.admin.GLInclusions gi
                ON gl.AccountCode = gi.CodeValue
                AND gi.CodeType = 'AccountCode'
                AND gi.MeasureType = 'Prior Period Development - Gross'
                AND dim.Period between gi.PeriodStart AND gi.PeriodEnd
                AND gi.Active = 1
         -- Fairfax Reporting Group, new dimension
         LEFT OUTER JOIN map.SunLineOfBusiness lob
              ON gl.ANAL_T2 = lob.SunLineOfBusiness 	
	WHERE
		gl.IsRejected = 0
		AND gl.ANAL_T0 NOT IN ('NHB', 'SHC') -- Exclude the holding Company 
		AND gl.ANAL_T3 <> ''
		AND CONVERT(INT,LEFT(gl.ANAL_T3,4)) <  CONVERT(INT,LEFT(dim.Period,4))               -- Exclude current AY
                AND dim.Period > '2017006'
                AND gl.JournalType IN ('FEED','MFEED','MUW','MFEDA')
                AND gl.JournalSource IN ('IBQGR','ICCIQ','PROIQ')
	GROUP BY 
		dim.DimensionID,IsActual,IsBudget, CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                                                   CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                                                   ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	ORDER BY
		dim.DimensionID

---
---
	/**********************************************************************
	***********************************************************************
	* Step 15 - Calculate the Current Period Development (July 2017 onwards
	***********************************************************************
	**********************************************************************/

	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Calculating Current Period Development'
		END
		
	INSERT INTO dbo.StagePerformance
	SELECT
		dim.DimensionID,
		'Current Period Development' as MeasureType,
		SUM(gl.Measure) as Measure,
		IsActual,
		IsBudget,
                CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	FROM
		dbo.StageGL gl
	INNER JOIN
		Dashboard.dbo.StageDimension dim
			ON gl.Period = dim.Period
			AND gl.Segment = dim.Segment
			AND gl.Region = dim.Region
			AND gl.Office = dim.Office
			AND gl.BusinessType = dim.BusinessType
			AND gl.LineOfBusiness = dim.LineOfBusiness
        INNER JOIN Dashboard.admin.GLInclusions gi
                ON gl.AccountCode = gi.CodeValue
                AND gi.CodeType = 'AccountCode'
                AND gi.MeasureType = 'Current Period Development'
                AND dim.Period between gi.PeriodStart AND gi.PeriodEnd
                AND gi.Active = 1
         -- Fairfax Reporting Group, new dimension
         LEFT OUTER JOIN map.SunLineOfBusiness lob
              ON gl.ANAL_T2 = lob.SunLineOfBusiness 	

        WHERE
		gl.IsRejected = 0
		AND gl.ANAL_T0 <> 'NHB'                                                  -- Exclude the holding Company 
		AND gl.ANAL_T3 <> ''
		AND CONVERT(INT,LEFT(gl.ANAL_T3,4)) = CONVERT(INT,LEFT(dim.Period,4))               -- Include CURRENT AY only
                AND dim.Period > '2017006'
                AND gl.JournalType IN ('FEED','MFEED','MUW','MFEDA')
                AND gl.JournalSource IN ('IBQGR','ICCIQ','PROIQ')
                
	GROUP BY 
		dim.DimensionID,IsActual,IsBudget, CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                                                   CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                                                   ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	ORDER BY
		dim.DimensionID

	
	/*
 	 * 
	 * Step 16 - Calculate the GROSS Current Period Development (July 2017 onwards)
 	 *
 	 */
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Calcing Gross Current Period Development'
		END
		
	INSERT INTO dbo.StagePerformance
	SELECT
		dim.DimensionID,
		'Current Period Development - Gross' as MeasureType,
		SUM(gl.Measure) as Measure,
		IsActual,
		IsBudget,
                CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	FROM
		dbo.StageGL gl
	INNER JOIN
		Dashboard.dbo.StageDimension dim
			ON gl.Period = dim.Period
			AND gl.Segment = dim.Segment
			AND gl.Region = dim.Region
			AND gl.Office = dim.Office
			AND gl.BusinessType = dim.BusinessType
			AND gl.LineOfBusiness = dim.LineOfBusiness
        INNER JOIN Dashboard.admin.GLInclusions gi
                ON gl.AccountCode = gi.CodeValue
                AND gi.CodeType = 'AccountCode'
                AND gi.MeasureType = 'Current Period Development - Gross'
                AND dim.Period between gi.PeriodStart AND gi.PeriodEnd
                AND gi.Active = 1
         -- Fairfax Reporting Group, new dimension
         LEFT OUTER JOIN map.SunLineOfBusiness lob
              ON gl.ANAL_T2 = lob.SunLineOfBusiness 	
	WHERE
		gl.IsRejected = 0
		AND gl.ANAL_T0 <> 'NHB'  -- Exclude the holding Company 
		AND gl.ANAL_T3 <> ''
		AND CONVERT(INT,LEFT(gl.ANAL_T3,4)) = CONVERT(INT,LEFT(dim.Period,4))               -- Include current AY
                AND dim.Period > '2017006'
                AND gl.JournalType IN ('FEED','MFEED','MUW','MFEDA')
                AND gl.JournalSource IN ('IBQGR','ICCIQ','PROIQ')
                
	GROUP BY 
		dim.DimensionID,IsActual,IsBudget, CASE WHEN ANAL_T9 BETWEEN '2000' and '2100' THEN ANAL_T9 ELSE 'Not Coded' END,
                                                   CASE WHEN ANAL_T3 = '' THEN 'Not Coded' ELSE LEFT(ANAL_T3,4) END,
                                                   ISNULL(lob.FairfaxReportGroup, 'Not Coded')
	ORDER BY
		dim.DimensionID
	--
	-- Logic Complete
	--
	
    SET	nocount OFF

