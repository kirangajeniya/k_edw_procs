-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_Retention_Stage


CREATE PROCEDURE dbo.usp_Dashboard_Load_Retention_Stage (@Verbose CHAR = NULL)
AS

	/*****************************************************************************
	**		Name:	[dbo].[usp_Dashboard_Load_Retention_Stage]
        **
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**  	09/08/2010      Brent Dej            Initial Version
        **     10/06/2010      Brent Dej            Eliminate double counting of Genius Property A/N Policies
        **     11/09/2010      Brent Dej            Implement configurable starting cutoff
        **     11/16/2010      Brent Dej            Remove the 001/002/003 rule
        **     04/11/2011      Brent Dej            Revised version (add Renewable flag)
        **     06/24/2011      Brent Dej            Fix the branch renewal issue
        **     09/08/2011      Brent Dej            Fix Lost/Declined count... move to expiry side
        **     03/15/2012      Brent Dej            Incoporate stored proc standard template
        **									version 1
	**	7/12/12			rmm			adding stats, missing_Stats_for_dash_load_retention & missing index idx_load_retention_stage
	**	1/29/13			rmm			template
        **     08/19/2013      Brent Dej            Incorporate new business types for AWW
        **     11/19/2014      Brent Dej            Bermuda segment reorg
        **     01/30/2015      Brent Dej            Update for policies with less than a year in force time
        **     05/26/2015      Brent Dej            New premium measure as at current FX rates
        **     12/29/2015      Brent Dej            Move PL split from master Dashboard load
        **     07/19/2016      Brent Dej            Query optimization
        **     03/09/2017      Brent Dej            Add broker city & broker state dimensions
        **     05/29/2017      Brent Dej            Add broker county dimension
        **     06/30/2017      Brent Dej            Changes for Premium System data
        **     03/02/2018      Brent Dej            Add Primary/Excess flag
        **     01/30/2019      Brent Dej            Add Broker Code
        **     04/02/2019      Brent Dej            Filter out WebSure quotes flagged as Policy, and duplicate policies
        **     04/09/2019      Brent Dej            Fix join on ITDPremium for expiry side (chg to INNER JOIN as per inception side)
        **     02/16/2021      Brent Dej            Use LOB from source, rather than EDW map
        **     03/12/2021      Brent Dej            Push ITD premium calculation to stage.earnings; Simplify expiry period calc
        **     06/03/2021      Brent Dej            Get limit & attachment from new stage.map_limits staging table
	**     08/26/2021      Brent Dej            Decouple from etl.dbo.DAY
        **     09/10/2021      Brent Dej            Reference new EDW2 version of ATT_BRKR(_EDW) in stage.brokers
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF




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


DECLARE @StartYear INT
SET @StartYear = (SELECT   CONVERT(INT , ParameterValue) FROM    dashboard.admin.BuildParameters WHERE   ParameterName = 'BuildStart')



	-- Clear out the resultant staging table
TRUNCATE TABLE dashboard.dbo.StageRetention


-- eliminate duplicates in County lookup table
SELECT ZIP_CODE, MAX(UPPER(COUNTY)) as COUNTY
   INTO #tmpCounty
FROM EDW_PREPROD.dbo.DRG_MVD_DW_CITY_STATE_ZIP_COUNTY GROUP BY ZIP_CODE

CREATE NONCLUSTERED INDEX [tmp_cty] ON [dbo].[#tmpCounty] ([ZIP_CODE])


  -- Load summary Genius/Dragon LIMIT data and RENEWABLE flag



   -- eliminate duplicates in State lookup table
   SELECT Description, MIN(CodeValue) as CodeValue
   INTO #State
   FROM DM_DataStandard.dbo.State
   GROUP BY Description



	-- Load all Genius/Dragon retention data (inception side)


	SELECT
			MAX(LAST_UPDT_DT) AS MaxDt
		,	MAX(LAST_UPDT_DT)as MaxUpdDt
        , PLCY_NBR
     INTO #ATT_PLCY_EDW_MAXDT
     FROM   EDW_PREPROD.dbo.ATT_PLCY_EDW
     WHERE  PLCY_NBR NOT LIKE '%Not classified%' AND LAST_UPDT_DT IS NOT NULL
     GROUP BY PLCY_NBR




     CREATE STATISTICS tmp_stat1 on #ATT_PLCY_EDW_MAXDT (MaxDt)
     CREATE STATISTICS tmp_stat2 on #ATT_PLCY_EDW_MAXDT (PLCY_NBR)
     CREATE STATISTICS tmp_stat3 on #ATT_PLCY_EDW_MAXDT (MaxUpdDt)

    SELECT code.PLCY_NBR,
           CASE PLCY_RENEW_OF WHEN 'NewPolicy' THEN 'New' ELSE 'Renewal' END AS Renewal,
           LEFT(ISNULL(PGM_PROGRAM_MANAGER, ISNULL(DR_SUBPROGRAM,'Not Coded')),100) as Program
       INTO #tmpProgram
       FROM EDW_PREPROD.dbo.ATT_PLCY_EDW code
          INNER JOIN #ATT_PLCY_EDW_MAXDT sub  ON sub.PLCY_NBR = code.PLCY_NBR AND sub.MaxDt = code.LAST_UPDT_DT
       WHERE  code.PLCY_NBR NOT LIKE '%Not classified%'
       GROUP BY  code.PLCY_NBR, PLCY_RENEW_OF, PGM_PROGRAM_MANAGER, DR_SUBPROGRAM



SELECT  SUBSTRING(CONVERT(VARCHAR(20) , mpd.INCEPT__1 , 120) , 1 , 4) + '0' + SUBSTRING(CONVERT(VARCHAR(20) , mpd.INCEPT__1 , 120) ,6 , 2) AS Period
      , ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded')  as Segment
      , SUBSTRING(ISNULL(REPLACE(mpd.BRCH_GRP_NAME , 'USA' , 'US') ,'Not Coded') , 1 , 25) COLLATE SQL_Latin1_General_CP1_CI_AS AS Region
      , SUBSTRING(ISNULL(bran.Branch , 'Not Coded') , 1 , 25) AS Office
      , ISNULL(bt.BusinessType,'Not Coded')  AS BusinessType
      , ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded')  as LineOfBusiness
      , SUBSTRING(mpd.PLCY_NBR , 1 , 50) COLLATE SQL_Latin1_General_CP1_CI_AS  AS PolicyNumber
      , 1 AS Inception
      , 0 AS Expiry
      , CASE WHEN ISNULL(prm.PremiumITD , 0.00) <> 0.00 THEN 1
             ELSE 0
        END AS Policy
      , CASE WHEN mpd.RENEW_BUS_NAME = 'New Business' AND ISNULL(prm.PremiumITD ,
                                                              0.00) <> 0.00 AND plcy.GENIUSEXPIRINGPOLICYNUM IS NULL
             THEN 1
             ELSE 0
        END AS NewPolicy
      , CASE WHEN mpd.RENEW_BUS_NAME = 'Renewal' AND ISNULL(prm.PremiumITD ,
                                                            0.00) <> 0.00
             THEN 1
             WHEN mpd.RENEW_BUS_NAME = 'Yes' AND ISNULL(prm.PremiumITD , 0.00) <> 0.00
             THEN 1
             WHEN mpd.RENEW_BUS_NAME = 'New Business' AND plcy.GENIUSEXPIRINGPOLICYNUM IS NOT NULL AND ISNULL(prm.PremiumITD ,
                                                              0.00) <> 0.00
             THEN 1
             ELSE 0
        END AS RenewalPolicy
      , 0 AS RenewedExpiry
      , 0 AS Lost
      , 0 AS Declined
      , ISNULL(lim.Renewable , 1) AS Renewable
      , ISNULL(lim.Limit_Base , 0) AS Limit_Base
      , ISNULL(lim.Limit_USD , 0) AS Limit_USD
      , ISNULL(prm.PremiumITD , 0.00) AS PremiumITD
      , 0 AS PremiumAnnual
      , SUBSTRING(mpd.PLCY_REC_TYPE_NAME , 1 , 50) AS Policy_Record_Type
      , SUBSTRING(mpd.PLCY_STAT_NAME , 1 , 50) COLLATE SQL_Latin1_General_CP1_CI_AS AS PolicyStatus
      , SUBSTRING(mpd.REASON_NAME , 1 , 50) COLLATE SQL_Latin1_General_CP1_CI_AS AS Reason
      , SUBSTRING(REPLACE(ISNULL(mpd.PLCY_LOB_NAME, 'Not Coded') ,
                          'Uncoded' , 'Not Coded') , 1 , 50) AS SubLineOfBusiness
      , CONVERT(varchar(50), 'Not Coded') AS Broker_Production_Region
      , SUBSTRING(ISNULL(mpd.BRKRGRP_NAME , 'Not Coded') , 1 , 75) AS Broker_Group
      , CASE mpd.RENEW_BUS_NAME
          WHEN 'Renewal' THEN 'Renewal'
          WHEN 'Yes' THEN 'Renewal'
          WHEN 'Uncoded' THEN 'Not Coded'
          WHEN 'New Business'
          THEN CASE WHEN plcy.GENIUSEXPIRINGPOLICYNUM IS NULL
                    THEN 'New Business'
                    ELSE 'Renewal'
               END
          ELSE 'Not Coded'
        END AS Renewal_Business
      , CONVERT(varchar(125), 'Not Coded') AS Assured_NAIC_Industry
      , SUBSTRING(mpd.RISK_LOC_ST_CD , 1 , 15) AS State
      , mpd.INCEPT__1 AS InceptionDate
      , mpd.EXP__1 AS ExpiryDate
      , CASE mpd.ASSMD_DIRECT_NAME
          WHEN 'Uncoded' THEN 'Not Coded'
          ELSE SUBSTRING(mpd.ASSMD_DIRECT_NAME , 1 , 20)
        END AS AssumedDirect
      , CASE mpd.PROD_GRP_NAME
          WHEN 'Not classified at this level' THEN 'Not Coded'
          ELSE SUBSTRING(ISNULL(mpd.PROD_GRP_NAME , 'Not Coded') , 1 , 50)
        END AS Product_Group
      , SUBSTRING(mpd.PLCY_PROD_DEPT_NAME , 1 , 50) AS Product_Department_Name
      , SUBSTRING(mpd.SECT_NAME , 1 , 50) AS SectionName
      , SUBSTRING(REPLACE(ISNULL(mpd.PLCY_COV_TYPE_NAME , 'Not Coded') ,
                          'Uncoded' , 'Not Coded') , 1 , 50) AS PolicyCoverage
      , SUBSTRING(mpd.BRKR_LEGAL_NM , 1 , 100) AS Broker
      , SUBSTRING(mpd.ASSRD_LEGAL_NM , 1 , 100) AS Assured_Legal_Name
      , SUBSTRING(ISNULL(mpd.ASSRD_D_AND_B , '') , 1 , 30) AS AssuredDBNumber
      , SUBSTRING(mpd.ASSRD_CTRY , 1 , 50) AS AssuredCountry
      , SUBSTRING(mpd.ASSRD_ST , 1 , 50) AS AssuredState
      , SUBSTRING(mpd.UW_NAME , 1 , 50) AS Underwriter
      , SUBSTRING(mpd.REASSRD_LEGAL_NM , 1 , 50) AS Reassured
      , CONVERT(varchar(100), 'Not Coded') AS Program
      , SUBSTRING(plcy.POLICY_SOURCE , 1 , 15) COLLATE SQL_Latin1_General_CP1_CI_AS AS PolicySource
      , ISNULL(prm.PremiumCurrentFX , 0.00) AS PremiumCurrentFX
      , mpd.ASSRD_NAIC
      , mpd.BRKR_CD
      , SUBSTRING(ISNULL(REPLACE(st.CodeValue,'-9999','Not Coded'), 'Not Coded'),1,15) as BrokerState
      , SUBSTRING(CASE plcy.POLICY_SOURCE WHEN 'DRAGON' THEN IsNull(mpd.BRKR_ADDR_LN_3, 'Not Coded') ELSE 'Not Coded' END,1,50) as BrokerCity
      , SUBSTRING(ISNULL(cnty.COUNTY, 'Not Coded'),1,100) AS BrokerCounty
      , CASE plcy.DR WHEN 'Umbrella' THEN plcy.DR WHEN 'Excess' THEN plcy.DR WHEN 'Primary' THEN plcy.DR ELSE 'Not Coded' END as PrimaryExcess
      , CASE mpd.BRKR_CD WHEN '-9999' THEN 'Not Coded' WHEN 'NOOID' THEN 'Not Coded' ELSE SUBSTRING(mpd.BRKR_CD,1,30) END as BrokerCode
INTO    #tmpRetention
FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW plcy -- join to all policies on/after BuildStart year
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON plcy.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD AND YEAR(mpd.INCEPT__1) >=  @StartYear
         AND mpd.MSTR_PLCY_CD_1 in ('Not classified at this level','1')

        -- join (calculated) summary limit data
        LEFT OUTER JOIN stage.map_limits lim ON plcy.MSTR_PLCY_CD = lim.MSTR_PLCY_CD COLLATE DATABASE_DEFAULT


        -- join common dimensions mapped from EDW
        LEFT OUTER JOIN map.EdwSegment segm ON mpd.BRANCH_NAME = segm.EdwBranch COLLATE DATABASE_DEFAULT

        -- join segment overrides
        LEFT OUTER JOIN Dashboard.map.SegmentOverride so
           ON  mpd.BRANCH_NAME = so.Branch COLLATE DATABASE_DEFAULT
           AND mpd.PLCY_PROD_DEPT_NAME = so.LineOfBusiness COLLATE DATABASE_DEFAULT

        -- join common dimensions mapped from EDW
        LEFT OUTER JOIN map.EdwBranch bran ON mpd.BRANCH_NAME = bran.EdwBranch COLLATE DATABASE_DEFAULT

        -- join business type maps
        LEFT OUTER JOIN Dashboard.map.EdwBUsinessType bt
           ON ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded') = bt.Segment
           AND plcy.US_BUSINESS_TYPE = bt.EDWBusinessType  COLLATE DATABASE_DEFAULT
           AND ISNULL(plcy.AwwFlag,'N') = bt.AwwFlag COLLATE DATABASE_DEFAULT
           AND bt.Active = 1


        -- join common dimensions mapped from EDW
        LEFT OUTER JOIN map.EdwLineOfBusiness lob ON mpd.PLCY_PROD_DEPT_NAME = lob.EDWLineOfBusiness COLLATE DATABASE_DEFAULT AND mpd.PLCY_LOB_NAME = lob.EDWSubLineOfBusiness COLLATE DATABASE_DEFAULT

        LEFT JOIN Dashboard.map.LineOfBusinessOverride lo
           ON mpd.PLCY_PROD_DEPT_NAME = lo.LineOfBusiness COLLATE DATABASE_DEFAULT
           AND plcy.US_BUSINESS_TYPE = lo.BusinessType COLLATE DATABASE_DEFAULT
           AND ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded') = lo.Segment


        -- join (calculated) summary GWP data
        INNER JOIN dashboard.stage.earnings prm ON mpd.PLCY_NBR = prm.PolicyNumber COLLATE DATABASE_DEFAULT AND prm.PremiumITD <> 0

        LEFT JOIN #State st
            ON mpd.BRKR_ST = st.Description COLLATE DATABASE_DEFAULT

        LEFT JOIN #tmpCounty cnty
            ON LEFT(mpd.BRKR_POSTAL_CD,5) = cnty.ZIP_CODE COLLATE DATABASE_DEFAULT

   -- all policies (inner join on MAP_POLICY_DIRECT already restricts to BuildStart year and on
WHERE   plcy.ICP IS NOT NULL
		AND plcy.POLICY_SOURCE NOT IN  ('Not classified at this level')
		 AND mpd.PLCY_PROD_DEPT_NAME NOT IN  ('-9999')






   -- Load all Genius/Dragon retention data (expiry side)


INSERT  #tmpRetention
   --

   SELECT   CASE WHEN DATEDIFF(DAY, mpd.INCEPT__1, mpd.EXP__1) BETWEEN 364 AND 366
                 THEN SUBSTRING(CONVERT(VARCHAR(20) , DATEADD(YEAR,1,mpd.INCEPT__1), 120), 1, 4) + '0' + SUBSTRING(CONVERT(VARCHAR(20), mpd.INCEPT__1, 120),6, 2)
                           ELSE SUBSTRING(CONVERT(VARCHAR(20) , mpd.EXP__1 , 120) , 1 , 4) + '0' + SUBSTRING(CONVERT(VARCHAR(20) , mpd.EXP__1 , 120) ,6 , 2)
                            END AS Period

              , ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded')  as Segment
              , SUBSTRING(ISNULL(REPLACE(mpd.BRCH_GRP_NAME , 'USA' , 'US') ,
                                 'Not Coded') , 1 , 25) COLLATE SQL_Latin1_General_CP1_CI_AS AS Region
              , SUBSTRING(ISNULL(bran.Branch , 'Not Coded') , 1 , 25) AS Office
              , ISNULL(bt.BusinessType,'Not Coded')  AS BusinessType
              , ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded')  as LineOfBusiness
              , SUBSTRING(mpd.PLCY_NBR , 1 , 50) COLLATE SQL_Latin1_General_CP1_CI_AS AS Policy_Number
              , 0 AS Inception
              , 1 AS Expiry
              , 0 AS Policy
              , 0 AS NewPolicy
              , 0 AS RenewalPolicy
              , CASE WHEN mpd.PLCY_STAT_NAME = 'Cancelled' THEN 0
                     WHEN mpd.PLCY_STAT_NAME = 'Expired' AND mpd.RENEW_BUS_NAME = 'New Business' AND plcy.GENIUSEXPIRINGPOLICYNUM IS NULL
                     THEN 0
                     ELSE 1
                END AS RenewedExpiry
              , 0 AS Lost
              , 0 AS Declined
              , ISNULL(lim.Renewable , 1) AS Renewable
              , ISNULL(lim.Limit_Base , 0) AS Limit_Base
              , ISNULL(lim.Limit_USD , 0) AS Limit_USD
              , prm.PremiumITD AS PremiumITD
              , 0 AS PremiumAnnual
              , SUBSTRING(mpd.PLCY_REC_TYPE_NAME , 1 , 50) AS Policy_Record_Type
              , SUBSTRING(mpd.PLCY_STAT_NAME , 1 , 50) COLLATE SQL_Latin1_General_CP1_CI_AS  AS Policy_Status
              , SUBSTRING(mpd.REASON_NAME , 1 , 50) COLLATE SQL_Latin1_General_CP1_CI_AS AS Reason
              , SUBSTRING(REPLACE(ISNULL(mpd.PLCY_LOB_NAME, 'Not Coded') ,
                                  'Uncoded' , 'Not Coded') , 1 , 50) AS SubLineOfBusiness
              , CONVERT(varchar(50), 'Not Coded') AS Broker_Production_Region
              , SUBSTRING(ISNULL(mpd.BRKRGRP_NAME , 'Not Coded') , 1 , 75) AS Broker_Group
              , CASE mpd.RENEW_BUS_NAME
                  WHEN 'Renewal' THEN 'Renewal'
                  WHEN 'Yes' THEN 'Renewal'
                  WHEN 'Uncoded' THEN 'Not Coded'
                  WHEN 'New Business'
                  THEN CASE WHEN plcy.GENIUSEXPIRINGPOLICYNUM IS NULL
                            THEN 'New Business'
                            ELSE 'Renewal'
                       END
                  ELSE 'Not Coded'
                END AS Renewal_Business
              , CONVERT(varchar(125), 'Not Coded') AS Assured_NAIC_Industry
              , SUBSTRING(mpd.RISK_LOC_ST_CD , 1 , 15) AS State
              , mpd.INCEPT__1 AS Inception_Date
              , mpd.EXP__1 AS Expiry_Date
              , CASE mpd.ASSMD_DIRECT_NAME
                  WHEN 'Uncoded' THEN 'Not Coded'
                  ELSE SUBSTRING(mpd.ASSMD_DIRECT_NAME , 1 , 20)
                END AS AssumedDirect
              , CASE mpd.PROD_GRP_NAME
                  WHEN 'Not classified at this level' THEN 'Not Coded'
                  ELSE SUBSTRING(ISNULL(mpd.PROD_GRP_NAME , 'Not Coded') , 1 ,
                                 50)
                END AS Product_Group
              , SUBSTRING(mpd.PLCY_PROD_DEPT_NAME , 1 , 50) AS Product_Department_Name
              , SUBSTRING(mpd.SECT_NAME , 1 , 50) AS SectionName
              , SUBSTRING(REPLACE(ISNULL(mpd.PLCY_COV_TYPE_NAME , 'Not Coded') ,
                                  'Uncoded' , 'Not Coded') , 1 , 50) AS PolicyCoverage
              , SUBSTRING(mpd.BRKR_LEGAL_NM , 1 , 100) AS Broker
              , SUBSTRING(mpd.ASSRD_LEGAL_NM , 1 , 100) AS Assured_Legal_Name
              , SUBSTRING(ISNULL(mpd.ASSRD_D_AND_B , '') , 1 , 30) AS AssuredDBNumber
              , SUBSTRING(mpd.ASSRD_CTRY , 1 , 50) AS AssuredCountry
              , SUBSTRING(mpd.ASSRD_ST , 1 , 50) AS AssuredState
              , SUBSTRING(mpd.UW_NAME , 1 , 50) AS Underwriter
              , SUBSTRING(mpd.REASSRD_LEGAL_NM , 1 , 50) AS Reassured
              , CONVERT(varchar(100), 'Not Coded') AS Program
              , SUBSTRING(plcy.POLICY_SOURCE , 1 , 15) COLLATE SQL_Latin1_General_CP1_CI_AS AS Policy_Source
              , ISNULL(prm.PremiumCurrentFX , 0.00) AS PremiumCurrentFX
              , mpd.ASSRD_NAIC
              , mpd.BRKR_CD
              , SUBSTRING(ISNULL(REPLACE(st.CodeValue,'-9999','Not Coded'), 'Not Coded'),1,15) as BrokerState
              , SUBSTRING(CASE plcy.POLICY_SOURCE WHEN 'DRAGON' THEN IsNull(mpd.BRKR_ADDR_LN_3, 'Not Coded') ELSE 'Not Coded' END,1,50) as BrokerCity
              , SUBSTRING(ISNULL(cnty.COUNTY, 'Not Coded'),1,100) AS BrokerCounty
              , CASE plcy.DR WHEN 'Umbrella' THEN plcy.DR WHEN 'Excess' THEN plcy.DR WHEN 'Primary' THEN plcy.DR ELSE 'Not Coded' END as PrimaryExcess
              , CASE mpd.BRKR_CD WHEN '-9999' THEN 'Not Coded' WHEN 'NOOID' THEN 'Not Coded' ELSE SUBSTRING(mpd.BRKR_CD,1,30) END as BrokerCode
        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW plcy -- join to all policies on/after BuildStart year
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON plcy.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD AND YEAR(mpd.EXP__1) >= (@StartYear - 1)


                AND mpd.MSTR_PLCY_CD_1 IN ('Not classified at this level','1')

        -- join (calculated) summary limit data
                LEFT OUTER JOIN stage.map_limits lim ON plcy.MSTR_PLCY_CD = lim.MSTR_PLCY_CD COLLATE DATABASE_DEFAULT

        -- join common dimensions mapped from EDW
                LEFT OUTER JOIN map.EdwSegment segm ON mpd.BRANCH_NAME = segm.EdwBranch COLLATE DATABASE_DEFAULT

        -- join segment overrides
        LEFT OUTER JOIN Dashboard.map.SegmentOverride so
           ON  mpd.BRANCH_NAME = so.Branch COLLATE DATABASE_DEFAULT
           AND mpd.PLCY_PROD_DEPT_NAME = so.LineOfBusiness COLLATE DATABASE_DEFAULT

        -- join common dimensions mapped from EDW
                LEFT OUTER JOIN map.EdwBranch bran ON mpd.BRANCH_NAME = bran.EdwBranch COLLATE DATABASE_DEFAULT

        -- join business type maps
        LEFT OUTER JOIN Dashboard.map.EdwBUsinessType bt
           ON ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded') = bt.Segment
           AND plcy.US_BUSINESS_TYPE = bt.EDWBusinessType  COLLATE DATABASE_DEFAULT
           AND ISNULL(plcy.AwwFlag,'N') = bt.AwwFlag COLLATE DATABASE_DEFAULT
           AND bt.Active = 1

        -- join common dimensions mapped from EDW
                LEFT OUTER JOIN map.EdwLineOfBusiness lob ON mpd.PLCY_PROD_DEPT_NAME = lob.EDWLineOfBusiness COLLATE DATABASE_DEFAULT AND mpd.PLCY_LOB_NAME = lob.EDWSubLineOfBusiness COLLATE DATABASE_DEFAULT

        LEFT JOIN Dashboard.map.LineOfBusinessOverride lo
           ON mpd.PLCY_PROD_DEPT_NAME = lo.LineOfBusiness COLLATE DATABASE_DEFAULT
           AND plcy.US_BUSINESS_TYPE = lo.BusinessType COLLATE DATABASE_DEFAULT
           AND ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded') = lo.Segment

         -- join (calculated) summary GWP data
                INNER JOIN dashboard.stage.earnings prm ON mpd.PLCY_NBR = prm.PolicyNumber COLLATE DATABASE_DEFAULT AND prm.PremiumITD <> 0

        LEFT JOIN #State st
            ON mpd.BRKR_ST = st.Description COLLATE DATABASE_DEFAULT

        LEFT JOIN #tmpCounty cnty
            ON LEFT(mpd.BRKR_POSTAL_CD,5) = cnty.ZIP_CODE COLLATE DATABASE_DEFAULT

   -- all policies (inner join on MAP_POLICY_DIRECT already restricts to BuildStart year and on
        WHERE   plcy.ICP IS NOT NULL
        AND plcy.POLICY_SOURCE NOT IN ( 'Not classified at this level')
         AND mpd.PLCY_PROD_DEPT_NAME NOT IN ('-9999')


       -- remove WebSure quotes flagged as Policy, and duplicate (renamed) policies
       DELETE FROM #tmpRetention
             WHERE PolicySource = 'WEBSURE' AND (PolicyNumber like '-9999%' or CHARINDEX('/',PolicyNumber) = 0)

create INDEX tmp_idx ON #tmpRetention (PolicyNumber) INCLUDE (inceptiondate,expirydate) WITH (MAXDOP = 8, SORT_IN_TEMPDB = ON)
create statistics missing_stat on #tmpRetention (policystatus)
create statistics missing_stat2 on #tmpRetention (expirydate)
create statistics missing_stat3 on #tmpRetention (inceptiondate)


-- add Program indicator
UPDATE  #tmpRetention
   SET Program = ISNULL(pgm.Program , 'Not Coded')
FROM #tmpRetention r
        INNER JOIN #tmpProgram pgm ON pgm.PLCY_NBR = r.PolicyNumber COLLATE DATABASE_DEFAULT


-- add Industry dimension
UPDATE  #tmpRetention
   SET Assured_NAIC_Industry = CASE naic.Sector
          WHEN 'Uncoded' THEN 'Not Coded'
          ELSE SUBSTRING(ISNULL(naic.Sector , 'Not Coded') , 1 , 125)
        END
FROM #tmpRetention r
   INNER JOIN EDW_PREPROD.dbo.NAIC_2007 naic ON r.ASSRD_NAIC = naic.NAIC_Code COLLATE DATABASE_DEFAULT

-- add Broker Production Region dimension
UPDATE  #tmpRetention
   SET Broker_Production_Region = SUBSTRING(REPLACE(ISNULL(brkr.BROKER_ZONE , 'Not Coded') , 'Uncoded' ,'Not Coded') , 1 , 50)
FROM #tmpRetention r
   INNER JOIN Dashboard.stage.brokers brkr ON brkr.BRKR_CD = r.BRKR_CD COLLATE DATABASE_DEFAULT AND brkr.start_date <= GETDATE() AND brkr.end_date > GETDATE()


-- Update any blank state entries to uncoded
UPDATE  #tmpRetention
SET     [State] = 'Not Coded'
WHERE   [State] = '-9999'


-- Update any blank state entries to uncoded
UPDATE  #tmpRetention
SET     [Broker_Group] = 'Not Coded'
WHERE   [Broker_Group] = 'Not classified at this level'


   -- Update additional measure values



   -- calculate annualized premium from ITD premium
UPDATE  #tmpRetention
SET     PremiumAnnual = CASE WHEN DATEDIFF(DAY, a.InceptionDate, a.ExpiryDate) > 1
                             THEN ROUND(CONVERT(NUMERIC(12 , 8) , 365.00 / DATEDIFF(DAY ,
                                                              a.InceptionDate ,
                                                              a.ExpiryDate)) * b.PremiumITD ,
                                        0)
                             WHEN DATEDIFF(DAY, a.InceptionDate, a.ExpiryDate) = 1
                             THEN  b.PremiumITD
                             ELSE 0.00
                        END
FROM    #tmpRetention a
        INNER JOIN dashboard.stage.earnings b ON a.PolicyNumber = b.PolicyNumber




   -- flag declined policies
UPDATE  #tmpRetention
SET     Declined = 1
FROM    #tmpRetention a -- mapping table (Status) defn for Genius
        INNER JOIN map.EdwSubmissionMeasure b ON a.PolicySource = b.EdwSourceSystem AND a.PolicySource = 'GENIUS' AND b.EdwMeasureSource = 'PLCY_STAT_NAME' AND b.MeasureType = 'Declined' AND a.PolicyStatus = b.EdwClassification
WHERE   a.Expiry = 1
   --
UPDATE  #tmpRetention
SET     Declined = 1
FROM    #tmpRetention a -- mapping table (Reason) defn for Dragon
        INNER JOIN map.EdwSubmissionMeasure b ON a.PolicySource = b.EdwSourceSystem AND a.PolicySource = 'DRAGON' AND b.EdwMeasureSource = 'REASON_NAME' AND b.MeasureType = 'Declined' AND a.Reason = b.EdwClassification
WHERE   a.Expiry = 1
   --
UPDATE  #tmpRetention
SET     Declined = 1
FROM    #tmpRetention a -- mapping table (Status) defn for Dragon
        INNER JOIN map.EdwSubmissionMeasure b ON a.PolicySource = b.EdwSourceSystem AND a.PolicySource = 'DRAGON' AND b.EdwMeasureSource = 'PLCY_STAT_NAME' AND b.MeasureType = 'Declined' AND a.PolicyStatus = b.EdwClassification
WHERE   a.Expiry = 1
   --
   --

   -- flag lost policies
UPDATE  #tmpRetention
SET     Lost = 1
FROM    #tmpRetention a -- mapping table (Status) defn for Genius
        INNER JOIN map.EdwSubmissionMeasure b ON a.PolicySource = b.EdwSourceSystem AND a.PolicySource = 'GENIUS' AND b.EdwMeasureSource = 'PLCY_STAT_NAME' AND b.MeasureType = 'Lost' AND a.PolicyStatus = b.EdwClassification
WHERE   a.Expiry = 1
   --
UPDATE  #tmpRetention
SET     Lost = 1
FROM    #tmpRetention a -- mapping table (Status) defn for Dragon
        INNER JOIN map.EdwSubmissionMeasure b ON a.PolicySource = b.EdwSourceSystem AND a.PolicySource = 'DRAGON' AND b.EdwMeasureSource = 'PLCY_STAT_NAME' AND b.MeasureType IN (
                                                 'Lost' , 'NonRenewal' ) AND a.PolicyStatus = b.EdwClassification
WHERE   a.Expiry = 1
   --
UPDATE  #tmpRetention
SET     Lost = 1
FROM    #tmpRetention a -- mapping table (Reason) defn for Dragon
        INNER JOIN map.EdwSubmissionMeasure b ON a.PolicySource = b.EdwSourceSystem AND a.PolicySource = 'DRAGON' AND b.EdwMeasureSource = 'REASON_NAME' AND b.MeasureType IN (
                                                 'Lost' , 'NonRenewal' ) AND a.Reason = b.EdwClassification
WHERE   a.Expiry = 1


   -- Adjust branch values for related policies to that of the final policy


UPDATE  #tmpRetention
SET     Office = upd.Office
FROM    #tmpRetention r
        INNER JOIN -- list of Policy roots with latest expiry date
        ( SELECT    *
          FROM      ( SELECT    SUBSTRING(r1.PolicyNumber , 1 ,
                                          ( CHARINDEX('/' , r1.PolicyNumber) - 1 )) AS PolRoot
                              , MAX(r1.ExpiryDate) AS MaxExpiryDate
                      FROM      #tmpRetention r1
                      WHERE     CHARINDEX('/' , r1.PolicyNumber) > 1 AND r1.Expiry = 1
                      GROUP BY  SUBSTRING(r1.PolicyNumber , 1 ,
                                          ( CHARINDEX('/' , r1.PolicyNumber) - 1 ))
                    ) ex -- list of policy numbers and associated office, expiry date
                    INNER JOIN ( SELECT r2.PolicyNumber
                                      , MAX(r2.Office) AS Office
                                      , MAX(r2.ExpiryDate) AS ExpiryDate
                                 FROM   #tmpRetention r2
                                 WHERE  CHARINDEX('/' , r2.PolicyNumber) > 1 AND r2.Expiry = 1
                                 GROUP BY r2.PolicyNumber
                               ) ofc ON SUBSTRING(ofc.PolicyNumber , 1 ,
                                                  ( CHARINDEX('/' ,
                                                              ofc.PolicyNumber) - 1 )) = ex.PolRoot AND ex.MaxExpiryDate = ofc.ExpiryDate
        ) upd ON SUBSTRING(r.PolicyNumber , 1 ,
                           ( CHARINDEX('/' , r.PolicyNumber) - 1 )) = upd.PolRoot

   -- update the office to that of the associated policy with latest expiry date, if different
WHERE   CHARINDEX('/' , r.PolicyNumber) > 1 AND r.Office <> upd.Office



-- Create missing Dimension members (not created via the GL staging load)
INSERT  dbo.StageDimension
        ( Period
        , Date
        , Segment
        , Region
        , Office
        , BusinessType
        , LineOfBusiness
        )
   --
        SELECT DISTINCT
                rt.Period
              , SUBSTRING(rt.Period , 1 , 4) + '-' + SUBSTRING(rt.Period , 6 ,
                                                              2) + '-01'
              , rt.Segment
              , rt.Region
              , rt.Office
              , rt.BusinessType
              , rt.LineOfBusiness
        FROM    #tmpRetention rt -- missing dimensions flag in the outer join
                LEFT OUTER JOIN dbo.StageDimension dim ON
															rt.Period = dim.Period
															AND rt.Segment = dim.Segment
															AND rt.Region = dim.Region
															AND rt.Office = dim.Office
															AND rt.BusinessType = dim.BusinessType
															AND rt.LineOfBusiness = dim.LineOfBusiness
        WHERE   dim.Segment IS NULL AND rt.Period <= ( SELECT ParameterValue
                                                       FROM   admin.BuildParameters
                                                       WHERE  ParameterName = 'CurrentPeriod'
                                                     )




-- Determine Dimension IDs and store data into dbo.StageRetention stating table



INSERT  dbo.StageRetention
   --
        SELECT  dim.DimensionID
              , rt.PolicyNumber
              , rt.Inception
              , rt.Expiry
              , rt.Policy
              , rt.NewPolicy
              , rt.RenewalPolicy
              , rt.RenewedExpiry
              , rt.Lost
              , rt.Declined
              , rt.Renewable
              , rt.Limit_Base
              , rt.Limit_USD
              , rt.PremiumITD
              , rt.PremiumAnnual
              , rt.Policy_Record_Type
              , rt.PolicyStatus
              , rt.Reason
              , rt.SubLineOfBusiness
              , rt.Broker_Production_Region
              , rt.Broker_Group
              , rt.Renewal_Business
              , rt.Assured_NAIC_Industry
              , rt.State
              , rt.InceptionDate
              , rt.ExpiryDate
              , rt.AssumedDirect
              , rt.Product_Group
              , rt.Product_Department_Name
              , rt.SectionName
              , rt.PolicyCoverage
              , rt.Broker
              , rt.Assured_Legal_Name
              , rt.AssuredDBNumber
              , rt.AssuredCountry
              , rt.AssuredState
              , rt.Underwriter
              , rt.Reassured
              , rt.Program
              , rt.PolicySource
              , rt.PremiumCurrentFX
              , rt.BrokerState
              , rt.BrokerCity
              , rt.BrokerCounty
              , rt.PrimaryExcess
              , rt.BrokerCode
        FROM    #tmpRetention rt -- join to common dimension table and get ID
                INNER JOIN dbo.StageDimension dim
												ON rt.Period = dim.Period
												AND rt.Segment = dim.Segment
												AND rt.Region = dim.Region
												AND rt.Office = dim.Office
												AND rt.BusinessType = dim.BusinessType
												AND rt.LineOfBusiness = dim.LineOfBusiness




-- Clean up double counted policies (outgoing Genius side)
   -- incepting policies (A/N) virtually match, pick one (i.e. the A)
SELECT  PolicyNumber = SUBSTRING(aa.PolicyNumber , 1 ,
                                 LEN(aa.PolicyNumber) - 1)
      , updPolicyNumber = aa.PolicyNumber
      , delPolicyNumber = bb.PolicyNumber
      , CASE WHEN aa.Limit_USD > bb.Limit_USD THEN aa.Limit_USD
             ELSE bb.Limit_USD
        END AS Limit_USD
      , CASE WHEN aa.Limit_Base > bb.Limit_Base THEN aa.Limit_Base
             ELSE bb.Limit_Base
        END AS Limit_Base
      , ( aa.PremiumITD + bb.PremiumITD ) AS PremiumITD
      , ( aa.PremiumAnnual + bb.PremiumAnnual ) AS PremiumAnnual
      , ( aa.PremiumCurrentFX + bb.PremiumCurrentFX ) AS PremiumCurrentFX

      , Inception = aa.Inception
INTO    #tmpRetentionGroup
FROM    ( SELECT    a.PolicyNumber
                  , a.Limit_USD
                  , a.Limit_Base
                  , a.PremiumITD
                  , a.PremiumAnnual
                  , a.PremiumCurrentFX
                  , a.Inception
                  , a.NewPolicy
          FROM      dbo.StageRetention a
          WHERE     a.PolicyNumber LIKE '%A' AND a.Inception = 1 AND a.Policy = 1
        ) aa
        INNER JOIN ( SELECT a.PolicyNumber
                          , a.Limit_USD
                          , a.Limit_Base
                          , a.PremiumITD
                          , a.PremiumAnnual
                          , a.PremiumCurrentFX
                          , a.Inception
                          , a.NewPolicy
                     FROM   dbo.StageRetention a
                     WHERE  a.PolicyNumber LIKE '%N' AND a.Inception = 1 AND a.Policy = 1
                   ) bb ON SUBSTRING(aa.PolicyNumber , 1 ,
                                     LEN(aa.PolicyNumber) - 1) = SUBSTRING(bb.PolicyNumber ,
                                                              1 ,
                                                              LEN(bb.PolicyNumber) - 1)
WHERE   aa.NewPolicy = bb.NewPolicy
   ----------
   ----------
   -- incepting policies (A/N) differ on renewal flag
   -- as per RH, 002/003 pick the renewals, 001 pick the new business
INSERT  #tmpRetentionGroup
        SELECT  PolicyNumber = SUBSTRING(aa.PolicyNumber , 1 ,
                                         LEN(aa.PolicyNumber) - 1)
              , updPolicyNumber = CASE WHEN aa.NewPolicy = 0
                                       THEN aa.PolicyNumber
                                       ELSE bb.PolicyNumber
                                  END
              , delPolicyNumber = CASE WHEN aa.NewPolicy = 1
                                       THEN aa.PolicyNumber
                                       ELSE bb.PolicyNumber
                                  END
              , CASE WHEN aa.Limit_USD > bb.Limit_USD THEN aa.Limit_USD
                     ELSE bb.Limit_USD
                END AS Limit_USD
              , CASE WHEN aa.Limit_Base > bb.Limit_Base THEN aa.Limit_Base
                     ELSE bb.Limit_Base
                END AS Limit_Base
              , ( aa.PremiumITD + bb.PremiumITD ) AS PremiumITD
              , ( aa.PremiumAnnual + bb.PremiumAnnual ) AS PremiumAnnual
              , ( aa.PremiumCurrentFX + bb.PremiumCurrentFX ) AS PremiumCurrentFX
              , Inception = aa.Inception
        FROM    ( SELECT    a.PolicyNumber
                          , a.NewPolicy
                          , a.Limit_USD
                          , a.Limit_Base
                          , a.PremiumITD
                          , a.PremiumAnnual
                          , a.PremiumCurrentFX
                          , a.Inception
                  FROM      dbo.StageRetention a
                  WHERE     a.PolicyNumber LIKE '%A' AND a.Inception = 1 AND a.Policy = 1
                ) aa
                INNER JOIN ( SELECT a.PolicyNumber
                                  , a.NewPolicy
                                  , a.Limit_USD
                                  , a.Limit_Base
                                  , a.PremiumITD
                                  , a.PremiumAnnual
                                  , a.PremiumCurrentFX
                                  , a.Inception
                             FROM   dbo.StageRetention a
                             WHERE  a.PolicyNumber LIKE '%N' AND a.Inception = 1 AND a.Policy = 1
                           ) bb ON SUBSTRING(aa.PolicyNumber , 1 ,
                                             LEN(aa.PolicyNumber) - 1) = SUBSTRING(bb.PolicyNumber ,
                                                              1 ,
                                                              LEN(bb.PolicyNumber) - 1)
        WHERE   aa.NewPolicy <> bb.NewPolicy
   ----------
   ----------
   -- expiring policies (A/N) virtually match, pick one (i.e. the A)
INSERT  #tmpRetentionGroup
        SELECT  PolicyNumber = SUBSTRING(aa.PolicyNumber , 1 ,
                                         LEN(aa.PolicyNumber) - 1)
              , updPolicyNumber = aa.PolicyNumber
              , delPolicyNumber = bb.PolicyNumber
              , CASE WHEN aa.Limit_USD > bb.Limit_USD THEN aa.Limit_USD
                     ELSE bb.Limit_USD
                END AS Limit_USD
              , CASE WHEN aa.Limit_Base > bb.Limit_Base THEN aa.Limit_Base
                     ELSE bb.Limit_Base
                END AS Limit_Base
              , ( aa.PremiumITD + bb.PremiumITD ) AS PremiumITD
              , ( aa.PremiumAnnual + bb.PremiumAnnual ) AS PremiumAnnual
              , ( aa.PremiumCurrentFX + bb.PremiumCurrentFX ) AS PremiumCurrentFX
              , Inception = aa.Inception
        FROM    ( SELECT    a.PolicyNumber
                          , a.Limit_Base
                          , a.Limit_USD
                          , a.PremiumITD
                          , a.PremiumAnnual
                          , a.PremiumCurrentFX
                          , a.Inception
                          , a.RenewedExpiry
                  FROM      dbo.StageRetention a
                  WHERE     a.PolicyNumber LIKE '%A' AND a.Expiry = 1
                ) aa
                INNER JOIN ( SELECT a.PolicyNumber
                                  , a.Limit_Base
                                  , a.Limit_USD
                                  , a.PremiumITD
                                  , a.PremiumAnnual
                                  , a.PremiumCurrentFX
                                  , a.Inception
                                  , a.RenewedExpiry
                             FROM   dbo.StageRetention a
                             WHERE  a.PolicyNumber LIKE '%N' AND a.Expiry = 1
                           ) bb ON SUBSTRING(aa.PolicyNumber , 1 ,
                                             LEN(aa.PolicyNumber) - 1) = SUBSTRING(bb.PolicyNumber ,
                                                              1 ,
                                                              LEN(bb.PolicyNumber) - 1)
        WHERE   aa.RenewedExpiry = bb.RenewedExpiry
   ----------
   ----------
   -- expiring policies (A/N) differ on policy (renewal) status
   -- as per RH, pick the renewed policy
INSERT  #tmpRetentionGroup
        SELECT  PolicyNumber = SUBSTRING(aa.PolicyNumber , 1 ,
                                         LEN(aa.PolicyNumber) - 1)
              , updPolicyNumber = CASE WHEN aa.RenewedExpiry = 1
                                       THEN aa.PolicyNumber
                                       ELSE bb.PolicyNumber
                                  END
              , delPolicyNumber = CASE WHEN aa.RenewedExpiry = 0
                                       THEN aa.PolicyNumber
                                       ELSE bb.PolicyNumber
                                  END
              , CASE WHEN aa.Limit_USD > bb.Limit_USD THEN aa.Limit_USD
                     ELSE bb.Limit_USD
                END AS Limit_USD
              , CASE WHEN aa.Limit_Base > bb.Limit_Base THEN aa.Limit_Base
                     ELSE bb.Limit_Base
                END AS Limit_Base
              , ( aa.PremiumITD + bb.PremiumITD ) AS PremiumITD
              , ( aa.PremiumAnnual + bb.PremiumAnnual ) AS PremiumAnnual
              , ( aa.PremiumCurrentFX + bb.PremiumCurrentFX ) AS PremiumCurrentFX
              , Inception = aa.Inception
        FROM    ( SELECT    a.PolicyNumber
                          , a.Limit_Base
                          , a.Limit_USD
                          , a.PremiumITD
                          , a.PremiumAnnual
                          , a.PremiumCurrentFX
                          , a.Inception
                          , a.RenewedExpiry
                  FROM      dbo.StageRetention a
                  WHERE     a.PolicyNumber LIKE '%A' AND a.Expiry = 1
                ) aa
                INNER JOIN ( SELECT a.PolicyNumber
                                  , a.Limit_Base
                                  , a.Limit_USD
                                  , a.PremiumITD
                                  , a.PremiumAnnual
                                  , a.PremiumCurrentFX
                                  , a.Inception
                                  , a.RenewedExpiry
                             FROM   dbo.StageRetention a
                             WHERE  a.PolicyNumber LIKE '%N' AND a.Expiry = 1
                           ) bb ON SUBSTRING(aa.PolicyNumber , 1 ,
                                             LEN(aa.PolicyNumber) - 1) = SUBSTRING(bb.PolicyNumber ,
                                                              1 ,
                                                              LEN(bb.PolicyNumber) - 1)
        WHERE   aa.RenewedExpiry <> bb.RenewedExpiry


   -- update the staging table... collapse two policies into one
UPDATE  dbo.StageRetention
SET     Limit_Base = b.Limit_Base
      , Limit_USD = b.Limit_USD
      , PremiumITD = b.PremiumITD
      , PremiumAnnual = b.PremiumAnnual
      , PremiumCurrentFX = b.PremiumCurrentFX
FROM    dbo.StageRetention a
        INNER JOIN #tmpRetentionGroup b ON a.PolicyNumber = b.updPolicyNumber AND a.Inception = b.Inception
   --
DELETE  dbo.StageRetention
FROM    dbo.StageRetention a
        INNER JOIN #tmpRetentionGroup b ON a.PolicyNumber = b.delPolicyNumber AND a.Inception = b.Inception

   -- Clean up double counted policies (incoming Dragon side)

   ---
   -- Inception Side
   ---

SELECT  PolicyNumber = SUBSTRING(PolicyNumber , 1 , 9)
      , InceptionDate
      , Inception
      , updPolicyNumber = MIN(PolicyNumber)
      , Limit_USD = MAX(Limit_USD)
      , Limit_Base = MAX(Limit_Base)
      , PremiumITD = SUM(PremiumITD)
      , PremiumAnnual = SUM(PremiumAnnual)
      , PremiumCurrentFX = SUM(PremiumCurrentFX)
      , 0 AS RenewedExpiry
INTO    #tmpDragonGroup
FROM    StageRetention
WHERE   Inception = 1 AND Policy = 1 AND PolicySource = 'DRAGON'
GROUP BY SUBSTRING(PolicyNumber , 1 , 9)
      , InceptionDate
      , Inception
HAVING  COUNT(*) > 1

   ---
   -- Expiry Side
   ---
INSERT  #tmpDragonGroup
        SELECT  PolicyNumber = SUBSTRING(PolicyNumber , 1 , 9)
              , InceptionDate
              , Inception
              , updPolicyNumber = MIN(PolicyNumber)
              , Limit_USD = MAX(Limit_USD)
              , Limit_Base = MAX(Limit_Base)
              , PremiumITD = SUM(PremiumITD)
              , PremiumAnnual = SUM(PremiumAnnual)
              , PremiumCurrentFX = SUM(PremiumCurrentFX)
              , MAX(RenewedExpiry) AS RenewedExpiry
        FROM    StageRetention
        WHERE   Expiry = 1 AND PolicySource = 'DRAGON'
        GROUP BY SUBSTRING(PolicyNumber , 1 , 9)
              , InceptionDate
              , Inception
        HAVING  COUNT(*) > 1
   --
   --
   -- update the staging table... collapse two policies into one (inception side)
UPDATE  StageRetention
SET     Limit_USD = b.Limit_USD
      , Limit_Base = b.Limit_Base
      , PremiumITD = b.PremiumITD
      , PremiumAnnual = b.PremiumAnnual
      , PremiumCurrentFX = b.PremiumCurrentFX
FROM    dbo.StageRetention a
        INNER JOIN #tmpDragonGroup b ON SUBSTRING(a.PolicyNumber , 1 , 9) = b.PolicyNumber AND a.InceptionDate = b.InceptionDate AND a.Inception = b.Inception
WHERE   a.Inception = 1 AND a.Policy = 1 AND a.PolicyNumber = b.updPolicyNumber
   --
   --
DELETE  StageRetention
FROM    dbo.StageRetention a
        INNER JOIN #tmpDragonGroup b ON SUBSTRING(a.PolicyNumber , 1 , 9) = b.PolicyNumber AND a.InceptionDate = b.InceptionDate AND a.Inception = b.Inception
WHERE   a.Inception = 1 AND a.Policy = 1 AND a.PolicyNumber != b.updPolicyNumber

   --
   --
   -- update the staging table... collapse two policies into one (expiry side)
UPDATE  StageRetention
SET     Limit_USD = b.Limit_USD
      , Limit_Base = b.Limit_Base
      , PremiumITD = b.PremiumITD
      , PremiumAnnual = b.PremiumAnnual
      , PremiumCurrentFX = b.PremiumCurrentFX
      , RenewedExpiry = b.RenewedExpiry
FROM    dbo.StageRetention a
        INNER JOIN #tmpDragonGroup b ON SUBSTRING(a.PolicyNumber , 1 , 9) = b.PolicyNumber AND a.InceptionDate = b.InceptionDate AND a.Inception = b.Inception
WHERE   a.Expiry = 1 AND a.PolicyNumber = b.updPolicyNumber
   --
   --
DELETE  StageRetention
FROM    dbo.StageRetention a
        INNER JOIN #tmpDragonGroup b ON SUBSTRING(a.PolicyNumber , 1 , 9) = b.PolicyNumber AND a.InceptionDate = b.InceptionDate AND a.Inception = b.Inception
WHERE   a.Expiry = 1 AND a.PolicyNumber <> b.updPolicyNumber




		/*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)

		SELECT @vdt_data_datetime = @vdt_process_start_datetime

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


