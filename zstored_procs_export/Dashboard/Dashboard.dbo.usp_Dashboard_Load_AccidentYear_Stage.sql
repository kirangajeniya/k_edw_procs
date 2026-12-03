-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_AccidentYear_Stage


CREATE PROCEDURE dbo.usp_Dashboard_Load_AccidentYear_Stage 
AS 

	/*************************************************************************************************
	**		Name:	dbo.usp_Dashboard_Load_AccidentYear_Stage
	**		Desc:	Loads IBNR data for the Accident Year Report
	**		Tables:  
	**			dbo.StageAccidentYearRpt
	**	 			Destination data source for the Accident Year report
	**			dbo.StageDimension
	**	 			Add dimension member missing from Dashboard common dimension table
	**			dbo.StageIBNRGross
	**	 			Input data source for the IBNR Gross data
	**			dbo.StageIBNRCeded
	**	 			Input data source for the IBNR Net (Ceded) data
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		08/01/2011	Brent Dej	Initial version
        **              11/22/2011      Brent Dej       Add acquisition cost measure
        **              06/14/2012      Brent Dej       Incorporate adjustments
        **              06/28/2012      Brent Dej       Add Program and Industry dimensions
        **              07/23/2012      Brent Dej       Incorporate additional Net dimensions
        **              12/10/2012      Brent Dej       Reverse sign on commission measure
        **              03/08/2013      Brent Dej       Remove auto-populate of build parm
        **              08/19/2013      Brent Dej       Incorporate new business types for AWW
        **              11/19/2014      Brent Dej       Bermuda segment reorg
        **              02/18/2016      Brent Dej       SUN 6 L-code changes
        **              02/21/2016      Brent Dej       Query optimization
        **              04/01/2016      Brent Dej       Incorporate SUN L06 (branch) code
        **              11/27/2020      Brent Dej       Exclude Fairfax WorldWide data
        **              06/04/2021      Brent Dej       Load/re-load only latest quarter
	**
	*************************************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
 		
    -- Fairfax WorldWide exclusion
    DECLARE @fwwL02 VARCHAR(20)
    SELECT  @fwwL02 = 'ZFW'

    -- Find latest quarter
    DECLARE @lastGross CHAR(7), @lastNet CHAR(7)
          
    SELECT  @lastGross = ParameterValue + '003', @lastNet = ParameterValue + '003'
        FROM    admin.BuildParameters
        WHERE   ParameterName = 'BuildStart'



   /*
    * 
    * Step 1 - Clear out latest quarter accident year Dashboard data (or entire table if re-doing)
    *
    */
 
   IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue = 'REDO')
        BEGIN
	   TRUNCATE TABLE StageAccidentYearRpt
        END
        ELSE
        BEGIN 

           -- clear periods before build start, in case build start has been moved up
   	   DELETE dbo.StageAccidentYearRpt
	   FROM dbo.StageAccidentYearRpt a
	   INNER JOIN dbo.StageDimension d
	   ON a.DimensionID = d.DimensionID
	   WHERE d.Period < @lastGross

           SELECT @lastGross = MAX(SunPeriod)
           FROM dashboard.dbo.StageIBNRGross

           SELECT @lastNet = MAX(SunPeriod)
           FROM dashboard.dbo.StageIBNRCeded

   	   DELETE dbo.StageAccidentYearRpt
	   FROM dbo.StageAccidentYearRpt a
	   INNER JOIN dbo.StageDimension d
	   ON a.DimensionID = d.DimensionID
	   WHERE d.Period = @lastGross
	   AND a.GrossNet = 'Gross'

           DELETE dbo.StageAccidentYearRpt
	   FROM dbo.StageAccidentYearRpt a
	   INNER JOIN dbo.StageDimension d
	   ON a.DimensionID = d.DimensionID
	   WHERE d.Period = @lastNet
	   AND a.GrossNet = 'Net'
        END


   /*
    * 
    * Step 2 - Load all missing GROSS accident year dimensions into StageDimension
    *
    */

   INSERT dashboard.dbo.StageDimension
      (Period,
       Date,
       Segment,
       Region,
       Office,
       BusinessType,
       LineOfBusiness)
   --
   SELECT DISTINCT ibnr.SunPeriod,
      CONVERT(varchar,RIGHT(ibnr.SunPeriod,2)) + '/01/' + CONVERT(varchar,LEFT(ibnr.SunPeriod,4)) as Date,
      ISNULL(seg.Segment,'Not Coded') as Segment,
      ISNULL(br.Region, 'Not Coded') as Region,
      ISNULL(br.Branch, 'Not Coded') as Office,
      ISNULL(seg.BusinessType, 'Not Coded') as BusinessType,
      ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded')  as LineOfBusiness
      
   FROM dashboard.dbo.StageIBNRGross ibnr
      -- map SUN L03 code in IBNR data to Dashboard business unit
      LEFT OUTER JOIN dashboard.map.SunLineOfBusiness lob 
         ON ibnr.Sun_T2_Code = lob.SunLineOfBusiness

      -- map SUN L02 code to Dashboard segment/business type
      LEFT OUTER JOIN map.SunSegmentBusType  seg
         ON ibnr.Sun_T1_Code  = seg.GLSegment

      -- map SUN L06 code to Dashboard region/office
      LEFT OUTER JOIN dashboard.map.SunBranch br
         ON br.GLBranch = ibnr.BranchCode

      -- business unit exceptions
      LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
        ON ibnr.Sun_T1_Code = lo.Segment
        AND ibnr.Sun_T2_Code = lo.LineOfBusiness

      -- find *missing* StageDimension members through unmatched left outer join
      LEFT OUTER JOIN dashboard.dbo.StageDimension dim
         ON ibnr.SunPeriod = dim.Period
         AND ISNULL(seg.Segment,'Not Coded') = dim.Segment
         AND ISNULL(br.Region, 'Not Coded') = dim.Region
         AND ISNULL(br.Branch, 'Not Coded') = dim.Office
         AND ISNULL(seg.BusinessType, 'Not Coded') = dim.BusinessType
         AND ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') = dim.LineOfBusiness
 
    -- find *missing* StageDimension members through unmatched left outer join
    WHERE dim.DimensionID IS NULL
      AND ibnr.Sun_T1_Code <> @fwwL02
      AND ibnr.SunPeriod >= @lastGross


   /*
    * 
    * Step 2B - Load all missing GROSS accident year ADJUSTMENT dimensions into StageDimension
    *
    */

   INSERT dashboard.dbo.StageDimension
      (Period,
       Date,
       Segment,
       Region,
       Office,
       BusinessType,
       LineOfBusiness)
   --
   SELECT DISTINCT a.Period, 
      CONVERT(varchar,RIGHT(a.Period,2)) + '/01/' + CONVERT(varchar,LEFT(a.Period,4)) as Date,
      b.Segment,
      b.Region,
      b.Office,
      b.BusinessType,
      b.LineOfBusiness
   FROM (select distinct SunPeriod as Period from dashboard.dbo.StageIBNRGross) a
      INNER JOIN dashboard.admin.AccidentYearAdjustments b
         ON a.Period >= b.EffectivePeriod
      -- find *missing* StageDimension members through unmatched left outer join
      LEFT OUTER JOIN dashboard.dbo.StageDimension dim
         ON a.Period = dim.Period
         AND b.Segment = dim.Segment
         AND b.Region = dim.Region
         AND b.Office = dim.Office
         AND b.BusinessType = dim.BusinessType
         AND b.LineOfBusiness = dim.LineOfBusiness
    WHERE dim.DimensionID IS NULL 
       AND b.GrossNet = 'Gross'
       AND a.Period >= @lastGross


   /*
    * 
    * Step 3 - Load all NET accident year dimensions into StageDimension
    *
    */

   INSERT dashboard.dbo.StageDimension
      (Period,
       Date,
       Segment,
       Region,
       Office,
       BusinessType,
       LineOfBusiness)
   SELECT DISTINCT ibnr.SunPeriod,
      CONVERT(varchar,RIGHT(ibnr.SunPeriod,2)) + '/01/' + CONVERT(varchar,LEFT(ibnr.SunPeriod,4)) as Date,
      ISNULL(seg.Segment,'Not Coded') as Segment,
      ISNULL(br.Region, 'Not Coded') as Region,
      ISNULL(br.Branch, 'Not Coded') as Office,
      ISNULL(seg.BusinessType, 'Not Coded') as BusinessType,
      ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded')  as LineOfBusiness
      
   FROM dashboard.dbo.StageIBNRCeded ibnr
      -- map SUN L03 code in IBNR data to Dashboard business unit
      LEFT OUTER JOIN dashboard.map.SunLineOfBusiness lob 
         ON ibnr.Sun_T2_Code = lob.SunLineOfBusiness

      -- map SUN L02 code to Dashboard segment/business type
      LEFT OUTER JOIN map.SunSegmentBusType  seg
         ON ibnr.Sun_T1_Code  = seg.GLSegment

      -- map SUN L06 code to Dashboard region/office
      LEFT OUTER JOIN dashboard.map.SunBranch br
         ON br.GLBranch = ibnr.BranchCode

      -- business unit exceptions
      LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
        ON ibnr.Sun_T1_Code = lo.Segment
        AND ibnr.Sun_T2_Code = lo.LineOfBusiness

      -- find *missing* StageDimension members through unmatched left outer join
      LEFT OUTER JOIN dashboard.dbo.StageDimension dim
         ON ibnr.SunPeriod = dim.Period
         AND ISNULL(seg.Segment,'Not Coded') = dim.Segment
         AND ISNULL(br.Region, 'Not Coded') = dim.Region
         AND ISNULL(br.Branch, 'Not Coded') = dim.Office
         AND ISNULL(seg.BusinessType, 'Not Coded') = dim.BusinessType
         AND ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') = dim.LineOfBusiness

    -- find *missing* StageDimension members through unmatched left outer join
    WHERE dim.DimensionID IS NULL
      AND ibnr.Sun_T1_Code <> @fwwL02
      AND ibnr.SunPeriod >= @lastNet


   /*
    * 
    * Step 3B - Load all missing NET accident year ADJUSTMENT dimensions into StageDimension
    *
    */

   INSERT dashboard.dbo.StageDimension
      (Period,
       Date,
       Segment,
       Region,
       Office,
       BusinessType,
       LineOfBusiness)
   --
   SELECT DISTINCT a.Period, 
      CONVERT(varchar,RIGHT(a.Period,2)) + '/01/' + CONVERT(varchar,LEFT(a.Period,4)) as Date,
      b.Segment,
      b.Region,
      b.Office,
      b.BusinessType,
      b.LineOfBusiness
   FROM (select distinct SunPeriod as Period from dashboard.dbo.StageIBNRCeded) a
      INNER JOIN dashboard.admin.AccidentYearAdjustments b
         ON a.Period >= b.EffectivePeriod
      -- find *missing* StageDimension members through unmatched left outer join
      LEFT OUTER JOIN dashboard.dbo.StageDimension dim
         ON a.Period = dim.Period
         AND b.Segment = dim.Segment
         AND b.Region = dim.Region
         AND b.Office = dim.Office
         AND b.BusinessType = dim.BusinessType
         AND b.LineOfBusiness = dim.LineOfBusiness
    WHERE dim.DimensionID IS NULL
       AND b.GrossNet = 'Net'
       AND a.Period >= @lastNet  

   /*
    * 
    * Step 4 - Load GROSS accident year data
    *
    */

	

   SELECT 'Gross' as GrossNet,
      ISNULL(ibnr.GrossPremUSD,0.00) as WrittenPrem,
      ISNULL(ibnr.GrossEarnPremUSD,0.00) as EarnedPrem,     
      ISNULL(ibnr.GrossPaidLossUSD,0.00) as PaidLossALAE,
      (ISNULL(ibnr.GrossIncurredLossUSD,0.00) - ISNULL(ibnr.GrossPaidLossUSD,0.00)) as OSLossALAE,
      ISNULL(ibnr.GrossIncurredLossUSD,0.00) as IncurredLossALAE,
      ISNULL(ibnr.GrossIbnrUSD,0.00) as IBNR,
      (ISNULL(ibnr.GrossIncurredLossUSD,0.00) + ISNULL(ibnr.GrossIbnrUSD,0.00)) as Ultimate,
      ISNULL(ibnr.CommissionUSD,0.00) * -1.00 as Commission,
      ISNULL(ibnr.AccidentYear,'0000') as AccidentYear,
      ISNULL(ibnr.ActuarialLOB,'Not Coded') as ActuarialLOB,
      ISNULL(ibnr.LobName,'Not Coded') as SubLineOfBusiness,
      ISNULL(ibnr.PolicySource,'Not Coded') as PolicySource,
      ISNULL(ibnr.AssuredState,'Not Coded') as AssuredState, 
      ISNULL(ibnr.BrokerGroup,'Not Coded') as BrokerGroup,
      ISNULL(ibnr.BrokerName,'Not Coded') as Broker,
      ISNULL(ibnr.GoalGroup,'Not Coded') as GoalGroup,
      ISNULL(ibnr.PlanGroup,'Not Coded') as PlanGroup,
      ISNULL(ibnr.GrossAcquisitionCostUSD,0.00) as AcquisitionCost,
      LEFT(ISNULL(ibnr.Program,'Not Coded'),30) as Program,
      ISNULL(ibnr.Industry,'Not Coded') as Industry,
      ibnr.SunPeriod as Period,
      ISNULL(seg.Segment,'Not Coded') AS Segment,
      ISNULL(br.Region, 'Not Coded') AS Region,
      ISNULL(br.Branch, 'Not Coded') AS  Office,
      ISNULL(seg.BusinessType, 'Not Coded') AS BusinessType,
      ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') AS LineOfBusiness
   INTO #tmpIBNRGross
   FROM dashboard.dbo.StageIBNRGross ibnr
       -- map SUN L03 code in IBNR data to Dashboard business unit
      LEFT OUTER JOIN dashboard.map.SunLineOfBusiness lob 
         ON ibnr.Sun_T2_Code = lob.SunLineOfBusiness

      -- map SUN L02 code to Dashboard segment/business type
      LEFT OUTER JOIN map.SunSegmentBusType  seg
         ON ibnr.Sun_T1_Code  = seg.GLSegment

      -- map SUN L06 code to Dashboard region/office
      LEFT OUTER JOIN dashboard.map.SunBranch br
         ON br.GLBranch = ibnr.BranchCode

      -- business unit exceptions
      LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
        ON ibnr.Sun_T1_Code = lo.Segment
        AND ibnr.Sun_T2_Code = lo.LineOfBusiness
   WHERE ibnr.Sun_T1_Code <> @fwwL02
      AND ibnr.SunPeriod >= @lastGross

   INSERT dashboard.dbo.StageAccidentYearRpt
      (DimensionID,
       GrossNet,
       WrittenPrem,
       EarnedPrem,
       PaidLossALAE,
       OSLossALAE,
       IncurredLossALAE,
       IBNR,
       Ultimate,
       Commission,
       AccidentYear,
       ActuarialLOB,
       SubLineOfBusiness,
       PolicySource,
       AssuredState,
       BrokerGroup,
       Broker,
       GoalGroup,
       PlanGroup,
       AcquisitionCost,
       Program,
       Industry)
   SELECT dim.DimensionID,
       ibnr.GrossNet,
       ibnr.WrittenPrem,
       ibnr.EarnedPrem,     
       ibnr.PaidLossALAE,
       ibnr.OSLossALAE,
       ibnr.IncurredLossALAE,
       ibnr.IBNR,
       ibnr.Ultimate,
       ibnr.Commission,
       ibnr.AccidentYear,
       ibnr.ActuarialLOB,
       ibnr.SubLineOfBusiness,
       ibnr.PolicySource,
       ibnr.AssuredState, 
       ibnr.BrokerGroup,
       ibnr.Broker,
       ibnr.GoalGroup,
       ibnr.PlanGroup,
       ibnr.AcquisitionCost,
       ibnr.Program,
       ibnr.Industry
   From  #tmpIBNRGross ibnr
      -- map individual dimension members to single common dimension element in StageDimension
      INNER JOIN dashboard.dbo.StageDimension dim
         ON ibnr.Period = dim.Period
         AND ibnr.Segment = dim.Segment
         AND ibnr.Region = dim.Region
         AND ibnr.Office = dim.Office
         AND ibnr.BusinessType = dim.BusinessType
         AND ibnr.LineOfBusiness = dim.LineOfBusiness


   /*
    * 
    * Step 4B - Load GROSS accident year ADJUSTMENT data
    *
    */

   INSERT dashboard.dbo.StageAccidentYearRpt
      (DimensionID,
       GrossNet,
       WrittenPrem,
       EarnedPrem,
       PaidLossALAE,
       OSLossALAE,
       IncurredLossALAE,
       IBNR,
       Ultimate,
       Commission,
       AccidentYear,
       ActuarialLOB,
       SubLineOfBusiness,
       PolicySource,
       AssuredState,
       BrokerGroup,
       Broker,
       GoalGroup,
       PlanGroup,
       AcquisitionCost,
       Program,
       Industry) 
   SELECT dim.DimensionID,
      adj.GrossNet as GrossNet,
      ISNULL(adj.WrittenPrem,0.00) as WrittenPrem,
      ISNULL(adj.EarnedPrem,0.00) as EarnedPrem,     
      ISNULL(adj.PaidLossALAE,0.00) as PaidLossALAE,
      (ISNULL(adj.IncurredLossALAE,0.00) - ISNULL(adj.PaidLossALAE,0.00)) as OSLossALAE,
      ISNULL(adj.IncurredLossALAE,0.00) as IncurredLossALAE,
      ISNULL(adj.IBNR,0.00) as IBNR,
      (ISNULL(adj.IncurredLossALAE,0.00) + ISNULL(adj.IBNR,0.00)) as Ultimate,
      ISNULL(adj.Commission,0.00) * -1.00 as Commission,
      ISNULL(adj.AccidentYear,'0000') as AccidentYear,
      ISNULL(adj.ActuarialLOB,'Not Coded') as ActuarialLOB,
      ISNULL(adj.SubLineOfBusiness,'Not Coded') as SubLineOfBusiness,
      ISNULL(adj.PolicySource,'Not Coded') as PolicySource,
      ISNULL(adj.AssuredState,'Not Coded') as AssuredState, 
      ISNULL(adj.BrokerGroup,'Not Coded') as BrokerGroup,
      ISNULL(adj.Broker,'Not Coded') as Broker,
      ISNULL(adj.GoalGroup,'Not Coded') as GoalGroup,
      ISNULL(adj.PlanGroup,'Not Coded') as PlanGroup,
      ISNULL(adj.AcquisitionCost,0.00) as AcquisitionCost,
      ISNULL(adj.Program,'Not Coded') as Program,
      ISNULL(adj.Industry,'Not Coded') as Industry
   FROM (select distinct SunPeriod as Period from dashboard.dbo.StageIBNRGross) a
      INNER JOIN dashboard.admin.AccidentYearAdjustments adj
         ON a.Period >= adj.EffectivePeriod
      -- map individual dimension members to single common dimension element in StageDimension
      INNER JOIN dashboard.dbo.StageDimension dim
        ON a.Period = dim.Period
         AND adj.Segment = dim.Segment
         AND adj.Region = dim.Region
         AND adj.Office = dim.Office
         AND adj.BusinessType = dim.BusinessType
         AND adj.LineOfBusiness = dim.LineOfBusiness
   WHERE adj.GrossNet = 'Gross'
      AND a.Period >= @lastGross
 
   /*
    * 
    * Step 5 - Load NET (Ceded) accident year data
    *
    */
 
    SELECT 'Net' as GrossNet,
      ISNULL(ibnr.NetPremUSD,0.00) as WrittenPrem,
      ISNULL(ibnr.NetEarnPremUSD,0.00) as EarnedPrem,     
      ISNULL(ibnr.NetPaidLossUSD,0.00) as PaidLossALAE,
      (ISNULL(ibnr.NetIncurredLossUSD,0.00) - ISNULL(ibnr.NetPaidLossUSD,0.00)) as OSLossALAE,
      ISNULL(ibnr.NetIncurredLossUSD,0.00) as IncurredLossALAE,
      ISNULL(ibnr.NetIbnrUSD,0.00) as IBNR,
      (ISNULL(ibnr.NetIncurredLossUSD,0.00) + ISNULL(ibnr.NetIbnrUSD,0.00)) as Ultimate,
      ISNULL(ibnr.NetCommissionUSD,0.00) * -1.00 as Commission,
      ISNULL(ibnr.AccidentYear,'0000') as AccidentYear,
      ISNULL(ibnr.ActuarialLOB,'Not Coded') as ActuarialLOB,
      ISNULL(ibnr.LobName,'Not Coded') as SubLineOfBusiness,
      ISNULL(ibnr.PolicySource,'Not Coded') as PolicySource,
      ISNULL(ibnr.AssuredState,'Not Coded') as AssuredState, 
      ISNULL(ibnr.BrokerGroup,'Not Coded') as BrokerGroup,
      ISNULL(ibnr.BrokerName,'Not Coded') as Broker,
      ISNULL(ibnr.GoalGroup,'Not Coded') as GoalGroup,
      ISNULL(ibnr.PlanGroup,'Not Coded') as PlanGroup,
      ISNULL(ibnr.NetAcquisitionCostUSD,0.00) as AcquisitionCost,
      LEFT(ISNULL(ibnr.Program,'Not Coded'),30) as Program,
      ISNULL(ibnr.Industry,'Not Coded') as Industry,
      ibnr.SunPeriod as Period,
      ISNULL(seg.Segment,'Not Coded') AS Segment,
      ISNULL(br.Region, 'Not Coded') AS Region,
      ISNULL(br.Branch, 'Not Coded') AS  Office,
      ISNULL(seg.BusinessType, 'Not Coded') AS BusinessType,
      ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') AS LineOfBusiness
   INTO #tmpIBNRNet
   FROM dashboard.dbo.StageIBNRCeded ibnr
       -- map SUN L03 code in IBNR data to Dashboard business unit
      LEFT OUTER JOIN dashboard.map.SunLineOfBusiness lob 
         ON ibnr.Sun_T2_Code = lob.SunLineOfBusiness

      -- map SUN L02 code to Dashboard segment/business type
      LEFT OUTER JOIN map.SunSegmentBusType  seg
         ON ibnr.Sun_T1_Code  = seg.GLSegment

      -- map SUN L06 code to Dashboard region/office
      LEFT OUTER JOIN dashboard.map.SunBranch br
         ON br.GLBranch = ibnr.BranchCode

      -- business unit exceptions
      LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
        ON ibnr.Sun_T1_Code = lo.Segment
        AND ibnr.Sun_T2_Code = lo.LineOfBusiness
   WHERE ibnr.Sun_T1_Code <> @fwwL02
      AND ibnr.SunPeriod >= @lastNet 

   INSERT dashboard.dbo.StageAccidentYearRpt
      (DimensionID,
       GrossNet,
       WrittenPrem,
       EarnedPrem,
       PaidLossALAE,
       OSLossALAE,
       IncurredLossALAE,
       IBNR,
       Ultimate,
       Commission,
       AccidentYear,
       ActuarialLOB,
       SubLineOfBusiness,
       PolicySource,
       AssuredState,
       BrokerGroup,
       Broker,
       GoalGroup,
       PlanGroup,
       AcquisitionCost,
       Program,
       Industry)
  SELECT dim.DimensionID,
       ibnr.GrossNet,
       ibnr.WrittenPrem,
       ibnr.EarnedPrem,     
       ibnr.PaidLossALAE,
       ibnr.OSLossALAE,
       ibnr.IncurredLossALAE,
       ibnr.IBNR,
       ibnr.Ultimate,
       ibnr.Commission,
       ibnr.AccidentYear,
       ibnr.ActuarialLOB,
       ibnr.SubLineOfBusiness,
       ibnr.PolicySource,
       ibnr.AssuredState, 
       ibnr.BrokerGroup,
       ibnr.Broker,
       ibnr.GoalGroup,
       ibnr.PlanGroup,
       ibnr.AcquisitionCost,
       ibnr.Program,
       ibnr.Industry
   From  #tmpIBNRNet ibnr
      -- map individual dimension members to single common dimension element in StageDimension
      INNER JOIN dashboard.dbo.StageDimension dim
         ON ibnr.Period = dim.Period
         AND ibnr.Segment = dim.Segment
         AND ibnr.Region = dim.Region
         AND ibnr.Office = dim.Office
         AND ibnr.BusinessType = dim.BusinessType
         AND ibnr.LineOfBusiness = dim.LineOfBusiness
   /*
    * 
    * Step 5B - Load NET accident year ADJUSTMENT data
    *
    */

   INSERT dashboard.dbo.StageAccidentYearRpt
      (DimensionID,
       GrossNet,
       WrittenPrem,
       EarnedPrem,
       PaidLossALAE,
       OSLossALAE,
       IncurredLossALAE,
       IBNR,
       Ultimate,
       Commission,
       AccidentYear,
       ActuarialLOB,
       SubLineOfBusiness,
       PolicySource,
       AssuredState,
       BrokerGroup,
       Broker,
       GoalGroup,
       PlanGroup,
       AcquisitionCost,
       Program,
       Industry) 
   SELECT dim.DimensionID,
      adj.GrossNet as GrossNet,
      ISNULL(adj.WrittenPrem,0.00) as WrittenPrem,
      ISNULL(adj.EarnedPrem,0.00) as EarnedPrem,     
      ISNULL(adj.PaidLossALAE,0.00) as PaidLossALAE,
      (ISNULL(adj.IncurredLossALAE,0.00) - ISNULL(adj.PaidLossALAE,0.00)) as OSLossALAE,
      ISNULL(adj.IncurredLossALAE,0.00) as IncurredLossALAE,
      ISNULL(adj.IBNR,0.00) as IBNR,
      (ISNULL(adj.IncurredLossALAE,0.00) + ISNULL(adj.IBNR,0.00)) as Ultimate,
      ISNULL(adj.Commission,0.00) * -1.00 as Commission,
      ISNULL(adj.AccidentYear,'0000') as AccidentYear,
      ISNULL(adj.ActuarialLOB,'Not Coded') as ActuarialLOB,
      ISNULL(adj.SubLineOfBusiness,'Not Coded') as SubLineOfBusiness,
      ISNULL(adj.PolicySource,'Not Coded') as PolicySource,
      ISNULL(adj.AssuredState,'Not Coded') as AssuredState, 
      ISNULL(adj.BrokerGroup,'Not Coded') as BrokerGroup,
      ISNULL(adj.Broker,'Not Coded') as Broker,
      ISNULL(adj.GoalGroup,'Not Coded') as GoalGroup,
      ISNULL(adj.PlanGroup,'Not Coded') as PlanGroup,
      ISNULL(adj.AcquisitionCost,0.00) as AcquisitionCost,
      ISNULL(adj.Program,'Not Coded') as Program,
      ISNULL(adj.Industry,'Not Coded') as Industry
   FROM (select distinct SunPeriod as Period from dashboard.dbo.StageIBNRCeded) a
      INNER JOIN dashboard.admin.AccidentYearAdjustments adj
         ON a.Period >= adj.EffectivePeriod
      -- map individual dimension members to single common dimension element in StageDimension
      INNER JOIN dashboard.dbo.StageDimension dim
        ON a.Period = dim.Period
         AND adj.Segment = dim.Segment
         AND adj.Region = dim.Region
         AND adj.Office = dim.Office
         AND adj.BusinessType = dim.BusinessType
         AND adj.LineOfBusiness = dim.LineOfBusiness
   WHERE adj.GrossNet = 'Net'
      AND a.Period >= @lastNet


						
   /*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
		SELECT @v_data_datetime = CURRENT_TIMESTAMP

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	


