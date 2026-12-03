-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_Policy_Stage



CREATE PROCEDURE [dbo].[usp_Dashboard_Load_Policy_Stage] (@Verbose CHAR = NULL)
AS  

	/**********************************************************************************************************
	**     Name:    usp_Dashboard_Load_Policy_Stage
	**     Desc:    Loads alls data needed for the dashboard from EDW
	**     Tables:  
	**
	** 		dbo.StagePolicy
	** 			The stage table for Policy
	**
	**		admin.DataImportAccountCodes
	**			Contains all of the measures and business logic needed for the dashboard
	**	usp_Dashboard_Load_Policy_Stage 1
	**
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     09/24/2009    Jeff Devine          Initial Version
	**     10/23/2009    Jeff Devine          Combined Allocation Code	
	**     10/15/2010    Brent Dej            New measures & dimensions for Premium Stats pages
	**     11/10/2010    Brent Dej            Implement configurable starting cutoff
	**     01/28/2011    Brent Dej            Fix GL Only transactions
	**     02/08/2011    Brent Dej            Implement OpenBox assumed data
	**     03/08/2011    Brent Dej            Add new dimension members to adjustments table
	**     03/09/2011    Brent Dej            Add commission for TIRS & OpenBox; Change contract size calc 
	**     03/15/2011    Brent Dej            Populate new dimension member for current period onwards
	**                                        Fix for Europe E&O (EDW_PREPROD.dbo.LOOKUP_POLICY_EO_HISTORICAL)
	**     03/16/2011    Brent Dej            Manually exclude pre-acquisition Farmington data
	**     04/07/2011    Brent Dej            Manually exclude pre-acquisition Farmington data (amend)
	**     02/10/2012    Brent Dej            Fix inception/expiry dates for TIRS/OB policies
	**     03/19/12      rmm                  added index and stat creation for performance tuning
        **     10/08/2012    Brent Dej            Change policy source for OpenBox assumed data (OpenBox-->OPENBOX)
	**     07/01/2013    Tom Quin             Revised joins and logic for dash_Final_OB due to change in data types
        **     08/19/2013    Brent Dej            Incorporate new business types for AWW
        **     10/28/2013    Brent Dej            Add assured country/state to CINA adjustments
        **     10/29/2013    Brent Dej            Split casualty and specialty into separate buckets
        **     01/06/2014    Brent Dej            Remove join to State lookup table
        **     03/10/2014    Brent Dej            Split endorsements out from new/renewal as adjustments
        **     06/16/2014    Brent Dej            Fix issue with prop/cas/spclty indicator on man adjs
	**     09/05/2014    Gray Eastaugh        Added remap override for INCAS tirs contracts 2014+
        **     11/19/2014    Brent Dej            Bermuda segment reorg
        **     01/22/2015    Brent Dej            Exclude HCML from JoinIssues processing
        **     01/23/2015    Brent Dej            Remove JoinIssues processing altogether
        **     02/03/2015    Brent Dej            Update Farmington exclusion logic for Segement reorg
	**     02/05/2016    Gray Eastaugh        Added remap override for SPRI tirs contracts 2016+
        **     12/24/2015    Brent Dej            Changes to business type as part of SUN 6 implementation
        **     04/04/2016    Brent Dej            Replace EDW mappings with SUN6 mappings
        **     07/18/2016    Brent Dej            Add YOA (L10)
	**     11/02/2016    Gray Eastaugh        Added logic to the EP_GP policy import to include rows with commission amounts where premium is $0
	**						this was required to correct issues with commission amounts not being included in some cases.
        **     11/02/2016    Brent Dej            Change YOA default from All to Not Coded
        **     11/24/2016    Brent Dej            Add original currency code
        **     03/08/2017    Brent Dej            Populate new dimensions: Assured City, Broker City, Exposure Country
        **     05/26/2017    Brent Dej            Populate new dimension: Broker County
        **     06/30/2017    Brent Dej            Changes for Premium System data
        **     10/23/2017    Brent Dej            Populate new dimension: Policy Admitted Flag
        **     11/28/2017    Brent Dej            Changes for WebSure data
        **     03/01/2018    Brent Dej            Add Primary/Excess flag
        **     01/30/2019    Brent Dej            Add Broker Code
        **     04/02/2019    Brent Dej            Filter out WebSure quotes flagged as Policy, and duplicate policies
        **     05/28/2019    Brent Dej            Add Acquisition Cost measure
        **     06/19/2019    Brent Dej            Add Acquisition Cost to manual policy adjustments
        **     2020-05-19    Gray Eastaugh	     Remove dependency on temp tables as the tempDB log fills and crashes the dashboard load
	**     2020-06-20    Gray Eastaugh        Filter out the FSL transactions from Genius load from EP_GP
        **     2020-11-27    Brent Dej            Filter out Fairfax WorldWide transactions
        **     2021-06-02    Brent Dej            Optimize select from TBL_EP_GP; Contract Size calculation to use ITD GWP
        **     2021-06-10    Brent Dej            Remove filter from ATT_PLCY_EDW on non-NULL ICP
	**     08/26/2021    Brent Dej            Decouple from etl.dbo.DAY
        **     2021-09-10    Brent Dej            Reference new EDW2 version of ATT_BRKR(_EDW) from stage.brokers
        **     2021-10-22    Brent Dej            Scrub bad assured city data for FIRSTGEN and PREMIUM sources
        **     2021-11-02    Brent Dej            Add columnstore index table to improve performance
        **     2021-11-03    Brent Dej            Scrub bad assured names arising from PREMIUM source
        **     2021-11-16    Brent Dej            Source data from RDSU rather than TBL_EP_GP
        **     2025-02-14    Brent Dej            Use accounting period rather than adjusted accounting period for RDSU transactions
	**********************************************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
   
      -- BJD: Use DATETIME starting cutoff, rather than 2025M02 format 
      DECLARE @StartPeriod DATETIME, @StartPeriodFmt CHAR(7)
      SELECT @StartPeriod = CONVERT(DATETIME, ParameterValue+'-01-01'), @StartPeriodFmt = ParameterValue+'001' 
         FROM Dashboard.admin.BuildParameters
         WHERE ParameterName = 'BuildStart'


	/*
	* 
	* Step 1 - Clear out the staging tables
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT 'Truncating table dbo.StagePolicy'
		END
	
	TRUNCATE TABLE Dashboard.dbo.StagePolicy

         IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID('dbo.StagePolicyTmp')  AND type IN ( 'U' ))
         BEGIN
            DROP Table dbo.StagePolicyTmp
         END;
 

        CREATE TABLE #Dash_columnstore_helper (id int NOT NULL, INDEX c CLUSTERED COLUMNSTORE);


	/*
	* 
	* Step 3 - Load all Genius/Darwin Policy Data from the last 5 years
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Load Genius/Darwin Policy Details into #PolicyDetail'
		END

      SELECT  IDENTITY(INT,1,1) AS PolicyDetailID,
              CAST( SUBSTRING(CONVERT(VARCHAR, rsu.accounting_period_date, 112),1,4)+'0'
		   +SUBSTRING(CONVERT(VARCHAR, rsu.accounting_period_date, 112),5,2) AS VARCHAR(10)) as Period, -- BJD: 20250214 Use Accounting Period, Not Adjusted Accounting Period
              CAST(ISNULL(seg.Segment, 'Not Coded') as VARCHAR(25)) AS Segment,
              CAST(ISNULL(branch.Region, 'Not Coded') as VARCHAR(25)) as Region,
              CAST(ISNULL(branch.Branch, 'Not Coded') as VARCHAR(25)) AS Office,
              CAST(ISNULL(seg.BusinessType, 'Not Coded') as VARCHAR(50)) AS BusinessType,
              CAST(ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') AS VARCHAR(50)) as LineOfBusiness,
              CAST(ISNULL(pol.RISK_LOC_ST_CD, 'Not Coded') AS VARCHAR(50)) AS State,
              CAST(CONVERT(decimal(20, 2), SUM(rsu.PREMIUMUSD)) AS DECIMAL(20,2)) as PremiumByPolicy,
              CAST(CONVERT(decimal(38,2), 0) AS DECIMAL(38,2)) as PremiumITD,
              CAST(CONVERT(decimal(38,2), 0) AS DECIMAL(38,2)) AS ContractSize,
              CAST(CONVERT(decimal(38,18),0) AS DECIMAL(38,18)) AS Allocation,
        SUM(rsu.COMMISSIONUSD + rsu.BROKERAGEUSD)*-1.00 as Commission, 
        CAST(CONVERT(int,0) AS INT) AS NewDistributor,
              CAST(pol.PLCY_NBR AS VARCHAR(50)) AS PolicyNumber,
              CAST(pol.INCEPT__1 AS DATETIME) AS InceptionDate,
              CAST(pol.EXP__1  AS DATETIME) AS ExpiryDate,
              CAST(pol.PLCY_STAT_NAME AS VARCHAR(50))  as PolicyStatus,
              CAST(pol.ASSMD_DIRECT_NAME AS VARCHAR(20)) as AssumedDirect,
              CAST('Not Coded' AS VARCHAR(25)) NewBusinessType, 
              CAST(CASE WHEN mLOB.transaction_lob_name = 'Uncoded' THEN 'Not Coded' ELSE SUBSTRING(mLOB.transaction_lob_name,1,50) END AS VARCHAR(50)) as SubLineOfBusiness,
              CAST(pol.PLCY_PROD_GRP_NAME AS VARCHAR(50)) as ProductGroup,
              CAST(rsu.TXN_PROD_DEPT_NM AS VARCHAR(50)) AS ProductDepartment,
              CAST(LEFT(mlob.TRANSACTION_LOB_NAME,50) AS VARCHAR(50)) as SectionName,
              CAST(pol.PLCY_COV_TYPE_NAME  AS VARCHAR(50)) AS PolicyCoverage,
              CAST(REPLACE(SUBSTRING(ISNULL(pol.BRKRGRP_NAME, 'Not Coded'), 1, 75),'Not classified at this level','Not Coded')  AS VARCHAR(75)) AS BrokerGroup,
              CAST('' as VARCHAR(100)) AS Broker,
              CAST(CONVERT(varchar(100),MAssrd.TRANSACTION_ASSURED_NAME) as VARCHAR(100)) AS Assured,
              CAST(AssrdDet.ASSRD_D_AND_B  AS VARCHAR(30)) AS AssuredDBNumber,
              CAST(AssrdDet.ASSRD_CTRY  AS VARCHAR(50)) AS AssuredCountry,
              CAST(ISNULL(AssrdDet.ASSRD_ST, 'Not Coded')  AS VARCHAR(50)) as AssuredState,
              CAST(pol.UW_NAME AS VARCHAR(50)) AS Underwriter,
              CAST(pol.REASSRD_NAME AS VARCHAR(50)) as Reassured,
              CAST(ISNULL(code.Program, 'Not Coded')  AS VARCHAR(100)) AS Program,
              CAST('Not Coded'  AS VARCHAR(30)) AS Renewal,
              CAST(pol.policy_source AS VARCHAR(15)) AS PolicySource,
              CAST(''  AS VARCHAR(125)) AS Industry,
        CAST(SUBSTRING(REPLACE(ISNULL(brkr.BROKER_ZONE, 'Not Coded'),'Uncoded', 'Not Coded'),1,50) AS VARCHAR(50)) AS BrokerRegion,
        CAST('' AS VARCHAR(15)) as BrokerState,
        CAST('Not Coded'  AS VARCHAR(25)) AS PropertyCasualty,
        CAST(rsu.L02  AS VARCHAR(3)) AS L02,
              CAST(rsu.L03 AS VARCHAR(7)) AS L03,
              CAST(rsu.L06  AS VARCHAR(4)) AS L06,
        CAST(CASE WHEN rsu.MBU = 'LYC' THEN IsNull(pol.UW__1,'Not Coded') ELSE 'Not Coded' END  AS VARCHAR(15)) AS YearOfAccount,
        CAST(OrigCur.ORIG_CURR_CD  AS VARCHAR(10)) AS OriginalCurrencyCode,
        CAST(''  AS VARCHAR(50)) AS BrokerCity,
        CAST(''  AS VARCHAR(50)) AS AssuredCity,
        CAST(SUBSTRING(REPLACE(ISNULL(pol.RISK_LOC_CTRY_NAME, 'Not Coded'),'Uncoded', 'Not Coded'),1,50)  AS VARCHAR(50)) AS ExposureCountry,
        CAST(''  AS VARCHAR(100)) AS BrokerCounty,
        CAST(''  AS VARCHAR(10)) AS AdmittedFlag,
        CAST(''  AS VARCHAR(100)) AS PrimaryExcess,
        CAST(CASE brkr.BRKR_CD  WHEN 'NOOID' THEN 'Not Coded' ELSE SUBSTRING(brkr.BRKR_CD ,1,30) END AS VARCHAR(30)) as BrokerCode,
        CAST(CONVERT(decimal(20, 2), SUM(rsu.ACQUISITION_COST_USD)) AS DECIMAL(20,2)) as AcquisitionCost
INTO
		Dashboard.dbo.StagePolicyTmp

       FROM EDW_PREPROD.WHSusr.RS_DIRECT_UNDERWRITING rsu
              INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
                     ON rsu.DIRECT_MSTR_PLCY_OID=pol.BE_ID
              LEFT JOIN   EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW Mlob  
                     ON rsu.TRANSACTION_LOB_OID=mlob.BE_ID
              LEFT JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_BROKER_EDW brk  
                     ON rsu.TRANSACTION_BROKER_OID=brk.BE_ID
              LEFT JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW MAssrd  
                     ON rsu.TRANSACTION_ASSURED_OID=MAssrd.BE_ID
              LEFT JOIN EDW_PREPROD.dbo.ATT_ASSRD_EDW AssrdDet  
                     ON MAssrd.TRANSACTION_ASSURED_CODE=AssrdDet.ASSRD_CD
              LEFT JOIN EDW_PREPROD.dbo.MAP_REVENUE_CODE_EDW Rev   
                     ON rsu.REV_CD_OID=Rev.BE_ID
              LEFT JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY OrigCur   
                     ON rsu.ORIG_ORIG_CURR_OID=OrigCur.BE_ID
              LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_AdjAcc
                     ON rsu.ADJ_ACCT_PERIOD_MONTH__OI=MT_AdjAcc.BE_ID
              LEFT JOIN Dashboard.map.SunSegmentBusType seg
                     on rsu.L02 = seg.GLSegment COLLATE DATABASE_DEFAULT
              LEFT JOIN Dashboard.map.SunBranch branch
                     on rsu.L06 = branch.GLBranch COLLATE DATABASE_DEFAULT
              LEFT JOIN Dashboard.map.SunLineOfBusiness lob
                     on rsu.L03 = lob.SunLineOfBusiness COLLATE DATABASE_DEFAULT
              LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
                     ON rsu.L02 = lo.Segment COLLATE DATABASE_DEFAULT
                          AND rsu.L03 = lo.LineOfBusiness COLLATE DATABASE_DEFAULT
              LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRKR_edw brkr 
                        ON brk.TRANSACTION_BROKER_CODE= brkr.BRKR_CD 
              LEFT JOIN (
                     SELECT 
                           code.PLCY_NBR,
                           CASE PLCY_RENEW_OF WHEN 'NewPolicy' THEN 'New' ELSE 'Renewal' END as Renewal,
                           LEFT(ISNULL(PGM_PROGRAM_MANAGER, ISNULL(DR_SUBPROGRAM,'Not Coded')),100) as Program
                     FROM 
                           EDW_PREPROD.dbo.ATT_PLCY_EDW code
                     INNER JOIN (
                           SELECT MAX(LAST_UPDT_DT) as MaxDt,PLCY_NBR FROM EDW_PREPROD.dbo.ATT_PLCY_EDW  GROUP BY PLCY_NBR
                     ) sub
                           on sub.PLCY_NBR = code.PLCY_NBR
                           AND sub.MaxDt = code.LAST_UPDT_DT
                     WHERE
                           code.PLCY_NBR NOT LIKE '%Not classified%'
                     GROUP BY code.PLCY_NBR,PLCY_RENEW_OF,PGM_PROGRAM_MANAGER,DR_SUBPROGRAM
              ) code
                     on code.PLCY_NBR = pol.plcy_nbr
          LEFT JOIN #Dash_columnstore_helper ON 1 = 0
       WHERE
              rsu.accounting_period_date >= @StartPeriod 
              AND rev.REV_CD_CD<>'FSL'
	      AND ((rsu.COMMISSIONUSD + rsu.BROKERAGEUSD) <> 0 OR rsu.PREMIUMUSD <> 0 ) -- Originally changed 11/2/2016 to include non-zero Commission rows where Premium was $0
       GROUP BY
              rsu.accounting_period_date,
              CAST(ISNULL(seg.Segment, 'Not Coded') as VARCHAR(25)),
              CAST(ISNULL(branch.Region, 'Not Coded') as VARCHAR(25)),
              CAST(ISNULL(branch.Branch, 'Not Coded') as VARCHAR(25)),
              CAST(ISNULL(seg.BusinessType, 'Not Coded') as VARCHAR(50)),
              CAST(ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') AS VARCHAR(50)) ,
              CAST(ISNULL(pol.RISK_LOC_ST_CD, 'Not Coded') AS VARCHAR(50)) ,
              CAST(pol.PLCY_NBR AS VARCHAR(50)) ,
              CAST(pol.INCEPT__1 AS DATETIME) ,
              CAST(pol.EXP__1  AS DATETIME),
              CAST(pol.PLCY_STAT_NAME AS VARCHAR(50)),
              CAST(pol.ASSMD_DIRECT_NAME AS VARCHAR(20)),
              CAST(CASE WHEN mLOB.transaction_lob_name = 'Uncoded' THEN 'Not Coded' ELSE SUBSTRING(mLOB.transaction_lob_name,1,50) END AS VARCHAR(50)) ,
              CAST(pol.PLCY_PROD_GRP_NAME AS VARCHAR(50)) ,
              CAST(rsu.TXN_PROD_DEPT_NM AS VARCHAR(50)) ,
              CAST(LEFT(mlob.TRANSACTION_LOB_NAME,50) AS VARCHAR(50)),
              CAST(pol.PLCY_COV_TYPE_NAME  AS VARCHAR(50)) ,
              CAST(REPLACE(SUBSTRING(ISNULL(pol.BRKRGRP_NAME, 'Not Coded'), 1, 75),'Not classified at this level','Not Coded')  AS VARCHAR(75)) ,
              CAST(CONVERT(varchar(100),MAssrd.TRANSACTION_ASSURED_NAME) as VARCHAR(100)),
              CAST(AssrdDet.ASSRD_D_AND_B  AS VARCHAR(30)) ,
              CAST(AssrdDet.ASSRD_CTRY  AS VARCHAR(50)) ,
              CAST(ISNULL(AssrdDet.ASSRD_ST, 'Not Coded')  AS VARCHAR(50)) ,
              CAST(pol.UW_NAME AS VARCHAR(50)),
              CAST(pol.REASSRD_NAME AS VARCHAR(50)),
              CAST(ISNULL(code.Program, 'Not Coded')  AS VARCHAR(100)),
              CAST(pol.policy_source AS VARCHAR(15)) ,
        CAST(SUBSTRING(REPLACE(ISNULL(brkr.BROKER_ZONE, 'Not Coded'),'Uncoded', 'Not Coded'),1,50) AS VARCHAR(50)) ,
        CAST(rsu.L02  AS VARCHAR(3)),
              CAST(rsu.L03 AS VARCHAR(7)),
              CAST(rsu.L06  AS VARCHAR(4)),
        CAST(CASE WHEN rsu.MBU = 'LYC' THEN IsNull(pol.UW__1,'Not Coded') ELSE 'Not Coded' END  AS VARCHAR(15)),
        CAST(OrigCur.ORIG_CURR_CD  AS VARCHAR(10)),
        CAST(SUBSTRING(REPLACE(ISNULL(pol.RISK_LOC_CTRY_NAME, 'Not Coded'),'Uncoded', 'Not Coded'),1,50)  AS VARCHAR(50)) ,
        CAST(CASE brkr.BRKR_CD  WHEN 'NOOID' THEN 'Not Coded' ELSE SUBSTRING(brkr.BRKR_CD ,1,30) END AS VARCHAR(30)) 
 

       -- remove pre-acquisition PREMIUM data - no longer necessary given current start period
       -- DELETE FROM Dashboard.dbo.StagePolicyTmp
       --      WHERE PolicySource = 'PREMIUM' AND Period <= '2015004'

       -- remove WebSure quotes flagged as Policy, and duplicate (renamed) policies
       DELETE FROM Dashboard.dbo.StagePolicyTmp
             WHERE PolicySource = 'WEBSURE' AND (PolicyNumber like '-9999%' or CHARINDEX('/',PolicyNumber) = 0)

       -- remove border case premium where back-dated Adjusted Accounting Period precedes Dasboard build start (but Accounting Period after)
       -- BJD: 20250214 No longer necessary
       --DELETE FROM Dashboard.dbo.StagePolicyTmp
       --      WHERE Period < @StartPeriodFmt

       -- remove $0 GWP/Commission
       DELETE FROM Dashboard.dbo.StagePolicyTmp
             WHERE PremiumByPolicy = 0 AND Commission = 0

	--CREATE NONCLUSTERED INDEX [tmp_policydetail] ON [dbo].[StagePolicyTmp] ([Segment],[Office],[Period])
	--create statistics missingstat11 on Dashboard.dbo.StagePolicyTmp (PolicyNumber)


      /* county lookup by zip code */
      SELECT ZIP_CODE, MAX(UPPER(COUNTY)) as COUNTY 
         INTO #tmpCounty
      FROM EDW_PREPROD.dbo.DRG_MVD_DW_CITY_STATE_ZIP_COUNTY GROUP BY ZIP_CODE

      CREATE NONCLUSTERED INDEX [tmp_cty] ON [dbo].[#tmpCounty] ([ZIP_CODE])


      /* Update dimensions */
      UPDATE Pol 
         SET Renewal = CASE mpd.RENEW_BUS_NAME 
                          WHEN 'Yes' THEN 'Renewal'
                          WHEN 'Renewal' THEN 'Renewal'
                          WHEN 'Uncoded' THEN 'Not Coded' 
                          WHEN 'New Business' THEN
                             CASE WHEN plcy.GENIUSEXPIRINGPOLICYNUM IS NULL THEN 'New' ELSE 'Renewal' END
                          ELSE 'Not Coded' 
                       END,
		Industry = CASE naic.Sector WHEN 'Uncoded' THEN 'Not Coded' 
                   ELSE SUBSTRING(IsNull(naic.Sector,'Not Coded'),1,125) END,
                BrokerState = ISNULL(REPLACE(st.CodeValue,'-9999','Not Coded'), 'Not Coded'),
                Broker = mpd.BRKR_LEGAL_NM,
                BrokerCity = CASE pol.PolicySource WHEN 'DRAGON' THEN IsNull(mpd.BRKR_ADDR_LN_3, 'Not Coded') ELSE 'Not Coded' END,
                AssuredCity = IsNull(mpd.ASSRD_ADDR_3, 'Not Coded'),
                BrokerCounty = IsNull(cnty.COUNTY, 'Not Coded'),
                AdmittedFlag = CASE plcy.PLCY_ADMITTED_FLAG WHEN 'Y' THEN plcy.PLCY_ADMITTED_FLAG WHEN 'N' THEN plcy.PLCY_ADMITTED_FLAG ELSE 'Not Coded' END,
                PrimaryExcess = CASE plcy.DR WHEN 'Umbrella' THEN plcy.DR WHEN 'Excess' THEN plcy.DR WHEN 'Primary' THEN plcy.DR ELSE 'Not Coded' END
      FROM Dashboard.dbo.StagePolicyTmp pol
         INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW plcy 
           ON pol.PolicyNumber = plcy.PLCY_NBR COLLATE DATABASE_DEFAULT
         INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd 
            ON plcy.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
            AND  mpd.MSTR_PLCY_CD_1 IN ( 'Not classified at this level','1')
         LEFT OUTER JOIN EDW_PREPROD.dbo.NAIC_2007 naic 
            ON mpd.ASSRD_NAIC = naic.NAIC_Code
         LEFT JOIN DM_DataStandard.dbo.State st
            ON mpd.BRKR_ST = st.Description COLLATE DATABASE_DEFAULT
         LEFT JOIN #tmpCounty cnty
            ON LEFT(MPD.BRKR_POSTAL_CD,5) = cnty.ZIP_CODE COLLATE DATABASE_DEFAULT
          LEFT JOIN #Dash_columnstore_helper ON 1 = 0
      WHERE plcy.POLICY_SOURCE <> 'Not classified at this level' 
         AND mpd.PLCY_PROD_DEPT_NAME <> '-9999'
         AND mpd.PLCY_REC_TYPE_NAME = 'Policy'
     



	
	/*
	* 
	* Step 4 - Load all TIRS Policy Data from the last 5 years
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Load TIRS Policy Details into #PolicyDetail'
		END
		
	INSERT INTO Dashboard.dbo.StagePolicyTmp (
		Period,
		Segment,
		Region,
		Office,
		BusinessType,
		LineOfBusiness,
		State,
		PremiumByPolicy,
		PremiumITD,
                ContractSize,
		Allocation,
		Commission,
                NewDistributor,
		PolicyNumber,
		InceptionDate,
		ExpiryDate,
		PolicyStatus,
		AssumedDirect,
		NewBusinessType,
		SubLineOfBusiness,
		ProductGroup,
		ProductDepartment,
		SectionName,
		PolicyCoverage,
		BrokerGroup,
		Broker,
		Assured,
		AssuredDBNumber,
		AssuredCountry,
		AssuredState,
		Underwriter,
		Reassured,
		Program,
		Renewal,
		PolicySource,
	    Industry,
	    BrokerRegion,
        BrokerState,
        PropertyCasualty,
        L02, L03, L06, YearOfAccount, OriginalCurrencyCode,
        BrokerCity, AssuredCity, ExposureCountry, BrokerCounty, AdmittedFlag, PrimaryExcess, BrokerCode, AcquisitionCost)
           SELECT
		tirs.acctperiod as Period,
		ISNULL(seg.Segment, 'Not Coded') as Segment,
		ISNULL(branch.Region, 'Not Coded') as Region,
		ISNULL(branch.Branch, 'Not Coded') as Office,
		ISNULL(seg.BusinessType, 'Not Coded') as BusinessType,
		ISNULL(lob.LineOfBusiness, 'Not Coded') as LineOfBusiness,
		ISNULL(CONVERT(varchar(10),tirs.ceding_state), 'Not Coded') as State,
		CONVERT(decimal(20, 2), SUM(tirs.writtenpremium)) as PremiumByPolicy,
		CONVERT(decimal(38,2), 0) as PremiumITD,
                CONVERT(decimal(38,2), 0) as ContractSize,
		CONVERT(decimal(38,18),0) as Allocation,
                SUM(tirs.brokerage + tirs.commission) as Commission,
                CONVERT(int, 0) as NewDistributor,
		tirs.contract_nbr as PolicyNumber,
		CONVERT(DATE,tirs.effective_dt) as InceptionDate, -- BJD: Feb 10, 2012
		CONVERT(DATE,tirs.expiration_dt) as ExpiryDate,
		tirs.status_text as PolicyStatus,
		tirs.assumed_ceded_flg as AssumeDirect,
		tirs.bus_type as NewBusinessType,
		sublob.SubLineOfBusiness as SubLineOfBusiness,
		tirs.division_nm as ProductGroup,
		tirs.dept_nm as ProductDepartment,
		tirs.sub_dept_nm as SectionName,
		'Not Coded' as PolicyCoverage,
		tirs.BrokerGroup as BrokerGroup,
		tirs.brkr_full_nm as Broker,
		tirs.ceding_full_nm as Assured,
		'Not Coded' as AssuredDBNumber,
		tirs.ceding_country as AssuredCountry,
		ISNULL(tirs.ceding_state,'Not Coded') as AssuredState,
		tirs.curr_uw as Underwriter,
		'Not Coded' as Reassured,
		'Not Coded' as Program,
		CASE tirs.new_renew_flg WHEN 'N' THEN 'New' WHEN 'R' THEN 'Renewal' END as Renewal,
		'TIRS' as PolicySource,
		'Not Coded' AS Assured_NAIC_Industry,
		tirs.BrokerProductionRegion,
                ISNULL(tirs.brkr_state,'Not Coded') as BrokerState,
                ISNULL(sublob.IsProperty,'Not Coded') as PropertyCasualty,
                tirs.L02, tirs.L03, tirs.L06, CASE WHEN tirs.MBU = 'LYC' AND tirs.L10 BETWEEN '2000' and '2100' THEN LEFT(tirs.L10,4) ELSE 'Not Coded' END,
                tirs.OrigCurCode,
                ISNULL(tirs.brkr_city, 'Not Coded') as BrokerCity,
                ISNULL(tirs.ceding_city, 'Not Coded') as AssuredCity,
                ISNULL(tirs.exposure_nm, 'Not Coded') as RiskLocationCountry,
                ISNULL(cnty.COUNTY, 'Not Coded') as BrokerCounty,
                'Not Coded' as AdmittedFlag,
                'Not Coded' as PrimaryExcess,
                'Not Coded' as BrokerCode,
                CONVERT(decimal(20, 2),0) as AcquisitionCost
	FROM 
		EDW_Staging.dbo.dash_Final tirs
			LEFT JOIN Dashboard.map.SunSegmentBusType seg
				on tirs.L02 = seg.GLSegment COLLATE DATABASE_DEFAULT

			LEFT JOIN Dashboard.map.SunBranch branch
				on tirs.L06 = branch.GLBranch COLLATE DATABASE_DEFAULT

			LEFT JOIN Dashboard.map.SunLineOfBusiness lob
				on tirs.L03 = lob.SunLineOfBusiness COLLATE DATABASE_DEFAULT

			LEFT JOIN Dashboard.map.TirsLineOfBusiness sublob
				on sublob.Office = branch.Branch
				AND sublob.FactVsTreaty = tirs.trty_or_fac_text
				AND sublob.ProductGroup = division_nm
				AND sublob.ProductDepartment = tirs.dept_nm
                        LEFT JOIN #tmpCounty cnty
                                 ON LEFT(tirs.brkr_zip_cd,5) = cnty.ZIP_CODE COLLATE DATABASE_DEFAULT
	WHERE
		writtenpremium <> 0
		AND CONVERT(INT,(LEFT(tirs.acctperiod,4))) >= @StartYear
	GROUP BY 
		tirs.acctperiod, seg.Segment, branch.Region, branch.Branch, seg.BusinessType, lob.LineOfBusiness,
                tirs.ceding_state, tirs.contract_nbr, tirs.effective_dt, tirs.expiration_dt, tirs.status_text, tirs.assumed_ceded_flg,
                tirs.bus_type, sublob.SubLineOfBusiness, tirs.division_nm, tirs.dept_nm, tirs.sub_dept_nm, tirs.BrokerGroup,
		tirs.brkr_full_nm, tirs.ceding_full_nm, tirs.ceding_country,tirs.ceding_state, tirs.curr_uw, tirs.new_renew_flg,
                tirs.BrokerProductionRegion, tirs.brkr_state,sublob.IsProperty, tirs.L02, tirs.L03, tirs.L06, CASE WHEN tirs.MBU = 'LYC' AND tirs.L10 BETWEEN '2000' and '2100' THEN LEFT(tirs.L10,4) ELSE 'Not Coded' END,
                tirs.OrigCurCode, tirs.brkr_city, tirs.ceding_city, tirs.exposure_nm, cnty.COUNTY
		
   

	/*
	 * 
	 * Step 5 - Load all OpenBox Assumed Policy Data from the last 5 years
	 *
	 */
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Load OpenBox Policy Details into #PolicyDetail'
		END
		
	INSERT INTO Dashboard.dbo.StagePolicyTmp (
		Period,
		Segment,
		Region,
		Office,
		BusinessType,
		LineOfBusiness,
		State,
		PremiumByPolicy,
		PremiumITD,
                ContractSize,
		Allocation,
		Commission,
                NewDistributor,
		PolicyNumber,
		InceptionDate,
		ExpiryDate,
		PolicyStatus,
		AssumedDirect,
		NewBusinessType,
		SubLineOfBusiness,
		ProductGroup,
		ProductDepartment,
		SectionName,
		PolicyCoverage,
		BrokerGroup,
		Broker,
		Assured,
		AssuredDBNumber,
		AssuredCountry,
		AssuredState,
		Underwriter,
		Reassured,
		Program,
		Renewal,
		PolicySource,
	        Industry,
	        BrokerRegion,
                BrokerState,
                PropertyCasualty,
                L02, L03, L06, YearOfAccount, OriginalCurrencyCode,
                BrokerCity, AssuredCity, ExposureCountry, BrokerCounty, AdmittedFlag, PrimaryExcess, BrokerCode, AcquisitionCost)
           SELECT
		SUBSTRING(convert(varchar(10),ob.acctperiod),1,4)+'0'+SUBSTRING(convert(varchar(10),ob.acctperiod),5,2) as Period,
		ISNULL(seg.Segment, 'Not Coded') as Segment,
		ISNULL(branch.Region, 'Not Coded') as Region,
		ISNULL(branch.Branch, 'Not Coded') as Office,
		ISNULL(Seg.BusinessType, 'Not Coded') as BusinessType,
		ISNULL(lob.LineOfBusiness, 'Not Coded') as LineOfBusiness,
		ISNULL(CONVERT(varchar(10),ob.ceding_state), 'Not Coded') as State,
		CONVERT(decimal(20, 2), SUM(ob.writtenpremium)) as PremiumByPolicy,
		CONVERT(decimal(38,2), 0) as PremiumITD,
                CONVERT(decimal(38,2), 0) as ContractSize,
		CONVERT(decimal(38,18),0) as Allocation,
                SUM(ob.brokerage + ob.commission) as Commission,
                CONVERT(int, 0) as NewDistributor,
		ob.contract_nbr as PolicyNumber,
		CONVERT(DATE,ob.effective_dt) as InceptionDate, -- BJD: Feb 10, 2012
		CONVERT(DATE,ob.expiration_dt) as ExpiryDate,
		ob.status_text as PolicyStatus,
		ob.assumed_ceded_flg as AssumeDirect,
		ob.bus_type as NewBusinessType,
		sublob.SubLineOfBusiness as SubLineOfBusiness,
		ob.division_nm as ProductGroup,
		ob.dept_nm as ProductDepartment,
		ob.sub_dept_nm as SectionName,
		'Not Coded' as PolicyCoverage,
		ob.BrokerGroup as BrokerGroup,
		ob.brkr_full_nm as Broker,
		ob.ceding_full_nm as Assured,
		'Not Coded' as AssuredDBNumber,
		ob.ceding_country as AssuredCountry,
		ISNULL(ob.ceding_state, 'Not Coded') as AssuredState,
		ob.curr_uw as Underwriter,
		'Not Coded' as Reassured,
		'Not Coded' as Program,
		CASE ob.new_renew_flg WHEN 'N' THEN 'New' WHEN 'R' THEN 'Renewal' END as Renewal,
		'OPENBOX' as PolicySource,
		'Not Coded' AS Assured_NAIC_Industry,
		ob.BrokerProductionRegion,
                ISNULL(ob.brkr_state,'Not Coded') as BrokerState,
                ISNULL(sublob.IsProperty,'Not Coded') AS PropertyCasualty,
                ob.L02, ob.L03, ob.L06, CASE WHEN ob.MBU = 'LYC' AND ob.L10 BETWEEN '2000' and '2100' THEN LEFT(ob.L10,4) ELSE 'Not Coded' END,
                ob.OrigCurCode,
                ISNULL(ob.brkr_city,'Not Coded') as BrokerCity,
                ISNULL(ob.ceding_city,'Not Coded') as AssuredCity,
                ISNULL(ob.exposure_nm,'Not Coded') as RiskLocationCountry,
                ISNULL(cnty.COUNTY, 'Not Coded') as BrokerCounty,
                'Not Coded' as AdmittedFlag,
                'Not Coded' as PrimaryExcess,
                'Not Coded' as BrokerCode,
                CONVERT(decimal(20, 2),0) as AcquisitionCost
	FROM 
		EDW_Staging.dbo.dash_Final_OB ob
			LEFT JOIN Dashboard.map.SunSegmentBusType seg
				on ob.L02 = seg.GLSegment COLLATE DATABASE_DEFAULT

			LEFT JOIN Dashboard.map.SunBranch branch
				on ob.L06 = branch.GLBranch COLLATE DATABASE_DEFAULT

			LEFT JOIN Dashboard.map.SunLineOfBusiness lob
				on ob.L03 = lob.SunLineOfBusiness COLLATE DATABASE_DEFAULT

			LEFT JOIN Dashboard.map.OpenBoxLineOfBusiness sublob
				on sublob.Office = branch.Branch  collate DATABASE_DEFAULT
				AND sublob.FactVsTreaty = ob.trty_or_fac_text  collate DATABASE_DEFAULT
				AND sublob.ProductGroup = ob.division_nm  collate DATABASE_DEFAULT
				AND sublob.ProductDepartment = ob.dept_nm  collate DATABASE_DEFAULT
                        LEFT JOIN #tmpCounty cnty
                                 ON LEFT(ob.brkr_zip_cd,5) = cnty.ZIP_CODE COLLATE DATABASE_DEFAULT
	WHERE
		writtenpremium <> 0
		AND CONVERT(INT,(LEFT(ob.acctperiod,4))) >= @StartYear
	GROUP BY 
		ob.acctperiod, seg.Segment, branch.Region, branch.Branch, seg.BusinessType, lob.LineOfBusiness,
                ob.ceding_state, ob.contract_nbr, ob.effective_dt, ob.expiration_dt, ob.status_text, ob.assumed_ceded_flg,
                ob.bus_type, sublob.SubLineOfBusiness, ob.division_nm, ob.dept_nm, ob.sub_dept_nm, ob.BrokerGroup,
		ob.brkr_full_nm, ob.ceding_full_nm, ob.ceding_country,ob.ceding_state, ob.curr_uw, ob.new_renew_flg,
                ob.BrokerProductionRegion, ob.brkr_state,sublob.IsProperty, ob.L02, ob.L03, ob.L06, CASE WHEN ob.MBU = 'LYC' AND ob.L10 BETWEEN '2000' and '2100' THEN LEFT(ob.L10,4) ELSE 'Not Coded' END,
                ob.OrigCurCode, ob.brkr_city, ob.ceding_city, ob.exposure_nm, cnty.COUNTY

	
       -- remove Fairfax WorldWide data
       DELETE FROM Dashboard.dbo.StagePolicyTmp
             WHERE L02 = 'ZFW'

        /*
         *
         * Split endorsements out from New/Renewal indicator as Adjustments
         *
         */

        UPDATE Pol
           SET Renewal = 'Adjustment'
        FROM Dashboard.dbo.StagePolicyTmp pol
        INNER JOIN
           (SELECT p.PolicyNumber, MIN(p.Period) as Period
            FROM Dashboard.dbo.StagePolicyTmp p
            GROUP BY p.PolicyNumber
           ) b
        ON pol.PolicyNumber = b.PolicyNumber
        LEFT JOIN #Dash_columnstore_helper ON 1 = 0
        WHERE pol.Period > b.Period




	/*
	* 
	* Step 6 - Insert known Policy Adjustments
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Inserting known Policy Adjustments'
		END

        -- create prop/cas/spclty indicator lookup
        SELECT lob1.*
           INTO #tmpLOB
        FROM

        -- get prop/cas/spclty indicator for every Business Unit & LOB combination - Reinsurance only
        (SELECT DISTINCT LineOfBusiness, SubLineOfBusiness, IsProperty FROM Dashboard.map.TirsLineOfBusiness
         UNION
         SELECT DISTINCT LineOfBusiness, SubLineOfBusiness, IsProperty FROM Dashboard.map.OpenBoxLineOfBusiness
        ) lob1
        --
        INNER JOIN 
        --
        -- weed out any Business Unit/LOB combination that does not have a UNIQUE prop/cas/spclty indicator 
        --
        (SELECT LineOfBusiness, SubLineOfBusiness   
         FROM                             
            (SELECT DISTINCT LineOfBusiness, SubLineOfBusiness, IsProperty FROM Dashboard.map.TirsLineOfBusiness
             UNION
             SELECT DISTINCT LineOfBusiness, SubLineOfBusiness, IsProperty FROM Dashboard.map.OpenBoxLineOfBusiness
            ) lob2
         GROUP BY LineOfBusiness, SubLineOfBusiness HAVING COUNT(*) = 1
        ) lob3
        --
        ON lob1.LineOfBusiness = lob3.LineOfBusiness AND lob1.SubLineOfBusiness = lob3.SubLineOfBusiness


	INSERT INTO Dashboard.dbo.StagePolicyTmp (
		Period,
		Segment,
		Region,
		Office,
		BusinessType,
		LineOfBusiness,
		State,
		PremiumByPolicy,
		PremiumITD,
        ContractSize,
		Allocation,
		Commission,
        NewDistributor,
		PolicyNumber,
		InceptionDate,
		ExpiryDate,
		PolicyStatus,
		AssumedDirect,
		NewBusinessType,
		SubLineOfBusiness,
		ProductGroup,
		ProductDepartment,
		SectionName,
		PolicyCoverage,
		BrokerGroup,
		Broker,
		Assured,
		AssuredDBNumber,
		AssuredCountry,
		AssuredState,
		Underwriter,
		Reassured,
		Program,
		Renewal,
		PolicySource,
	    Industry,
	    BrokerRegion,
        BrokerState,
        PropertyCasualty,
        YearOfAccount,
        OriginalCurrencyCode,
        BrokerCity, 
		AssuredCity, 
		ExposureCountry, 
		BrokerCounty, 
		AdmittedFlag, 
		PrimaryExcess, 
		BrokerCode, 
		AcquisitionCost)
	SELECT
		adj.Period,
		adj.Segment,
		adj.Region,
		adj.Office,
		adj.BusinessType,
		adj.LineOfBusiness,
		adj.State,
		adj.PremiumByPolicy,
		CONVERT(decimal(38,2), 0) as PremiumITD,
        CONVERT(decimal(38,2), 0) as ContractSize,
		CONVERT(decimal(38,18),0) as Allocation,
        CONVERT(decimal(20,2), 0) as Commission,
        CONVERT(int,0) as NewDistributor,
		adj.PolicyNumber,
		adj.InceptionDate,
		adj.ExpiryDate,
		adj.PolicyStatus,
		adj.AssumedDirect,
		adj.USBusinessType,
		adj.SubLineOfBusiness,
		adj.ProductGroup,
		adj.ProductDepartment,
		adj.SectionName,
		adj.PolicyCoverage,
		adj.BrokerGroup,
		adj.Broker,
		adj.Assured,
		adj.AssuredDBNumber,
		adj.AssuredCountry,
		adj.AssuredState,
		adj.Underwriter,
		adj.Reassured,
		adj.Program,
		adj.Renewal,
		adj.PolicySource,
        adj.Industry,
        adj.BrokerRegion,
        adj.BrokerState,
        IsNull(lob.IsProperty, 'Not Coded') as PropertyCasualty,
        adj.YearOfAccount,
        adj.OriginalCurrencyCode,
        'Not Coded' as BrokerCity, 'Not Coded' as AssuredCity, 'Not Coded' as ExposureCountry, 'Not Coded' as BrokerCounty, 'Not Coded' as AdmittedFlag,
        'Not Coded' as PrimaryExcess,
        'Not Coded' as BrokerCode,
        adj.AcquisitionCost
        FROM Dashboard.admin.PolicyAdjustments adj
        LEFT OUTER JOIN #tmpLOB lob
             ON adj.LineOfBusiness = lob.LineOfBusiness
             AND adj.SubLineOfBusiness = lob.SubLineOfBusiness
        WHERE CONVERT(INT,LEFT(adj.Period,4)) >= @StartYear
 

    /* Fix missing Property/Casualty dimension members for Reinsurance (manual adjustments)
          ... This code is not a hard and fast mapping, but works for the existing manual
              adjustments. Any new manual adjustments should be properly coded with a valid
              sub-LOB so that the code above can properly assign the property/casualty 
              indicator based on LOB & sub-LOB
     */

   UPDATE Dashboard.dbo.StagePolicyTmp
      SET PropertyCasualty = 'Property'
      WHERE SubLineOfBusiness = 'Not Coded' 
        AND PropertyCasualty = 'Not Coded'
        AND Segment = 'Reinsurance'
        AND LineOfBusiness IN ('IPC RE','Property Cat RI','International Cat RI','Property RI')
   --
   UPDATE Dashboard.dbo.StagePolicyTmp
      SET PropertyCasualty = 'Casualty'
      WHERE SubLineOfBusiness = 'Not Coded' 
        AND PropertyCasualty = 'Not Coded'
        AND Segment = 'Reinsurance'
        AND LineOfBusiness IN ('Professional Liability RI','Facultative','General Casualty RI')
 --
   UPDATE Dashboard.dbo.StagePolicyTmp
      SET PropertyCasualty = 'Specialty'
      WHERE SubLineOfBusiness = 'Not Coded' 
        AND PropertyCasualty = 'Not Coded'
        AND Segment = 'Reinsurance'
        AND LineOfBusiness IN ('Specialty','GM & Specialty RI')




	/*
	* 
	* Step 7 - Clean up missing dimension values
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Updating blank dimension entries'
		END
	
	UPDATE Dashboard.dbo.StagePolicyTmp SET [State]           = 'Not Coded' WHERE [State] = ''
        UPDATE Dashboard.dbo.StagePolicyTmp SET [BrokerState]     = 'Not Coded' WHERE [BrokerState] in ( '','Uncoded')
        UPDATE Dashboard.dbo.StagePolicyTmp SET [BrokerRegion]    = 'Not Coded' WHERE [BrokerRegion] = 'Uncoded'
        UPDATE Dashboard.dbo.StagePolicyTmp SET [AssuredState]    = 'Not Coded' WHERE [AssuredState] in ( '','Uncoded')
        UPDATE Dashboard.dbo.StagePolicyTmp SET [AssuredCity]     = 'Not Coded' WHERE [AssuredCity] in ( '','Uncoded')
        UPDATE Dashboard.dbo.StagePolicyTmp SET [AssuredCity]     = 'Not Coded' WHERE PolicySource IN ('PREMIUM','FIRSTGEN')
        UPDATE Dashboard.dbo.StagePolicyTmp SET [BrokerCounty]    = 'Not Coded' WHERE BrokerCounty = ''
        UPDATE Dashboard.dbo.StagePolicyTmp SET [Underwriter]     = 'Not Coded' WHERE Underwriter = 'Not classified at this level'
        UPDATE Dashboard.dbo.StagePolicyTmp SET [AssuredDBNumber] = 'Not Coded' WHERE [AssuredDBNumber] in ( '','Uncoded')
        UPDATE Dashboard.dbo.StagePolicyTmp SET [AssuredCountry]  = 'Not Coded' WHERE [AssuredCountry] in ( '','Uncoded')
        UPDATE Dashboard.dbo.StagePolicyTmp SET [ExposureCountry] = 'Not Coded' WHERE ExposureCountry = 'Not classified at this level'

        -- scrub PREMIUM Assured data
        UPDATE Dashboard.dbo.StagePolicyTmp SET Assured = LTRIM(REPLACE(Assured,'.','')) WHERE Assured LIKE '.%'
        UPDATE Dashboard.dbo.StagePolicyTmp SET Assured = LTRIM(REPLACE(Assured,'-','')) WHERE Assured LIKE '-%'
	UPDATE Dashboard.dbo.StagePolicyTmp SET Assured = 'Not Coded' WHERE Assured = ''


	/*
	* 
	* Step 10 - Calculate Contract Size
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Calculate Contract Size'
		END

        UPDATE Prem
		Set Prem.ContractSize = SubQry.PremiumITD
		FROM
			Dashboard.dbo.StagePolicyTmp Prem
            INNER JOIN 
			Dashboard.stage.earnings SubQry
            ON Prem.PolicyNumber = SubQry.PolicyNumber COLLATE DATABASE_DEFAULT
            LEFT JOIN #Dash_columnstore_helper ON 1 = 0
        WHERE Prem.PolicySource NOT IN ('TIRS','OPENBOX')
   
   -- Tmp for TIRS
	SELECT tirs.contract_nbr as PolicyNumber, CONVERT(decimal(20, 2), SUM(tirs.writtenpremium)) as PremiumITD
	INTO #tmpTirs
	FROM EDW_Staging.dbo.dash_Final tirs
	GROUP BY tirs.contract_nbr

        UPDATE Prem
           Set Prem.ContractSize = SubQry.PremiumITD
		FROM
		Dashboard.dbo.StagePolicyTmp Prem
				INNER JOIN #tmpTirs SubQry
				ON Prem.PolicyNumber = SubQry.PolicyNumber COLLATE DATABASE_DEFAULT
			WHERE Prem.PolicySource = 'TIRS'


	-- Tmp for OB
	SELECT ob.contract_nbr as PolicyNumber, CONVERT(decimal(20, 2), SUM(ob.writtenpremium)) as PremiumITD
	INTO #tmpOB
	FROM EDW_Staging.dbo.dash_Final_OB ob
	GROUP BY ob.contract_nbr

    UPDATE Prem
        SET Prem.ContractSize = CASE WHEN SubQry.PremiumITD < 0 THEN 0 ELSE SubQry.PremiumITD END
	FROM
		Dashboard.dbo.StagePolicyTmp Prem
            INNER JOIN #tmpOB SubQry
            ON Prem.PolicyNumber = SubQry.PolicyNumber COLLATE DATABASE_DEFAULT
        WHERE Prem.PolicySource = 'OPENBOX'


      /*
       * 
       * Step 11C - Create missing Dimension members (not created via the GL staging load)
       *
       */

      INSERT INTO Dashboard.dbo.StageDimension (Period, Date, Segment, Region, Office, BusinessType, LineOfBusiness) 
      --
      SELECT distinct p.Period, SUBSTRING(p.Period,1,4)+'-'+SUBSTRING(p.Period,6,2)+'-01',
             p.Segment, p.Region, p.Office, p.BusinessType, p.LineOfBusiness 
        FROM Dashboard.dbo.StagePolicyTmp p  
        LEFT OUTER JOIN Dashboard.dbo.StageDimension dim
           ON  p.Segment = dim.Segment               COLLATE DATABASE_DEFAULT
           AND p.Region = dim.Region                 COLLATE DATABASE_DEFAULT
           AND p.Office = dim.Office                 COLLATE DATABASE_DEFAULT
           AND p.BusinessType = dim.BusinessType     COLLATE DATABASE_DEFAULT
           AND p.LineOfBusiness = dim.LineOfBusiness COLLATE DATABASE_DEFAULT
           AND p.Period = dim.Period                 COLLATE DATABASE_DEFAULT
        WHERE dim.Segment is NULL 


	/*
	* 
	* Step 12 - Determine Dimension IDs and store data into dbo.StagePolicy
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Load Policy Details into dbo.StagePolicy'
		END
	
	INSERT INTO Dashboard.dbo.StagePolicy (
           PolicyDetailID,
           DimensionID,
           PolicyNumber,
           PremiumByPolicy,
           ContractSize,
           Allocation,
           Commision,
           NewDistributor,
           State,
           InceptionDate,
           ExpiryDate,
           PolicyStatus,
           AssumedDirect,
           UsBusinessType,
           SubLineOfBusiness,
           ProductGroup,
           ProductDepartment,
           SectionName,
           PolicyCoverage,
           BrokerGroup,
           Broker,
           Assured,
           AssuredDBNumber,
           AssuredCountry,
           AssuredState,
           Underwriter,
           Reassured,
           Program,
           Renewal,
           PolicySource,
           Industry, 
           BrokerRegion,
           BrokerState,
           PropertyCasualty,
           L02, L03, L06, YearOfAccount,OriginalCurrencyCode,
           BrokerCity, AssuredCity, ExposureCountry, BrokerCounty, AdmittedFlag, PrimaryExcess, BrokerCode, AcquisitionCost)
	SELECT 
		pol.PolicyDetailID, 
		dim.DimensionID,
		pol.PolicyNumber,
		pol.PremiumByPolicy,
                pol.ContractSize,
		pol.Allocation,
                pol.Commission,
                pol.NewDistributor,
		pol.State,
		pol.InceptionDate,
		pol.ExpiryDate,
		pol.PolicyStatus,
		pol.AssumedDirect,
		pol.NewBusinessType, 
		pol.SubLineOfBusiness,
		pol.ProductGroup,
		pol.ProductDepartment,
		pol.SectionName,
		pol.PolicyCoverage,
		pol.BrokerGroup,
		pol.Broker,
		pol.Assured,
		pol.AssuredDBNumber,
		pol.AssuredCountry,
		pol.AssuredState,
		pol.Underwriter,
		pol.Reassured,
		pol.Program,
		pol.Renewal,
		pol.PolicySource,
                pol.Industry,
                pol.BrokerRegion,
                pol.BrokerState,
                pol.PropertyCasualty,
                pol.L02, pol.L03, pol.L06, pol.YearOfAccount, pol.OriginalCurrencyCode,
                pol.BrokerCity, 
                pol.AssuredCity, 
                pol.ExposureCountry,
                pol.BrokerCounty,
                pol.AdmittedFlag,
                pol.PrimaryExcess,
                pol.BrokerCode,
                pol.AcquisitionCost
	 FROM Dashboard.dbo.StagePolicyTmp pol
		INNER JOIN Dashboard.dbo.StageDimension dim
			on pol.Period = dim.Period                  COLLATE DATABASE_DEFAULT
			AND pol.Segment = dim.Segment               COLLATE DATABASE_DEFAULT
			AND pol.Region = dim.Region                 COLLATE DATABASE_DEFAULT
			AND pol.Office = dim.Office                 COLLATE DATABASE_DEFAULT
			AND pol.BusinessType = dim.BusinessType     COLLATE DATABASE_DEFAULT
			AND pol.LineOfBusiness = dim.LineOfBusiness COLLATE DATABASE_DEFAULT
                LEFT JOIN #Dash_columnstore_helper ON 1 = 0


	/*
	* 
	* Step 14 - Populate GL only transactions that will have a dynamic dimension ID
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Loading GL only transactions into PolicyDetail'
		END
		
	-- Now CINA
	INSERT INTO Dashboard.dbo.StagePolicy (
           PolicyDetailID,
           DimensionID,
           PolicyNumber,
           PremiumByPolicy,
           ContractSize,
           Allocation,
           Commision,
           NewDistributor,
           State,
           InceptionDate,
           ExpiryDate,
           PolicyStatus,
           AssumedDirect,
           UsBusinessType,
           SubLineOfBusiness,
           ProductGroup,
           ProductDepartment,
           SectionName,
           PolicyCoverage,
           BrokerGroup,
           Broker,
           Assured,
           AssuredDBNumber,
           AssuredCountry,
           AssuredState,
           Underwriter,
           Reassured,
           Program,
           Renewal,
           PolicySource,
           Industry, 
           BrokerRegion,
           BrokerState,
           PropertyCasualty,
           L02, L03, L06, YearOfAccount, OriginalCurrencyCode,
           BrokerCity, AssuredCity, ExposureCountry, BrokerCounty, AdmittedFlag, PrimaryExcess, BrokerCode, AcquisitionCost)
	SELECT 
			0 as PolicyDetailID,
			d.DimensionID,
			'GL-Only-Transaction-Adj (CINA)' as PolicyNumber,
			p.Measure as PremiumByPolicy,
                        0 as ContractSize,
			0 as Allocation,
                        0 as Commission,
                        0 as NewDistributor,
			'NJ' as State,
			CONVERT(VARCHAR,RIGHT(d.Period,2)) + '/01/' + CONVERT(VARCHAR,LEFT(d.Period,4)) as EffectiveDate,
			CONVERT(VARCHAR,RIGHT(d.Period,2)) + '/01/' + CONVERT(VARCHAR,CONVERT(INT,LEFT(d.Period,4))+1) as ExpiryDate,
			'Booked' as PolicyStatus,
			'Not Coded' as AssumedDirect,
			'Runoff' as USBusinessType,
			'Not Coded' as SubLineOfBusiness,
			'Not Coded' as ProductGroup,
			'Not Coded' as ProductDepartment,
			'Not Coded' as SectionName,
			'Not Coded' as PolicyCoverage,
			'Not Coded' as BrokerGroup,
			'Not Coded' as Broker,
			'Not Coded' as Assured,
			'Not Coded' as AssuredDBNumber,
			'UNITED STATES OF AMERICA' as AssuredCountry,
			'Not Coded' as AssuredState,
			'Not Coded' as Underwriter,
			'Not Coded' as Reassured,
			'Not Coded' as Program,
			'Adjustment'   as Renewal,
			'SUNGL' as PolicySource,
            'Not Coded' as Industry,
            'Not Coded' as BrokerRegion,
            'Not Coded' as BrokerState,
            'Not Coded'  as PropertyCasualty,
            NULL as L02,
            NULL as L03,
            NULL as L06,
            'Not Coded' as YearOfAccount,
            'Not Coded' as OriginalCurrencyCode,
            'Not Coded' as BrokerCity, 
            'Not Coded' as AssuredCity, 
            'Not Coded' as ExposureCountry,
            'Not Coded' as BrokerCounty,
            'Not Coded' as AdmittedFlag,
            'Not Coded' as PrimaryExcess,
            'Not Coded' as BrokerCode,
            0.00 as AcquisitionCost
		FROM 
			Dashboard.dbo.StagePerformance p 
		INNER JOIN
			Dashboard.dbo.StageDimension d 
				ON p.DimensionID = d.DimensionID
		WHERE 
			LineOfBusiness = 'CINA'
			AND Office = 'New York' 
			AND IsActual = 1 
			AND MeasureType = 'Premiums Written - Gross'
                        AND convert(int,substring(d.Period,1,4)) >= @StartYear


       /*
        * 
        * Step 15 - Clean up our temp tables
        *
        */
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Drop Table #PolicyDetail'
		END
		
		IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID('dbo.StagePolicyTmp')  AND type IN ( 'U' ))
		   BEGIN
			  DROP Table dbo.StagePolicyTmp
		   END;

        DROP TABLE #tmpCounty

						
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
