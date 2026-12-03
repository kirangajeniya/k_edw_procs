-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_Submission_Stage


CREATE PROCEDURE dbo.usp_Dashboard_Load_Submission_Stage (@Verbose CHAR = NULL)
AS 

        /*******************************************************************************************************
        **     Name:    usp_Dashboard_Load_Submission_Stage
        **     Desc:    Loads alls data needed for the Submissions dashboard 
        **     Tables:  
        **
        ** 		dbo.StageSubmission
        ** 			The stage table policy submission data
        **
        **
        **     Date:         Author:              Description:
        **     ----------    ------------         --------------------------------------------------------------------
        **     07/29/2010    Brent Dej            Initial Version
        **     10/04/2010    Brent Dej            Add logic to weed out quote/policy duplication in the counts
        **     11/10/2010    Brent Dej            Implement configurable starting cutoff
        **     11/26/2010    Brent Dej            Further exclusions for the QuoteAvailable logic
        **     02/01/2011    Brent Dej            Exclude future submissions > 1 year; incorporate renewal flag change 
        **     02/17/2011    Brent Dej            Change broker name to LEGAL name
        **     02/13/2012    Brent Dej            Add metrics mappings for OpenBox direct data
        **     01/31/2013    rmm                  added index logic
        **     08/19/2013    Brent Dej            Incorporate new business types for AWW
        **     05/01/2014    Brent Dej            Add broker state
        **     11/19/2014    Brent Dej            Bermuda segment reorg
        **     12/29/2015    Brent Dej            Move PL split from master Dashboard load
        **     03/09/2017    Brent Dej            Add broker city dimension
        **     05/29/2017    Brent Dej            Add broker county dimension 
        **     06/30/2017    Brent Dej            Changes for Premium System data
        **     07/25/2017    Brent Dej            Filter out FirstGen data (no quotes available)
        **     07/27/2017    Brent Dej            Filter out Premium System data (no quotes available)
        **     11/16/2017    Brent Dej            Include WebSure submissions
        **     03/01/2018    Brent Dej            Add Primary/Excess flag
        **     01/30/2019    Brent Dej            Add Broker Code
        **     04/02/2019    Brent Dej            Filter out WebSure quotes flagged as Policy, and duplicate policies
        **     02/16/2021    Brent Dej            Use LOB from source, rather than EDW map
	**     08/23/2021    Brent Dej            Decouple from etl.dbo.DAY
        **     09/10/2021    Brent Dej            Reference new EDW2 version of ATT_BRKR(_EDW) in stage.brokers
        **************************************************************************************************************/

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		


      /*
       * 
       * Step 0 - Determin build starting point
       *
       */
      DECLARE @StartYear int
      SELECT @StartYear = CONVERT(int,ParameterValue)
         FROM Dashboard.admin.BuildParameters
         WHERE ParameterName = 'BuildStart'


   /*
    * 
    * Step 1 - Clear out the staging table
    *
    */
	
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT 'Truncating table dbo.StageSubmission'
   END
    
   TRUNCATE TABLE Dashboard.dbo.StageSubmission
 
 
   /*
    * 
    * Step 2 - Create a temp table for StageSubmission
    *
    */

   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT 'Creating table #SubmissionDetail'
      END
		
    CREATE TABLE #SubmissionDetail (
	  SubmissionDetailID int IDENTITY(1,1) NOT NULL,
	  Period varchar(10) NULL,
	  Segment varchar(25) NULL,
	  Region varchar(25) NULL,
	  Office varchar(25) NULL,
	  BusinessType varchar(50) NULL,
	  LineOfBusiness varchar(50) NULL,
	  PolicyNumber varchar(50) NULL,
	  Submitted int  NULL, 
	  SubmittedOnExpiry int NULL,
	  QuoteAvailable int NULL,
	  Quoted int NULL,
	  Bound int NULL,
	  Lost int NULL,
	  Declined int NULL,
          PremiumITD decimal(15,2) NULL,
	  PolicyRecordType varchar(50) NULL,
	  PolicyStatus varchar(50) NULL,
	  Reason varchar(50) NULL,
	  SubLineOfBusiness varchar(50) NULL,
	  BrokerRegion varchar(50) NULL, 
	  BrokerGroup varchar(75) NULL,
	  Renewal varchar(15) NULL,
	  Industry varchar(125) NULL,
	  State varchar(15) NULL,
	  InceptionDate datetime NULL,
	  ExpiryDate datetime NULL,
	  AssumedDirect varchar(20) NULL,
	  ProductGroup varchar(50) NULL,
	  ProductDepartment varchar(50) NULL,
	  SectionName varchar(50) NULL,
	  PolicyCoverage varchar(50) NULL,
	  Broker varchar(100) NULL,
	  Assured varchar(100) NULL,
	  AssuredDBNumber varchar(30) NULL,
	  AssuredCountry varchar(50) NULL,
	  AssuredState varchar(50) NULL,
	  Underwriter varchar(50) NULL,
	  Reassured varchar(50) NULL,
	  PolicySource varchar(15) NULL,
          BE_ID varchar(30) NULL,
          BrokerState varchar(15) NULL,
          BrokerCity varchar(50) NULL,
          BrokerCounty varchar(100) NULL,
          PrimaryExcess varchar(100) NULL,
          BrokerCode varchar(30) NULL
   ) ON [PRIMARY]

 
   /*
    * 
    * Step 3 - Load all Genius/Darwin Policy Data from the last 5 years
    *
    */

   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Genius/Dragon Submission Details into #SubmissionDetail'
      END
	
   -- eliminate duplicates in State lookup table
   SELECT Description, MIN(CodeValue) as CodeValue
   INTO #State
   FROM DM_DataStandard.dbo.State 
   GROUP BY Description

   CREATE NONCLUSTERED INDEX [tmp_state] ON [dbo].[#State] ([Description])


   -- eliminate duplicates in County lookup table   
   SELECT ZIP_CODE, MAX(UPPER(COUNTY)) as COUNTY 
      INTO #tmpCounty
   FROM EDW_PREPROD.dbo.DRG_MVD_DW_CITY_STATE_ZIP_COUNTY GROUP BY ZIP_CODE

   CREATE NONCLUSTERED INDEX [tmp_cty] ON [dbo].[#tmpCounty] ([ZIP_CODE])
 


   INSERT INTO #SubmissionDetail (
	  Period,
	  Segment,
	  Region,
	  Office,
	  BusinessType,
	  LineOfBusiness,
	  PolicyNumber,
	  Submitted, 
	  SubmittedOnExpiry,
	  QuoteAvailable,
	  Quoted,
	  Bound,
	  Lost,
	  Declined,
          PremiumITD,
	  PolicyRecordType,
	  PolicyStatus,
	  Reason,
	  SubLineOfBusiness,
	  BrokerRegion, 
	  BrokerGroup,
	  Renewal,
	  Industry,
	  State,
	  InceptionDate,
	  ExpiryDate,
	  AssumedDirect,
	  ProductGroup,
	  ProductDepartment,
	  SectionName,
	  PolicyCoverage,
	  Broker,
	  Assured,
	  AssuredDBNumber,
	  AssuredCountry,
	  AssuredState,
	  Underwriter,
	  Reassured,
	  PolicySource,
          BE_ID,
          BrokerState,
          BrokerCity,
          BrokerCounty,
          PrimaryExcess,
          BrokerCode)	
   --
   SELECT SUBSTRING(convert(varchar(20),mpd.INCEPT__1,120),1,4)+'0'+SUBSTRING(convert(varchar(20),mpd.INCEPT__1,120),6,2) AS Period,
      ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded')  as Segment, 
      SUBSTRING(ISNULL(REPLACE (mpd.BRCH_GRP_NAME,'USA','US'),'Not Coded'),1,25) as Region,
      ISNULL(bran.Branch,'Not Coded') as Office,
      ISNULL(bt.BusinessType,'Not Coded')  AS BusinessType,
      ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded')  as LineOfBusiness,
      SUBSTRING(mpd.PLCY_NBR,1,50) AS Policy_Number, 
      0 AS Submitted,
      0 AS SubmittedOnExpiry,
      0 AS QuoteAvailable,
      0 AS Quoted,
      0 AS Bound,
      0 AS Lost, 
      0 AS Declined,
      0 AS PremiumITD,
      SUBSTRING(mpd.PLCY_REC_TYPE_NAME,1,50) AS Policy_Record_Type, 
      SUBSTRING(mpd.PLCY_STAT_NAME,1,50) AS Policy_Status, 
      SUBSTRING(mpd.REASON_NAME,1,50) as Reason,
      SUBSTRING(REPLACE(ISNULL(mpd.PLCY_LOB_NAME,'Not Coded'),'Uncoded', 'Not Coded'),1,50) as SubLineOfBusiness,
      SUBSTRING(REPLACE(ISNULL(brkr.BROKER_ZONE, 'Not Coded'),'Uncoded', 'Not Coded'),1,50) AS Broker_Production_Region, 
      SUBSTRING(ISNULL(mpd.BRKRGRP_NAME, 'Not Coded'),1,75) AS Broker_Group, 
      CASE mpd.RENEW_BUS_NAME 
         WHEN 'Yes' THEN 'Renewal'
         WHEN 'Renewal' THEN 'Renewal'   -- Feb 01 2011
         WHEN 'Uncoded' THEN 'Not Coded' 
         WHEN 'New Business' THEN
            CASE WHEN plcy.GENIUSEXPIRINGPOLICYNUM IS NULL THEN 'New Business'
                 ELSE 'Renewal'
            END
         ELSE 'Not Coded' 
      END AS Renewal_Business, 
      CASE naic.Sector WHEN 'Uncoded' THEN 'Not Coded' 
         ELSE SUBSTRING(IsNull(naic.Sector,'Not Coded'),1,125) END AS Assured_NAIC_Industry, 
      SUBSTRING(mpd.RISK_LOC_ST_CD,1,15) AS State,
      mpd.INCEPT__1 AS Inception_Date, 
      mpd.EXP__1 as Expiry_Date,
      CASE mpd.ASSMD_DIRECT_NAME WHEN 'Uncoded' THEN 'Not Coded' 
         ELSE SUBSTRING(mpd.ASSMD_DIRECT_NAME,1,20) END  AS AssumedDirect, 
      SUBSTRING(mpd.PROD_GRP_NAME,1,50) AS Product_Group, 
      SUBSTRING(mpd.PLCY_PROD_DEPT_NAME,1,50) AS Product_Department_Name, 
      SUBSTRING(mpd.SECT_NAME,1,50) as SectionName,
      SUBSTRING(REPLACE(ISNULL(mpd.PLCY_COV_TYPE_NAME, 'Not Coded'),'Uncoded', 'Not Coded'),1,50) as PolicyCoverage,
      SUBSTRING(mpd.BRKR_LEGAL_NM,1,100) as Broker,
      SUBSTRING(mpd.ASSRD_LEGAL_NM,1,100) AS Assured_Legal_Name,
      SUBSTRING(mpd.ASSRD_D_AND_B,1,30) as AssuredDBNumber,
      SUBSTRING(mpd.ASSRD_CTRY,1,50) as AssuredCountry,
      SUBSTRING(mpd.ASSRD_ST,1,50) as AssuredState,
      SUBSTRING(mpd.UW_NAME,1,50) as Underwriter,
      SUBSTRING(mpd.REASSRD_LEGAL_NM,1,50) as Reassured,
      SUBSTRING(plcy.POLICY_SOURCE,1,15) AS Policy_Source,
      SUBSTRING(mpd.BE_ID ,1,30) as DIRECT_MSTR_PLCY_OID,
      SUBSTRING(ISNULL(REPLACE(st.CodeValue,'-9999','Not Coded'), 'Not Coded'),1,15) as BrokerState,
      SUBSTRING(CASE plcy.POLICY_SOURCE WHEN 'DRAGON' THEN IsNull(mpd.BRKR_ADDR_LN_3, 'Not Coded') ELSE 'Not Coded' END,1,50) as BrokerCity,
      SUBSTRING(ISNULL(cnty.COUNTY, 'Not Coded'),1,100) AS BrokerCounty,
      CASE plcy.DR WHEN 'Umbrella' THEN plcy.DR WHEN 'Excess' THEN plcy.DR WHEN 'Primary' THEN plcy.DR ELSE 'Not Coded' END AS PrimaryExcess,
      CASE mpd.BRKR_CD WHEN '-9999' THEN 'Not Coded' WHEN 'NOOID' THEN 'Not Coded' ELSE SUBSTRING(mpd.BRKR_CD,1,30) END as BrokerCode
   FROM EDW_PREPROD.dbo.ATT_PLCY_EDW plcy 
        --
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd 
           ON plcy.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD 
           AND mpd.MSTR_PLCY_CD_1 IN ('Not classified at this level','1')
           AND mpd.PLCY_PROD_DEPT_CD <> 'C5' -- exclude program business as per reqs
	   AND YEAR(mpd.INCEPT__1) >= @StartYear
        --
        LEFT OUTER JOIN Dashboard.stage.brokers brkr 
           ON brkr.BRKR_CD = mpd.BRKR_CD COLLATE DATABASE_DEFAULT and brkr.start_date <= getdate() and brkr.end_date > getdate()
        --
        LEFT OUTER JOIN EDW_PREPROD.dbo.NAIC_2007 naic 
           ON mpd.ASSRD_NAIC = naic.NAIC_Code
        --
        LEFT OUTER JOIN Dashboard.map.EdwSegment segm
           ON mpd.BRANCH_NAME = segm.EdwBranch COLLATE DATABASE_DEFAULT

        -- join segment overrides
        LEFT OUTER JOIN Dashboard.map.SegmentOverride so
           ON  mpd.BRANCH_NAME = so.Branch COLLATE DATABASE_DEFAULT
           AND mpd.PLCY_PROD_DEPT_NAME = so.LineOfBusiness COLLATE DATABASE_DEFAULT

        --
        LEFT OUTER JOIN Dashboard.map.EdwBranch bran
           ON mpd.BRANCH_NAME = bran.EdwBranch COLLATE DATABASE_DEFAULT

        -- join business type maps
        LEFT OUTER JOIN Dashboard.map.EdwBUsinessType bt
           ON ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded') = bt.Segment
           AND plcy.US_BUSINESS_TYPE = bt.EDWBusinessType  COLLATE DATABASE_DEFAULT
           AND ISNULL(plcy.AwwFlag,'N') = bt.AwwFlag COLLATE DATABASE_DEFAULT
           AND bt.Active = 1

        --
        LEFT OUTER JOIN Dashboard.map.EdwLineOfBusiness lob
           ON mpd.PLCY_PROD_DEPT_NAME = lob.EDWLineOfBusiness COLLATE DATABASE_DEFAULT AND mpd.PLCY_LOB_NAME = lob.EDWSubLineOfBusiness COLLATE DATABASE_DEFAULT

        LEFT JOIN #State st
            ON mpd.BRKR_ST = st.Description COLLATE DATABASE_DEFAULT

 
        LEFT JOIN Dashboard.map.LineOfBusinessOverride lo
           ON mpd.PLCY_PROD_DEPT_NAME = lo.LineOfBusiness COLLATE DATABASE_DEFAULT
           AND plcy.US_BUSINESS_TYPE = lo.BusinessType COLLATE DATABASE_DEFAULT
           AND ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded') = lo.Segment

        LEFT JOIN #tmpCounty cnty
            ON LEFT(mpd.BRKR_POSTAL_CD,5) = cnty.ZIP_CODE COLLATE DATABASE_DEFAULT

   WHERE plcy.ICP is not NULL 
     AND plcy.POLICY_SOURCE NOT IN ( 'Not classified at this level' , 'FIRSTGEN', 'PREMIUM')
     AND mpd.PLCY_PROD_DEPT_NAME <> '-9999'
                


       -- remove WebSure duplicate (renamed) policies
       DELETE FROM #SubmissionDetail
             WHERE PolicySource = 'WEBSURE' AND CHARINDEX('/',PolicyNumber) = 0
	
   /*
    * 
    * Step 4 - Load all TIRS Submission Data from the last 5 years ** PHASE TWO - ADD RI DATA ** 
    *
    */

   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load TIRS Submission Details into #SubmissionDetail - FUTURE USE'
      END
		

   
   /*
    * 
    * Step 5 - Update any blank state entries to uncoded
    *
    */
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Updating blank state entries'
      END
	
   UPDATE #SubmissionDetail SET [State] = 'Not Coded' WHERE [State] = '-9999'



	
   /*
    * 
    * Step 6 - Update measure values
    *
    */

   UPDATE #SubmissionDetail
      SET Submitted = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
           ON a.PolicySource = b.EdwSourceSystem
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Submitted'
           AND a.PolicyStatus = b.EdwClassification
           AND a.PolicyRecordType = 'Quote'
           AND a.PolicySource = 'GENIUS'
   --
   UPDATE #SubmissionDetail
      SET Submitted = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
           ON a.PolicySource = b.EdwSourceSystem
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Submitted'
           AND a.PolicyStatus = b.EdwClassification
           AND a.PolicySource = 'DRAGON'
   --
   UPDATE #SubmissionDetail
      SET Submitted = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
           ON a.PolicySource = b.EdwSourceSystem
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Submitted'
           AND a.PolicyStatus = b.EdwClassification
           AND a.PolicySource = 'OPENBOX'
   --
   UPDATE #SubmissionDetail
      SET Submitted = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
           ON a.PolicySource = b.EdwSourceSystem
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Submitted'
           AND a.PolicyStatus = b.EdwClassification
           AND a.PolicySource = 'WEBSURE'
   --
   --  This is effectively a count of renewal submissions:
   --
   UPDATE #SubmissionDetail
      SET SubmittedOnExpiry = 1
   FROM #SubmissionDetail a
   WHERE a.Renewal = 'Renewal' and a.Submitted = 1

   --
   --
   UPDATE #SubmissionDetail
      SET Quoted = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
	   ON a.PolicySource = b.EdwSourceSystem
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Quoted'
	   AND a.PolicyStatus = b.EdwClassification
	   AND a.Submitted = 1
           AND a.PolicyRecordType = 'Quote'
           AND a.PolicySource = 'GENIUS'
   --
   UPDATE #SubmissionDetail
      SET Quoted = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
	   ON a.PolicySource = b.EdwSourceSystem
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Quoted'
	   AND a.PolicyStatus = b.EdwClassification
	   AND a.Submitted = 1
           AND a.PolicySource = 'DRAGON'
   --
   UPDATE #SubmissionDetail
      SET Quoted = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
	   ON a.PolicySource = b.EdwSourceSystem
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Quoted'
	   AND a.PolicyStatus = b.EdwClassification
	   AND a.Submitted = 1
           AND a.PolicySource = 'OPENBOX'
   --
   UPDATE #SubmissionDetail
      SET Quoted = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
	   ON a.PolicySource = b.EdwSourceSystem
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Quoted'
	   AND a.PolicyStatus = b.EdwClassification
	   AND a.Submitted = 1
           AND a.PolicySource = 'WEBSURE'
   --
   --
   UPDATE #SubmissionDetail
      SET Bound = 1
   FROM #SubmissionDetail a
	INNER JOIN Dashboard.map.EdwSubmissionMeasure b
	   ON a.PolicySource = b.EdwSourceSystem
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Bound'
	   AND a.PolicyStatus = b.EdwClassification
           AND a.PolicyRecordType = 'Policy'
           AND a.PolicySource = 'GENIUS'
   --
   UPDATE #SubmissionDetail
      SET Bound = 1
   FROM #SubmissionDetail a
	INNER JOIN Dashboard.map.EdwSubmissionMeasure b
	   ON a.PolicySource = b.EdwSourceSystem
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Bound'
	   AND a.PolicyStatus = b.EdwClassification
           AND a.Submitted = 1
           AND a.PolicySource = 'DRAGON'
   --
   UPDATE #SubmissionDetail
      SET Bound = 1
   FROM #SubmissionDetail a
	INNER JOIN Dashboard.map.EdwSubmissionMeasure b
	   ON a.PolicySource = b.EdwSourceSystem
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Bound'
	   AND a.PolicyStatus = b.EdwClassification
           AND a.Submitted = 1
           AND a.PolicySource = 'OPENBOX'
   --
   UPDATE #SubmissionDetail
      SET Bound = 1
   FROM #SubmissionDetail a
	INNER JOIN Dashboard.map.EdwSubmissionMeasure b
	   ON a.PolicySource = b.EdwSourceSystem
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Bound'
	   AND a.PolicyStatus = b.EdwClassification
           AND a.Submitted = 1
           AND a.PolicySource = 'WEBSURE'
   --
   --
   UPDATE #SubmissionDetail
      SET Declined = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
	   ON a.PolicySource = b.EdwSourceSystem
	   AND a.PolicySource = 'GENIUS'
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Declined'
	   AND a.PolicyStatus = b.EdwClassification

   --
   UPDATE #SubmissionDetail
      SET Declined = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
           ON a.PolicySource = b.EdwSourceSystem
           AND a.PolicySource = 'DRAGON'
           AND b.EdwMeasureSource = 'REASON_NAME'
           AND b.MeasureType = 'Declined'
           AND a.Reason = b.EdwClassification
           AND a.Submitted = 1

   --
   UPDATE #SubmissionDetail
      SET Declined = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
	   ON a.PolicySource = b.EdwSourceSystem
	   AND a.PolicySource = 'DRAGON'
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Declined'
	   AND a.PolicyStatus = b.EdwClassification
           AND a.Submitted = 1
   --
   UPDATE #SubmissionDetail
      SET Declined = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
	   ON a.PolicySource = b.EdwSourceSystem
	   AND a.PolicySource = 'OPENBOX'
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Declined'
	   AND a.PolicyStatus = b.EdwClassification
           AND a.Submitted = 1
   --
   UPDATE #SubmissionDetail
      SET Declined = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
	   ON a.PolicySource = b.EdwSourceSystem
	   AND a.PolicySource = 'WEBSURE'
	   AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
	   AND b.MeasureType = 'Declined'
	   AND a.PolicyStatus = b.EdwClassification
           AND a.Submitted = 1

   --
   --
   UPDATE #SubmissionDetail
      SET Lost = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
           ON a.PolicySource = b.EdwSourceSystem
           AND a.PolicySource = 'GENIUS'
           AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
           AND b.MeasureType = 'Lost'
           AND a.PolicyStatus = b.EdwClassification

   --
   UPDATE #SubmissionDetail
      SET Lost = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
           ON a.PolicySource = b.EdwSourceSystem
           AND a.PolicySource = 'DRAGON'
           AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
           AND b.MeasureType in ('Lost', 'NonRenewal')
           AND a.PolicyStatus = b.EdwClassification
           AND a.Submitted = 1

   --
   UPDATE #SubmissionDetail
      SET Lost = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
           ON a.PolicySource = b.EdwSourceSystem
           AND a.PolicySource = 'DRAGON'
           AND b.EdwMeasureSource = 'REASON_NAME'
           AND b.MeasureType in ('Lost', 'NonRenewal')
           AND a.Reason = b.EdwClassification
           AND a.Submitted = 1

   --
   UPDATE #SubmissionDetail
      SET Lost = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
           ON a.PolicySource = b.EdwSourceSystem
           AND a.PolicySource = 'OPENBOX'
           AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
           AND b.MeasureType = 'Lost'
           AND a.PolicyStatus = b.EdwClassification
           AND a.Submitted = 1
   --
   UPDATE #SubmissionDetail
      SET Lost = 1
   FROM #SubmissionDetail a
        INNER JOIN Dashboard.map.EdwSubmissionMeasure b
           ON a.PolicySource = b.EdwSourceSystem
           AND a.PolicySource = 'WEBSURE'
           AND b.EdwMeasureSource = 'PLCY_STAT_NAME'
           AND b.MeasureType = 'Lost'
           AND a.PolicyStatus = b.EdwClassification
           AND a.Submitted = 1

   --
   -- The QuoteAvailable flag is used to exclude certain lines of business from the submission metrics 
   --   (i.e. Bound:Quote Ratio) where the existence of a quote is not dependable
   -- Note: This exclusion list was thought originally to be static, but has been altered twice...
   --   the data should likley be moved to a table


   UPDATE #SubmissionDetail 
      SET QuoteAvailable = 1
   WHERE Submitted = 1

   --
   --
   UPDATE #SubmissionDetail 
      SET QuoteAvailable = 0
   FROM #SubmissionDetail a
      INNER JOIN Dashboard.admin.SubmissionQuoteExclude b
      ON a.Segment = b.Segment AND a.LineOfBusiness = b.LineOfBusiness
   WHERE a.PolicySource = 'DRAGON'
   --
   UPDATE #SubmissionDetail 
      SET QuoteAvailable = 0
   FROM #SubmissionDetail a
      INNER JOIN Dashboard.admin.SubmissionQuoteExclude b
      ON a.Segment = b.Segment AND a.LineOfBusiness = b.LineOfBusiness
   WHERE a.Submitted = 1
      AND a.PolicySource = 'GENIUS'
   --
   UPDATE #SubmissionDetail 
      SET QuoteAvailable = 0
   FROM #SubmissionDetail a
      INNER JOIN Dashboard.admin.SubmissionQuoteExclude b
      ON a.Segment = b.Segment AND a.LineOfBusiness = b.LineOfBusiness
   WHERE a.Submitted = 1
      AND a.PolicySource = 'OPENBOX'
   --
   UPDATE #SubmissionDetail 
      SET QuoteAvailable = 0
   FROM #SubmissionDetail a
      INNER JOIN Dashboard.admin.SubmissionQuoteExclude b
      ON a.Segment = b.Segment AND a.LineOfBusiness = b.LineOfBusiness
   WHERE a.Submitted = 1
      AND a.PolicySource = 'WEBSURE'
   --
   --
   UPDATE #SubmissionDetail 
      SET QuoteAvailable = 1
   WHERE Bound = 1
      AND PolicySource = 'GENIUS'
   --
   --
   UPDATE #SubmissionDetail 
      SET QuoteAvailable = 0
   FROM #SubmissionDetail a
      INNER JOIN Dashboard.admin.SubmissionQuoteExclude b
      ON a.Segment = b.Segment AND a.LineOfBusiness = b.LineOfBusiness
   WHERE a.Bound = 1
      AND a.PolicySource = 'GENIUS'

   --
   -- Update Premium Inception To Date, used to qualify Broker Top 25
   --
   UPDATE #SubmissionDetail
      SET PremiumITD = b.PremiumITD
   FROM #SubmissionDetail a 
        INNER JOIN Dashboard.stage.earnings b
           ON a.PolicyNumber = b.PolicyNumber 
     
   /*
    * 
    * Step 7 - Create missing Dimension members (not created via the GL staging load)
    *
    */

   INSERT INTO Dashboard.dbo.StageDimension (Period, Date, Segment, Region, Office, BusinessType, LineOfBusiness) 
   --
   SELECT distinct subm.Period, SUBSTRING(subm.Period,1,4)+'-'+SUBSTRING(subm.Period,6,2)+'-01',
          subm.Segment, subm.Region, subm.Office, subm.BusinessType, subm.LineOfBusiness 
   FROM #SubmissionDetail subm  
        LEFT OUTER JOIN Dashboard.dbo.StageDimension dim
           ON subm.Segment = dim.Segment 
           AND subm.Region = dim.Region 
           AND subm.Office = dim.Office 
           AND subm.BusinessType = dim.BusinessType 
           AND subm.LineOfBusiness = dim.LineOfBusiness 
           AND subm.Period = dim.Period
   WHERE dim.Segment is NULL 
     AND subm.Period <= (SELECT CONVERT(CHAR(4),CONVERT(int,SUBSTRING(ParameterValue,1,4))+1) + substring(ParameterValue,5,3)
                            FROM Dashboard.admin.BuildParameters
                            WHERE ParameterName = 'GLActualsStop')


   /*
    * 
    * Step 8 - Determine Dimension IDs and store data into dbo.StageSubmission
    *
    */
	
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Load Submission Details into dbo.StageSubmission'
      END
	
   INSERT INTO Dashboard.dbo.StageSubmission (
	DimensionID,
	PolicyNumber,
	Submitted,  
	SubmittedOnExpiry,
	QuoteAvailable,
	Quoted,
	Bound,
	Lost,
	Declined,
        PremiumITD,
	PolicyRecordType,
	PolicyStatus,
	Reason,
	SubLineOfBusiness, 
	BrokerRegion,
	BrokerGroup,
	Renewal,
	Industry, 
	State,
	InceptionDate, 
	ExpiryDate,
	AssumedDirect,
	ProductGroup,
	ProductDepartment,
	SectionName,
	PolicyCoverage,
	Broker,
	Assured,
	AssuredDBNumber,
	AssuredCountry,
	AssuredState,
	Underwriter,
	Reassured,
	PolicySource,
        BrokerState,
        BrokerCity,
        BrokerCounty,
        PrimaryExcess,
        BrokerCode)
   --
   SELECT 
	  dim.DimensionID,
	  subm.PolicyNumber,
	  subm.Submitted, 
	  subm.SubmittedOnExpiry,
	  subm.QuoteAvailable,
	  subm.Quoted,
	  subm.Bound,
	  subm.Lost,
	  subm.Declined,
          subm.PremiumITD,
	  subm.PolicyRecordType,
	  subm.PolicyStatus,
	  subm.Reason,
	  subm.SubLineOfBusiness,
	  subm.BrokerRegion, 
	  subm.BrokerGroup,
	  subm.Renewal,
	  subm.Industry,
	  subm.State,
	  subm.InceptionDate,
	  subm.ExpiryDate,
	  subm.AssumedDirect,
	  subm.ProductGroup,
	  subm.ProductDepartment,
	  subm.SectionName,
	  subm.PolicyCoverage,
	  subm.Broker,
	  subm.Assured,
	  subm.AssuredDBNumber,
	  subm.AssuredCountry,
	  subm.AssuredState,
	  subm.Underwriter,
	  subm.Reassured,
	  subm.PolicySource,
          subm.BrokerState,
          subm.BrokerCity,
          subm.BrokerCounty,
          subm.PrimaryExcess,
          subm.BrokerCode
   FROM #SubmissionDetail subm
        INNER JOIN Dashboard.dbo.StageDimension dim
           ON subm.Period = dim.Period
           AND subm.Segment = dim.Segment
           AND subm.Region = dim.Region
           AND subm.Office = dim.Office
           AND subm.BusinessType = dim.BusinessType
           AND subm.LineOfBusiness = dim.LineOfBusiness
   WHERE subm.Period <= (SELECT CONVERT(CHAR(4),CONVERT(int,SUBSTRING(ParameterValue,1,4))+1) + substring(ParameterValue,5,3)
                            FROM Dashboard.admin.BuildParameters
                            WHERE ParameterName = 'GLActualsStop')

   /*
    * 
    * Step 9 - Clean up our temp tables
    *
    */
	
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' - Drop temp table(s) '
      END
		
   DROP TABLE #SubmissionDetail

				
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
	SELECT @vdt_data_datetime  = @vdt_process_start_datetime       

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


