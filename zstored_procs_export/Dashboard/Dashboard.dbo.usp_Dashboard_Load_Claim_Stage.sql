-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_Claim_Stage


CREATE PROCEDURE [dbo].[usp_Dashboard_Load_Claim_Stage] WITH RECOMPILE
AS

/************************************************************************************************************
	**		Name:	dbo.usp_Dashboard_Load_Claim_Stage
	**		Desc:	Loads alls data needed for the Claims data into the dashboard
	**		Tables:  
	**			dbo.StageClaim - base data for Dashboard Claims tab
	**	 		dbo.StageDimension - Dashboard common dimension table
	**
	**		Date:		Author:			Description:
	**     		----------    ------------         -------------------------------------
	**     		12/08/2009    Jeff Devine          Initial Version
	**     		12/15/2009    Jeff Devine          Added in Allocaton Logic
	**     		05/05/2010    Mike Lombard         Fixed mapping table issues
	**     		11/02/2010    Brent Dej            Add new columns
	**     		11/09/2010    Brent Dej            Implement configurable starting cutoff
	**     		03/30/2011    Brent Dej            Fix issue with TIRS data dropping
	**     		07/13/2011    Brent Dej            Fix issue with TIRS data (Claim Handler, Reserve)
	**     		08/12/2011    Brent Dej            Add new columns for Dashboard 2011 scope
        **              09/07/2011    Brent Dej            Incorporate assumed (TIRS) data
        **              09/13/2011    Brent Dej            Add additional payment measures
        **              09/14/2011    Brent Dej            Update claims user on open & close
        **              09/15/2011    Brent Dej            Calculate pending claims; additional Net measures
        **              09/16/2011    Brent Dej            Break out reserve amounts
        **              09/19/2011    Brent Dej            Add flag to exclude legacy reserves from Claim Detail
        **              09/23/2011    Brent Dej            Fix issue with TIRS office (International, IPC RE)
        **              09/26/2011    Brent Dej            Incorporate new Claim Creator
        **              10/03/2011    Brent Dej            Add Sal/Sub recovery to total recovery column
        **              02/06/2012    Brent Dej            Fix hard-coded cutoff start on pre-Dashboard reserve data
        **              05/07/2012    Brent Dej            Fix payment counts
	**              07/12/2012    RMM                  added 2 indexes idx_dash_load_claim_stage / idx_dash_load_claim_stage2
        **              08/19/2013    Brent Dej            Incorporate new business types for AWW
        **              10/29/2013    Brent Dej            Split casualty and specialty into separate buckets
	**	        09/05/2014    Gray Eastaugh        Added remap override for INCAS tirs contracts 2014+
        **              11/19/2014    Brent Dej            Bermuda segment reorg
        **              06/15/2015    Brent Dej            Performance tuning
        **              02/05/2016    Gray Eastuagh	   Added remap override for SPRI tirs contracts 2016
        **              12/28/2015    Brent Dej            Changes to business type as part of SUN 6 implementation; Add PL split 
        **              05/26/2016    Brent Dej            Remove defunct RI component as part of SUN6 Phase 2 implementation
        **              06/30/2017    Brent Dej            Changes for Premium System data
        **              02/13/2018    Brent Dej            Optimization
        **              02/16/2021    Brent Dej            Use LOB from source, rather than EDW map
        **              06/02/2021    Brent Dej            Get limit & attachment from new stage.map_limits table
        **              07/09/2021    Brent Dej            Fix issue with NULL broker in Dash Claims feed
	*************************************************************************************************************************/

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
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 
		
   /*
    * 
    * Step 0 - Determine build starting point
    *
    */
      
        DECLARE @StartYear DATETIME, @StartYr CHAR(7)
        SELECT  @StartYear = CONVERT(DATETIME, ParameterValue + '-01-01'), @StartYr = ParameterValue + '001'
        FROM    admin.BuildParameters

      -- get current config value for this one parameter
        WHERE   ParameterName = 'BuildStart'


   /*
    * 
    * Step 1 - Clear out the staging table
    *
    */



        TRUNCATE TABLE dbo.StageClaim
        TRUNCATE TABLE stage.ClaimDetail
        TRUNCATE TABLE stage.PolicyDetail

	

   /*
    * 
    * Step 4 - Load historical policy data to yield claim dimension members, and limit/attachment
    *
    */



        INSERT  stage.PolicyDetail
                ( PolicyNumber ,
                  Segment ,
                  Region ,
                  Office ,
                  BusinessType ,
                  LineOfBusiness ,
                  BrokerRegion ,
                  Industry ,
                  Program ,
                  BrokerGroup ,
                  Broker ,
                  SubLineOfBusiness ,
                  PropertyCasualty ,
                  Limit_USD ,
                  Attach_USD,
                  PolicySource
                )
                SELECT  SUBSTRING(mpd.PLCY_NBR, 1, 50) AS Policy_Number ,
                        ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded')  as Segment ,
                        SUBSTRING(ISNULL(REPLACE(mpd.BRCH_GRP_NAME, 'USA',
                                                 'US'), 'Not Coded'), 1, 25) AS Region ,
                        ISNULL(bran.Branch, 'Not Coded') AS Office ,
                        ISNULL(bt.BusinessType,'Not Coded')  AS BusinessType ,
                        ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded')  as LineOfBusiness,
                        SUBSTRING(REPLACE(ISNULL(brkr.BROKER_ZONE, 'Not Coded'),
                                          'Uncoded', 'Not Coded'), 1, 50) AS Broker_Production_Region ,
                        CASE naic.Sector
                          WHEN 'Uncoded' THEN 'Not Coded'
                          ELSE SUBSTRING(ISNULL(naic.Sector, 'Not Coded'), 1,
                                         125)
                        END AS Assured_NAIC_Industry ,
                        CASE plcy.PGM_PROGRAM_MANAGER
                          WHEN NULL
                          THEN ISNULL(plcy.DR_SUBPROGRAM, 'Not Coded')
                          ELSE ISNULL(plcy.PGM_PROGRAM_MANAGER, 'Not Coded')
                        END AS Program ,
                        REPLACE(SUBSTRING(ISNULL(mpd.BRKRGRP_NAME, 'Not Coded'), 1, 75),'Not classified at this level','Not Coded') AS Broker_Group ,
                        SUBSTRING(ISNULL(mpd.BRKR_LEGAL_NM, 'Not Coded'), 1, 100) AS Broker ,
                        SUBSTRING(REPLACE(ISNULL(mpd.PLCY_LOB_NAME,
                                                 'Not Coded'), 'Uncoded',
                                          'Not Coded'), 1, 50) AS SubLineOfBusiness ,
                        ISNULL(lob.IsProperty, 'Not Coded') AS PropertyCasualty,
                        ISNULL(lim.Limit_USD, 0.00) AS Limit_USD ,
                        ISNULL(lim.Attach_USD, 0.00) AS Attach_USD,
                        ISNULL(plcy.POLICY_SOURCE, 'Not Coded')
                FROM    stage.policies plcy -- join to yield policy details
                        INNER JOIN stage.map_policies mpd ON plcy.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                                                             AND mpd.MSTR_PLCY_CD_1 IN ('Not classified at this level','1')
 
        -- join to map broker region
                        LEFT OUTER JOIN stage.brokers brkr ON brkr.BRKR_CD = mpd.BRKR_CD
                                                              AND brkr.start_date <= GETDATE()
                                                              AND brkr.end_date > GETDATE()
  
        -- join to map industry code
                        LEFT OUTER JOIN stage.naics naic ON mpd.ASSRD_NAIC = naic.NAIC_Code

        -- join to map Dashboard segment
                        LEFT OUTER JOIN map.EdwSegment segm ON mpd.BRANCH_NAME = segm.EdwBranch -- COLLATE DATABASE_DEFAULT

        -- join segment overrides
        LEFT OUTER JOIN Dashboard.map.SegmentOverride so
           ON  mpd.BRANCH_NAME = so.Branch COLLATE DATABASE_DEFAULT
           AND mpd.PLCY_PROD_DEPT_NAME = so.LineOfBusiness COLLATE DATABASE_DEFAULT

        -- join to map Dashboard office
                        LEFT OUTER JOIN map.EdwBranch bran ON mpd.BRANCH_NAME = bran.EdwBranch -- COLLATE DATABASE_DEFAULT

        -- join business type maps
        LEFT OUTER JOIN Dashboard.map.EdwBUsinessType bt
           ON ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded') = bt.Segment
           AND plcy.US_BUSINESS_TYPE = bt.EDWBusinessType  COLLATE DATABASE_DEFAULT
           AND ISNULL(plcy.AwwFlag,'N') = bt.AwwFlag COLLATE DATABASE_DEFAULT
           AND bt.Active = 1

        -- join to map Dashboard Business Unit and (sub)Line of Business
                        LEFT OUTER JOIN map.EdwLineOfBusiness lob ON mpd.PLCY_PROD_DEPT_NAME = lob.EDWLineOfBusiness -- COLLATE DATABASE_DEFAULT
                                                              AND mpd.PLCY_LOB_NAME = lob.EDWSubLineOfBusiness -- COLLATE DATABASE_DEFAULT
        LEFT JOIN Dashboard.map.LineOfBusinessOverride lo
           ON mpd.PLCY_PROD_DEPT_NAME = lo.LineOfBusiness COLLATE DATABASE_DEFAULT
           AND plcy.US_BUSINESS_TYPE = lo.BusinessType COLLATE DATABASE_DEFAULT
           AND ISNULL(COALESCE(so.SegmentOverride, segm.Segment),'Not Coded') = lo.Segment 
 
        -- join section detail to yield limit & attachment
                        LEFT OUTER JOIN stage.map_limits lim ON mpd.MSTR_PLCY_CD = lim.MSTR_PLCY_CD
                WHERE   plcy.ICP IS NOT NULL
                        AND plcy.POLICY_SOURCE <> 'Not classified at this level'
                        AND mpd.PLCY_PROD_DEPT_NAME <> '-9999' 
                        

		
   /*
    * 
    * Step 5 - Load all Genius/Darwin Claim Data from the last 5 years
    *
    */
          
     
      
        INSERT  INTO stage.ClaimDetail
                ( Period ,
                  Segment ,
                  Region ,
                  Office ,
                  BusinessType ,
                  LineOfBusiness ,
                  PolicyNumber ,
                  ClaimMasterRef ,
                  LossFromDate ,
                  ClaimStatus ,
                  Level1CatCode ,
                  Level1CatName ,
                  CauseofLossName ,
                  ClaimHandler ,
                  ActionCode ,
                  ClaimReserveUSD ,
                  ClaimPaidUSD ,
                  ClaimType ,
                  PolicySource ,
                  ClaimSource ,
                  Assured ,
                  Claimant ,
                  SeverityCode ,
                  NetClaimReserveUSD ,
                  NetClaimPaidUSD ,
                  ProductCode ,
                  Product ,
                  CauseOfLossCode ,
                  LossAreaCode ,
                  LossAreaName ,
                  AdvisedDate ,
                  TransactionDate ,
                  PayeeName ,
                  ClaimsUserName ,
                  ClaimsAttachmentDate ,
                  ClaimsClosedDate ,
                  GrossLossALAEIncurred ,
                  GrossLossIncurred ,
                  GrossExpenseIncurred ,
                  GrossSalSubIncurred ,
                  NetLossALAEIncurred ,
                  NetLossIncurred ,
                  NetExpenseIncurred ,
                  NetSalSubIncurred ,
                  GrossIndemnityPaid ,
                  GrossExpensePaid ,
                  GrossALAEPaid ,
                  GrossDefensePaid ,
                  GrossLitigationPaid ,
                  GrossLegalPaid ,
                  GrossSalvagePaid ,
                  GrossSubrogationPaid ,
                  NetIndemnityPaid ,
                  NetExpensePaid ,
                  NetALAEPaid ,
                  NetDefensePaid ,
                  NetLitigationPaid ,
                  NetLegalPaid ,
                  NetSalvagePaid ,
                  NetSubrogationPaid ,
                  GrossIndemnityRsrv ,
                  GrossExpenseRsrv ,
                  GrossALAERsrv ,
                  GrossDefenseRsrv ,
                  GrossLitigationRsrv ,
                  GrossLegalRsrv ,
                  GrossSalvageRsrv ,
                  GrossSubrogationRsrv ,
                  NetIndemnityRsrv ,
                  NetExpenseRsrv ,
                  NetALAERsrv ,
                  NetDefenseRsrv ,
                  NetLitigationRsrv ,
                  NetLegalRsrv ,
                  NetSalvageRsrv ,
                  NetSubrogationRsrv ,
                  DefenseDeductiblePaid ,
                  DefenseDeductibleReserve ,
                  DefenseDeductibleRecovered ,
                  IndemnityDeductiblePaid ,
                  IndemnityDeductibleReserve ,
                  IndemnityDeductibleRecovered ,
                  LAERecovered ,
                  IndemnityOtherRecovered ,
                  GrossIndExpPaid ,
                  GrossALAEDefLegLitPaid ,
                  GrossSalSubPaid ,
                  TotalGrossPaid ,
                  RecoveryAmount ,
                  TotalNetPaid ,
                  NetIndExpPaid ,
                  NetALAEDefLegLitPaid ,
                  NetSalSubPaid ,
                  ClaimAge ,
                  OpenClaimFlag ,
                  TransactionFlag ,
                  SummaryFlag ,
                  ClaimOpenedFlag ,
                  ClaimClosedFlag ,
                  ClaimPendingFlag ,
                  PaymentFlag ,
                  LegacyFlag ,
                  BrokerRegion ,
                  Industry ,
                  Program ,
                  BrokerGroup ,
                  Broker ,
                  SubLineOfBusiness ,
                  PropertyCasualty ,
                  ActionSeverityCode ,
                  PolicyLimit_USD ,
                  PolicyAttach_USD
                )
                SELECT  CONVERT(VARCHAR(4), YEAR(claim.Reporting_Date))
                        + RIGHT('000'
                                + CONVERT(VARCHAR(2), MONTH(claim.Reporting_Date)),
                                3) AS Period ,
                        pol.Segment ,
                        pol.Region ,
                        pol.Office ,
                        pol.BusinessType ,
                        pol.LineOfBusiness ,
                        claim.PLCY_NBR AS PolicyNumber ,
                        claim.CLM_MSTR_REF AS ClaimMasterRef ,
                        claim.DT_LOSS_FROM AS LossFromDate ,
                        ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus ,
                        REPLACE(ISNULL(claim.LVL1_CAT_CD, 'Not Coded'),'Uncoded','Not Coded') AS Level1CatCode ,
                        REPLACE(ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'),'Uncoded','Not Coded') AS Level1CatName ,
                        ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName ,
                        REPLACE(ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'),'Uncoded','Not Coded') AS ClaimHandler ,
                        REPLACE(ISNULL(claim.ACTN_CD, 'Not Coded'),'Uncoded','Not Coded') AS ActionCode ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.CLM_RES_USD,
                                                           0.00))) AS ClaimReserveUSD ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.CLM_PD_USD,
                                                           0.00))) AS ClaimPaidUSD ,
                        'Not Coded' AS ClaimType ,
                        SUBSTRING(pol.PolicySource,1,15) AS PolicySource ,
                        ISNULL(claim.CLAIM_SOURCE, '') AS ClaimSource ,
                        ISNULL(claim.ASSRD_NAME, '') ,
                        ISNULL(claim.CLAIMANT_NAME, '') ,
                        REPLACE(ISNULL(claim.SEVERITY_CODE, 'Not Coded'),'Uncoded','Not Coded') ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.CLM_RES_NET_USD,
                                                           0.00))) AS NetClaimReserveUSD ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.CLM_PD_NET_USD,
                                                           0.00))) AS NetClaimPaidUSD ,
      -- Dashboard 2011:
                        ISNULL(claim.PROD_CD, 'Not Coded') AS ProductCode ,
                        ISNULL(claim.PROD_NAME, 'Not Coded') AS Product ,
                        ISNULL(claim.LOSS_CAUSE_CD, '') AS CauseOfLossCode ,
                        ISNULL(claim.LOSS_AREA_CD, '') AS LossAreaCode ,
                        ISNULL(claim.LOSS_AREA_NAME, '') AS LossAreaName ,
                        claim.ADVSD_DT AS AdvisedDate ,
                        '1900-01-01' AS TransactionDate ,
                        claim.PAYEE_NAME AS PayeeName ,
                        REPLACE(ISNULL(claim.CLM_USR_NAME, 'Not Coded'),'Uncoded','Not Coded') AS ClaimsUserName ,
                        claim.ATTACHMENT_DT AS ClaimsAttachmentDate ,
                        ISNULL(claim.CLM_CLOSED_DATE, '01-01-2099') AS ClaimsClosedDate ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.CLM_INCURRED,
                                                           0.00))) AS GrossLossALAEIncurred ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_IND_PD_USD
                                                    + claim.CLM_EXP_PD_USD
                                                    + claim.CLM_IND_RES_USD
                                                    + claim.CLM_EXP_RES_USD)) AS GrossLossIncurred ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_DEF_PD_USD
                                                    + claim.CLM_ALAE_PD_USD
                                                    + claim.CLM_LIT_PD_USD
                                                    + claim.CLM_LEG_PD_USD
                                                    + claim.CLM_DEF_RES_USD
                                                    + claim.CLM_ALAE_RES_USD
                                                    + claim.CLM_LIT_RES_USD
                                                    + claim.CLM_LEG_RES_USD)) AS GrossExpenseIncurred ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SAL_PD_USD
                                                    + claim.CLM_SUB_PD_USD
                                                    + claim.CLM_SAL_RES_USD
                                                    + claim.CLM_SUB_RES_USD)) AS GrossSalSubIncurred ,
                        0.00 AS NetLossALAEIncurred ,
                        0.00 AS NetLossIncurred ,
                        0.00 AS NetExpenseIncurred ,
                        0.00 AS NetSalSubIncurred ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_IND_PD_USD)) AS GrossIndemnityPaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_EXP_PD_USD)) AS GrossExpensePaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_ALAE_PD_USD)) AS GrossALAEPaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_DEF_PD_USD)) AS GrossDefensePaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_LIT_PD_USD)) AS GrossLitigationPaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_LEG_PD_USD)) AS GrossLegalPaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SAL_PD_USD)) AS GrossSalvagePaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SUB_PD_USD)) AS GrossSubrogationPaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_IND_PD_USD
                                                    + claim.CLM_IND_PD_RI_USD)) AS NetIndemnityPaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_EXP_PD_USD
                                                    + claim.CLM_EXP_PD_RI_USD)) AS NetExpensePaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_ALAE_PD_USD
                                                    + claim.CLM_ALAE_PD_RI_USD)) AS NetALAEPaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_DEF_PD_USD
                                                    + claim.CLM_DEF_PD_RI_USD)) AS NetDefensePaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_LIT_PD_USD
                                                    + claim.CLM_LIT_PD_RI_USD)) AS NetLitigationPaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_LEG_PD_USD
                                                    + claim.CLM_LEG_PD_RI_USD)) AS NetLegalPaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SAL_PD_USD
                                                    + claim.CLM_SAL_PD_RI_USD)) AS NetSalvagePaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SUB_PD_USD
                                                    + claim.CLM_SUB_PD_RI_USD)) AS NetSubrogationPaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_IND_RES_USD)) AS GrossIndemnityRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_EXP_RES_USD)) AS GrossExpenseRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_ALAE_RES_USD)) AS GrossALAERsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_DEF_RES_USD)) AS GrossDefenseRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_LIT_RES_USD)) AS GrossLitigationRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_LEG_RES_USD)) AS GrossLegalRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SAL_RES_USD)) AS GrossSalvageRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SUB_RES_USD)) AS GrossSubrogationRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_IND_RES_USD
                                                    + claim.CLM_IND_RES_RI_USD)) AS NetIndemnityRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_EXP_RES_USD
                                                    + claim.CLM_EXP_RES_RI_USD)) AS NetExpenseRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_ALAE_RES_USD
                                                    + claim.CLM_ALAE_RES_RI_USD)) AS NetALAERsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_DEF_RES_USD
                                                    + claim.CLM_DEF_RES_RI_USD)) AS NetDefenseRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_LIT_RES_USD
                                                    + claim.CLM_LIT_RES_RI_USD)) AS NetLitigationRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_LEG_RES_USD
                                                    + claim.CLM_LEG_RES_RI_USD)) AS NetLegalRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SAL_RES_USD
                                                    + claim.CLM_SAL_RES_RI_USD)) AS NetSalvageRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SUB_RES_USD
                                                    + claim.CLM_SUB_RES_RI_USD)) AS NetSubrogationRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.DEF_DED_PD,
                                                           0.00))) AS DefenseDeductiblePaid ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.DEF_DED_RES,
                                                           0.00))) AS DefenseDeductibleReserve ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.DEF_DED_RECOVERED,
                                                           0.00))) AS DefenseDeductibleRecovered ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.IND_DED_PD,
                                                           0.00))) AS IndemnityDeductiblePaid ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.IND_DED_RES,
                                                           0.00))) AS IndemnityDeductibleReserve ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.IND_DED_RECOVERED,
                                                           0.00))) AS IndemnityDeductibleRecovered ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.LAE_RECOVERED,
                                                           0.00))) AS LAERecovered ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.IND_OTHER_RECOVERED,
                                                           0.00))) AS IndemnityOtherRecovered ,
                        0.00 AS GrossIndExpPaid ,
                        0.00 AS GrossALAEDefLegLitPaid ,
                        0.00 AS GrossSalSubPaid ,
                        0.00 AS TotalGrossPaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_IND_PD_RI_USD
                                                    + claim.CLM_EXP_PD_RI_USD
                                                    + claim.CLM_ALAE_PD_RI_USD
                                                    + claim.CLM_DEF_PD_RI_USD
                                                    + claim.CLM_LIT_PD_RI_USD
                                                    + claim.CLM_LEG_PD_RI_USD
                                                    + claim.CLM_SAL_PD_RI_USD
                                                    + claim.CLM_SUB_PD_RI_USD)) AS RecoveryAmount ,
                        0.00 AS TotalNetPaid ,
                        0.00 AS NetIndExpPaid ,
                        0.00 AS NetALAEDefLegLitPaid ,
                        0.00 AS NetSalSubPaid ,
                        0 AS ClaimAge ,
                        NULL AS OpenClaimFlag ,
                        1 AS TransactionFlag ,
                        0 AS SummaryFlag ,
                        0 AS ClaimOpenedFlag ,
                        0 AS ClaimClosedFlag ,
                        0 AS ClaimPendingFlag ,
                        CASE WHEN SUM(ISNULL(claim.CLM_PD_USD,0.00)) <> 0 THEN 1 ELSE 0 END AS PaymentFlag ,
                        CASE WHEN claim.CLAIM_SOURCE = 'iVOS'
                                  AND claim.Reporting_Date < '2008-10-20'
                             THEN 1
                             ELSE 0
                        END AS LegacyFlag ,
                        pol.BrokerRegion ,
                        pol.Industry ,
                        pol.Program ,
                        pol.BrokerGroup ,
                        pol.Broker ,
                        pol.SubLineOfBusiness ,
                        pol.PropertyCasualty ,
                        REPLACE(SUBSTRING(ISNULL(claim.ACTN_SEVERITY_CODE, 'Not Coded'),
                                  1, 255),'Uncoded','Not Coded') AS ActionSeverityCode ,
                        MAX(pol.Limit_USD) AS PolicyLimit_USD ,
                        MAX(pol.Attach_USD) AS PolicyAttach_USD
                FROM    EDW_Staging.dbo.dash_Direct_Claims_Final_New AS claim -- get policy level dimension members
                        INNER JOIN stage.PolicyDetail pol ON claim.PLCY_NBR = pol.PolicyNumber COLLATE DATABASE_DEFAULT
 
      -- get recent claim data only (as defined in BuildParameters)	
                WHERE   claim.Reporting_Date >= @StartYear
   --
                GROUP BY claim.Reporting_Date ,
                        pol.Segment ,
                        pol.Region ,
                        pol.Office ,
                        pol.BusinessType ,
                        pol.LineOfBusiness ,
                        claim.PLCY_NBR ,
                        claim.CLM_MSTR_REF ,
                        claim.DT_LOSS_FROM ,
                        ISNULL(claim.CLM_STAT_NAME, 'Not Coded') ,
                        ISNULL(claim.LVL1_CAT_CD, 'Not Coded'),
                        ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'),
                        ISNULL(claim.LOSS_CAUSE_NAME, '') ,
                        ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') ,
                        ISNULL(claim.ACTN_CD, 'Not Coded'),
                        SUBSTRING(pol.PolicySource,1,15),
                        ISNULL(claim.CLAIM_SOURCE, '') ,
                        ISNULL(claim.ASSRD_NAME, '') ,
                        ISNULL(claim.CLAIMANT_NAME, '') ,
                        ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
                        ISNULL(claim.PROD_CD, 'Not Coded') ,
                        ISNULL(claim.PROD_NAME, 'Not Coded') ,
                        ISNULL(claim.LOSS_CAUSE_CD, '') ,
                        ISNULL(claim.LOSS_AREA_CD, '') ,
                        ISNULL(claim.LOSS_AREA_NAME, '') ,
                        claim.ADVSD_DT ,
                        claim.PAYEE_NAME ,
                        ISNULL(claim.CLM_USR_NAME, 'Not Coded'),
                        claim.ATTACHMENT_DT ,
                        ISNULL(claim.CLM_CLOSED_DATE, '01-01-2099') ,
                        CASE WHEN claim.CLAIM_SOURCE = 'iVOS'
                                  AND claim.Reporting_Date < '2008-10-20'
                             THEN 1
                             ELSE 0
                        END ,
                        pol.BrokerRegion ,
                        pol.Industry ,
                        pol.Program ,
                        pol.BrokerGroup ,
                        pol.Broker ,
                        pol.SubLineOfBusiness ,
                        pol.PropertyCasualty ,
                        ISNULL(claim.ACTN_SEVERITY_CODE, 'Not Coded'),
                        claim.CLM_MVMT_TYP2_CD


   /*
    * 
    * Step 6 - Load all Genius/Darwin Claim Reserve Data from before Dashboard inception
    *
    */
      
      
        INSERT  INTO stage.ClaimDetail
                ( Period ,
                  Segment ,
                  Region ,
                  Office ,
                  BusinessType ,
                  LineOfBusiness ,
                  PolicyNumber ,
                  ClaimMasterRef ,
                  LossFromDate ,
                  ClaimStatus ,
                  Level1CatCode ,
                  Level1CatName ,
                  CauseofLossName ,
                  ClaimHandler ,
                  ActionCode ,
                  ClaimReserveUSD ,
                  ClaimPaidUSD ,
                  ClaimType ,
                  PolicySource ,
                  ClaimSource ,
                  Assured ,
                  Claimant ,
                  SeverityCode ,
                  NetClaimReserveUSD ,
                  NetClaimPaidUSD ,
                  ProductCode ,
                  Product ,
                  CauseOfLossCode ,
                  LossAreaCode ,
                  LossAreaName ,
                  AdvisedDate ,
                  TransactionDate ,
                  PayeeName ,
                  ClaimsUserName ,
                  ClaimsAttachmentDate ,
                  ClaimsClosedDate ,
                  GrossLossALAEIncurred ,
                  GrossLossIncurred ,
                  GrossExpenseIncurred ,
                  GrossSalSubIncurred ,
                  NetLossALAEIncurred ,
                  NetLossIncurred ,
                  NetExpenseIncurred ,
                  NetSalSubIncurred ,
                  GrossIndemnityPaid ,
                  GrossExpensePaid ,
                  GrossALAEPaid ,
                  GrossDefensePaid ,
                  GrossLitigationPaid ,
                  GrossLegalPaid ,
                  GrossSalvagePaid ,
                  GrossSubrogationPaid ,
                  NetIndemnityPaid ,
                  NetExpensePaid ,
                  NetALAEPaid ,
                  NetDefensePaid ,
                  NetLitigationPaid ,
                  NetLegalPaid ,
                  NetSalvagePaid ,
                  NetSubrogationPaid ,
                  GrossIndemnityRsrv ,
                  GrossExpenseRsrv ,
                  GrossALAERsrv ,
                  GrossDefenseRsrv ,
                  GrossLitigationRsrv ,
                  GrossLegalRsrv ,
                  GrossSalvageRsrv ,
                  GrossSubrogationRsrv ,
                  NetIndemnityRsrv ,
                  NetExpenseRsrv ,
                  NetALAERsrv ,
                  NetDefenseRsrv ,
                  NetLitigationRsrv ,
                  NetLegalRsrv ,
                  NetSalvageRsrv ,
                  NetSubrogationRsrv ,
                  DefenseDeductiblePaid ,
                  DefenseDeductibleReserve ,
                  DefenseDeductibleRecovered ,
                  IndemnityDeductiblePaid ,
                  IndemnityDeductibleReserve ,
                  IndemnityDeductibleRecovered ,
                  LAERecovered ,
                  IndemnityOtherRecovered ,
                  GrossIndExpPaid ,
                  GrossALAEDefLegLitPaid ,
                  GrossSalSubPaid ,
                  TotalGrossPaid ,
                  RecoveryAmount ,
                  TotalNetPaid ,
                  NetIndExpPaid ,
                  NetALAEDefLegLitPaid ,
                  NetSalSubPaid ,
                  ClaimAge ,
                  OpenClaimFlag ,
                  TransactionFlag ,
                  SummaryFlag ,
                  ClaimOpenedFlag ,
                  ClaimClosedFlag ,
                  ClaimPendingFlag ,
                  PaymentFlag ,
                  LegacyFlag ,
                  BrokerRegion ,
                  Industry ,
                  Program ,
                  BrokerGroup ,
                  Broker ,
                  SubLineOfBusiness ,
                  PropertyCasualty ,
                  ActionSeverityCode ,
                  PolicyLimit_USD ,
                  PolicyAttach_USD
                )
                SELECT  @StartYr AS Period ,
                        pol.Segment ,
                        pol.Region ,
                        pol.Office ,
                        pol.BusinessType ,
                        pol.LineOfBusiness ,
                        claim.PLCY_NBR AS PolicyNumber ,
                        claim.CLM_MSTR_REF AS ClaimMasterRef ,
                        claim.DT_LOSS_FROM AS LossFromDate ,
                        ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus ,
                        REPLACE(ISNULL(claim.LVL1_CAT_CD, 'Not Coded'),'Uncoded','Not Coded') AS Level1CatCode ,
                        REPLACE(ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'),'Uncoded','Not Coded') AS Level1CatName ,
                        ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName ,
                        REPLACE(ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'),'Uncoded','Not Coded') AS ClaimHandler ,
                        REPLACE(ISNULL(claim.ACTN_CD, 'Not Coded'),'Uncoded','Not Coded') AS ActionCode ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.CLM_RES_USD,
                                                           0.00))) AS ClaimReserveUSD ,
                        0.00 AS ClaimPaidUSD ,
                        'Not Coded' AS ClaimType ,
                        SUBSTRING(pol.PolicySource,1,15) AS PolicySource ,
                        ISNULL(claim.CLAIM_SOURCE, '') AS ClaimSource ,
                        ISNULL(claim.ASSRD_NAME, '') ,
                        ISNULL(claim.CLAIMANT_NAME, '') ,
                        REPLACE(ISNULL(claim.SEVERITY_CODE, 'Not Coded'),'Uncoded','Not Coded') ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.CLM_RES_NET_USD,
                                                           0.00))) AS NetClaimReserveUSD ,
                        0.00 AS NetClaimPaidUSD ,
      -- Dashboard 2011:
                        ISNULL(claim.PROD_CD, 'Not Coded') AS ProductCode ,
                        ISNULL(claim.PROD_NAME, 'Not Coded') AS Product ,
                        ISNULL(claim.LOSS_CAUSE_CD, '') AS CauseOfLossCode ,
                        ISNULL(claim.LOSS_AREA_CD, '') AS LossAreaCode ,
                        ISNULL(claim.LOSS_AREA_NAME, '') AS LossAreaName ,
                        claim.ADVSD_DT AS AdvisedDate ,
                        '1900-01-01'  AS TransactionDate ,
                        claim.PAYEE_NAME AS PayeeName ,
                        REPLACE(ISNULL(claim.CLM_USR_NAME, 'Not Coded'),'Uncoded','Not Coded') AS ClaimsUserName ,
                        claim.ATTACHMENT_DT AS ClaimsAttachmentDate ,
                        ISNULL(claim.CLM_CLOSED_DATE, '01-01-2099') AS ClaimsClosedDate ,
                        0.00 AS GrossLossALAEIncurred ,
                        0.00 AS GrossLossIncurred ,
                        0.00 AS GrossExpenseIncurred ,
                        0.00 AS GrossSalSubIncurred ,
                        0.00 AS NetLossALAEIncurred ,
                        0.00 AS NetLossIncurred ,
                        0.00 AS NetExpenseIncurred ,
                        0.00 AS NetSalSubIncurred ,
                        0.00 AS GrossIndemnityPaid ,
                        0.00 AS GrossExpensePaid ,
                        0.00 AS GrossALAEPaid ,
                        0.00 AS GrossDefensePaid ,
                        0.00 AS GrossLitigationPaid ,
                        0.00 AS GrossLegalPaid ,
                        0.00 AS GrossSalvagePaid ,
                        0.00 AS GrossSubrogationPaid ,
                        0.00 AS NetIndemnityPaid ,
                        0.00 AS NetExpensePaid ,
                        0.00 AS NetALAEPaid ,
                        0.00 AS NetDefensePaid ,
                        0.00 AS NetLitigationPaid ,
                        0.00 AS NetLegalPaid ,
                        0.00 AS NetSalvagePaid ,
                        0.00 AS NetSubrogationPaid ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_IND_RES_USD)) AS GrossIndemnityRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_EXP_RES_USD)) AS GrossExpenseRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_ALAE_RES_USD)) AS GrossALAERsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_DEF_RES_USD)) AS GrossDefenseRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_LIT_RES_USD)) AS GrossLitigationRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_LEG_RES_USD)) AS GrossLegalRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SAL_RES_USD)) AS GrossSalvageRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SUB_RES_USD)) AS GrossSubrogationRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_IND_RES_USD
                                                    + claim.CLM_IND_RES_RI_USD)) AS NetIndemnityRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_EXP_RES_USD
                                                    + claim.CLM_EXP_RES_RI_USD)) AS NetExpenseRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_ALAE_RES_USD
                                                    + claim.CLM_ALAE_RES_RI_USD)) AS NetALAERsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_DEF_RES_USD
                                                    + claim.CLM_DEF_RES_RI_USD)) AS NetDefenseRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_LIT_RES_USD
                                                    + claim.CLM_LIT_RES_RI_USD)) AS NetLitigationRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_LEG_RES_USD
                                                    + claim.CLM_LEG_RES_RI_USD)) AS NetLegalRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SAL_RES_USD
                                                    + claim.CLM_SAL_RES_RI_USD)) AS NetSalvageRsrv ,
                        CONVERT(DECIMAL(38, 2), SUM(claim.CLM_SUB_RES_USD
                                                    + claim.CLM_SUB_RES_RI_USD)) AS NetSubrogationRsrv ,
                        0.00 AS DefenseDeductiblePaid ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.DEF_DED_RES,
                                                           0.00))) AS DefenseDeductibleReserve ,
                        0.00 AS DefenseDeductibleRecovered ,
                        0.00 AS IndemnityDeductiblePaid ,
                        CONVERT(DECIMAL(38, 2), SUM(ISNULL(claim.IND_DED_RES,
                                                           0.00))) AS IndemnityDeductibleReserve ,
                        0.00 AS IndemnityDeductibleRecovered ,
                        0.00 AS LAERecovered ,
                        0.00 AS IndemnityOtherRecovered ,
                        0.00 AS GrossIndExpPaid ,
                        0.00 AS GrossALAEDefLegLitPaid ,
                        0.00 AS GrossSalSubPaid ,
                        0.00 AS TotalGrossPaid ,
                        0.00 AS RecoveryAmount ,
                        0.00 AS TotalNetPaid ,
                        0.00 AS NetIndExpPaid ,
                        0.00 AS NetALAEDefLegLitPaid ,
                        0.00 AS NetSalSubPaid ,
                        0 AS ClaimAge ,
                        NULL AS OpenClaimFlag ,
                        1 AS TransactionFlag ,
                        0 AS SummaryFlag ,
                        0 AS ClaimOpenedFlag ,
                        0 AS ClaimClosedFlag ,
                        0 AS ClaimPendingFlag ,
                        0 AS PaymentFlag ,
                        1 AS LegacyFlag ,
                        pol.BrokerRegion ,
                        pol.Industry ,
                        pol.Program ,
                        pol.BrokerGroup ,
                        pol.Broker ,
                        pol.SubLineOfBusiness ,
                        pol.PropertyCasualty ,
                        REPLACE(SUBSTRING(ISNULL(claim.ACTN_SEVERITY_CODE, 'Not Coded'),
                                  1, 255),'Uncoded','Not Coded') AS ActionSeverityCode ,
                        MAX(pol.Limit_USD) AS PolicyLimit_USD ,
                        MAX(pol.Attach_USD) AS PolicyAttach_USD
                FROM    EDW_Staging.dbo.dash_Direct_Claims_Final_New AS claim -- get policy level dimension members
                        INNER JOIN stage.PolicyDetail pol ON claim.PLCY_NBR = pol.PolicyNumber COLLATE DATABASE_DEFAULT
 
      -- pre-Dashboard reserve data only (as defined in BuildParameters)	
                WHERE  claim.Reporting_Date < @StartYear
                        AND ( claim.CLM_RES_USD <> 0.00
                              OR claim.CLM_RES_NET_USD <> 0
                            )
   --
                GROUP BY pol.Segment ,
                        pol.Region ,
                        pol.Office ,
                        pol.BusinessType ,
                        pol.LineOfBusiness ,
                        claim.PLCY_NBR ,
                        claim.CLM_MSTR_REF ,
                        claim.DT_LOSS_FROM ,
                        ISNULL(claim.CLM_STAT_NAME, 'Not Coded') ,
                        ISNULL(claim.LVL1_CAT_CD, 'Not Coded'),
                        ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'),
                        ISNULL(claim.LOSS_CAUSE_NAME, '') ,
                        ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'),
                        ISNULL(claim.ACTN_CD, 'Not Coded'),
                        SUBSTRING(pol.PolicySource,1,15),
                        ISNULL(claim.CLAIM_SOURCE, '') ,
                        ISNULL(claim.ASSRD_NAME, '') ,
                        ISNULL(claim.CLAIMANT_NAME, '') ,
                        ISNULL(claim.SEVERITY_CODE, 'Not Coded') ,
                        ISNULL(claim.PROD_CD, 'Not Coded') ,
                        ISNULL(claim.PROD_NAME, 'Not Coded') ,
                        ISNULL(claim.LOSS_CAUSE_CD, '') ,
                        ISNULL(claim.LOSS_AREA_CD, '') ,
                        ISNULL(claim.LOSS_AREA_NAME, '') ,
                        claim.ADVSD_DT ,
                        claim.PAYEE_NAME ,
                        ISNULL(claim.CLM_USR_NAME, 'Not Coded'),
                        claim.ATTACHMENT_DT ,
                        ISNULL(claim.CLM_CLOSED_DATE, '01-01-2099') ,
                        pol.BrokerRegion ,
                        pol.Industry ,
                        pol.Program ,
                        pol.BrokerGroup ,
                        pol.Broker ,
                        pol.SubLineOfBusiness ,
                        pol.PropertyCasualty ,
                        ISNULL(claim.ACTN_SEVERITY_CODE, 'Not Coded')

   /*
    * 
    * Step 7 - Derive open/closed status for Genius/Darwin Claim Data
    *
    */
    
        UPDATE  stage.ClaimDetail
        SET     OpenClaimFlag = CASE WHEN ClaimStatus IN ( 'Closed', 'Finalised' ) THEN 0 ELSE 1 END
   -- class open/closed based on claim status
    --    WHERE   OpenClaimFlag IS NULL

    

   /*
    * 
    * Step 11 - Derive payment flag for all transactions (Genius & TIRS)
    *
    */

    
 
      
   /*
    * 
    * Step 12 - Derive calculated measure columns for all data sources
    *
    * These are very basic calcs, but this encapsulates the business logic in the back-end:
    *
    */

        UPDATE  stage.ClaimDetail
        SET     GrossIndExpPaid = GrossIndemnityPaid + GrossExpensePaid,
                GrossALAEDefLegLitPaid = GrossALAEPaid + GrossDefensePaid + GrossLegalPaid + GrossLitigationPaid,
                GrossSalSubPaid = GrossSalvagePaid + GrossSubrogationPaid
   
    -- sum of above three measures
        UPDATE  stage.ClaimDetail
        SET     TotalGrossPaid = GrossIndExpPaid + GrossALAEDefLegLitPaid + GrossSalSubPaid,
                TotalNetPaid   = GrossIndExpPaid + GrossALAEDefLegLitPaid + GrossSalSubPaid + RecoveryAmount
 

        UPDATE  stage.ClaimDetail
        SET     NetIndExpPaid = NetIndemnityPaid + NetExpensePaid,
                NetALAEDefLegLitPaid = NetALAEPaid + NetDefensePaid + NetLegalPaid + NetLitigationPaid,
                NetSalSubPaid = NetSalvagePaid + NetSubrogationPaid,
                NetLossIncurred = NetIndemnityPaid + NetExpensePaid + NetIndemnityRsrv + NetExpenseRsrv,
                NetExpenseIncurred = NetALAEPaid + NetDefensePaid + NetLegalPaid + NetLitigationPaid + NetALAERsrv + NetDefenseRsrv + NetLegalRsrv + NetLitigationRsrv,
                NetSalSubIncurred = NetSalvagePaid + NetSubrogationPaid + NetSalvageRsrv + NetSubrogationRsrv

   -- sum of above three measures
        UPDATE  stage.ClaimDetail
        SET     NetLossALAEIncurred = NetLossIncurred + NetExpenseIncurred
                + NetSalSubIncurred
      
   /*
    * 
    * Step 13 - Create summary data for DIRECT claim opening
    *
    */

        INSERT  INTO stage.ClaimDetail
                ( Period ,
                  Segment ,
                  Region ,
                  Office ,
                  BusinessType ,
                  LineOfBusiness ,
                  PolicyNumber ,
                  ClaimMasterRef ,
                  LossFromDate ,
                  ClaimStatus ,
                  Level1CatCode ,
                  Level1CatName ,
                  CauseofLossName ,
                  ClaimHandler ,
                  ActionCode ,
                  ClaimReserveUSD ,
                  ClaimPaidUSD ,
                  ClaimType ,
                  PolicySource ,
                  ClaimSource ,
                  Assured ,
                  Claimant ,
                  SeverityCode ,
                  NetClaimReserveUSD ,
                  NetClaimPaidUSD ,
                  ProductCode ,
                  Product ,
                  CauseOfLossCode ,
                  LossAreaCode ,
                  LossAreaName ,
                  AdvisedDate ,
                  TransactionDate ,
                  PayeeName ,
                  ClaimsUserName ,
                  ClaimsAttachmentDate ,
                  ClaimsClosedDate ,
                  GrossLossALAEIncurred ,
                  GrossLossIncurred ,
                  GrossExpenseIncurred ,
                  GrossSalSubIncurred ,
                  NetLossALAEIncurred ,
                  NetLossIncurred ,
                  NetExpenseIncurred ,
                  NetSalSubIncurred ,
                  GrossIndemnityPaid ,
                  GrossExpensePaid ,
                  GrossALAEPaid ,
                  GrossDefensePaid ,
                  GrossLitigationPaid ,
                  GrossLegalPaid ,
                  GrossSalvagePaid ,
                  GrossSubrogationPaid ,
                  NetIndemnityPaid ,
                  NetExpensePaid ,
                  NetALAEPaid ,
                  NetDefensePaid ,
                  NetLitigationPaid ,
                  NetLegalPaid ,
                  NetSalvagePaid ,
                  NetSubrogationPaid ,
                  GrossIndemnityRsrv ,
                  GrossExpenseRsrv ,
                  GrossALAERsrv ,
                  GrossDefenseRsrv ,
                  GrossLitigationRsrv ,
                  GrossLegalRsrv ,
                  GrossSalvageRsrv ,
                  GrossSubrogationRsrv ,
                  NetIndemnityRsrv ,
                  NetExpenseRsrv ,
                  NetALAERsrv ,
                  NetDefenseRsrv ,
                  NetLitigationRsrv ,
                  NetLegalRsrv ,
                  NetSalvageRsrv ,
                  NetSubrogationRsrv ,
                  DefenseDeductiblePaid ,
                  DefenseDeductibleReserve ,
                  DefenseDeductibleRecovered ,
                  IndemnityDeductiblePaid ,
                  IndemnityDeductibleReserve ,
                  IndemnityDeductibleRecovered ,
                  LAERecovered ,
                  IndemnityOtherRecovered ,
                  GrossIndExpPaid ,
                  GrossALAEDefLegLitPaid ,
                  GrossSalSubPaid ,
                  TotalGrossPaid ,
                  RecoveryAmount ,
                  TotalNetPaid ,
                  NetIndExpPaid ,
                  NetALAEDefLegLitPaid ,
                  NetSalSubPaid ,
                  ClaimAge ,
                  OpenClaimFlag ,
                  TransactionFlag ,
                  SummaryFlag ,
                  ClaimOpenedFlag ,
                  ClaimClosedFlag ,
                  ClaimPendingFlag ,
                  PaymentFlag ,
                  LegacyFlag ,
                  BrokerRegion ,
                  Industry ,
                  Program ,
                  BrokerGroup ,
                  Broker ,
                  SubLineOfBusiness ,
                  PropertyCasualty ,
                  ActionSeverityCode ,
                  PolicyLimit_USD ,
                  PolicyAttach_USD
                )
                SELECT  MIN(CONVERT(VARCHAR(4), YEAR(claim.ATTACHMENT_DT))
                            + RIGHT('000'
                                    + CONVERT(VARCHAR(2), MONTH(claim.ATTACHMENT_DT)),
                                    3)) AS Period ,
                        pol.Segment ,
                        pol.Region ,
                        pol.Office ,
                        pol.BusinessType ,
                        pol.LineOfBusiness ,
                        claim.PLCY_NBR AS PolicyNumber ,
                        claim.CLM_MSTR_REF AS ClaimMasterRef ,
                        MIN(claim.DT_LOSS_FROM) AS LossFromDate ,
                        ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus ,
                        REPLACE(ISNULL(claim.LVL1_CAT_CD, 'Not Coded'),'Uncoded','Not Coded') AS Level1CatCode ,
                        REPLACE(ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'),'Uncoded','Not Coded') AS Level1CatName ,
                        ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName ,
                        REPLACE(ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'),'Uncoded','Not Coded') AS ClaimHandler ,
                        REPLACE(ISNULL(claim.ACTN_CD, 'Not Coded'),'Uncoded','Not Coded') AS ActionCode ,
                        0.00 AS ClaimReserveUSD ,
                        0.00 AS ClaimPaidUSD ,
                        'Not Coded' AS ClaimType ,
                        SUBSTRING(pol.PolicySource,1,15) AS PolicySource ,
                        ISNULL(claim.CLAIM_SOURCE, '') AS ClaimSource ,
                        ISNULL(claim.ASSRD_NAME, '') ,
                        ISNULL(claim.CLAIMANT_NAME, '') ,
                        REPLACE(ISNULL(claim.SEVERITY_CODE, 'Not Coded'),'Uncoded','Not Coded') ,
                        0.00 AS NetClaimReserveUSD ,
                        0.00 AS NetClaimPaidUSD ,
      -- Dashboard 2011:
                        ISNULL(claim.PROD_CD, 'Not Coded') AS ProductCode ,
                        ISNULL(claim.PROD_NAME, 'Not Coded') AS Product ,
                        ISNULL(claim.LOSS_CAUSE_CD, '') AS CauseOfLossCode ,
                        ISNULL(claim.LOSS_AREA_CD, '') AS LossAreaCode ,
                        ISNULL(claim.LOSS_AREA_NAME, '') AS LossAreaName ,
                        MIN(claim.ADVSD_DT) AS AdvisedDate ,
                        '01/01/1900' AS TransactionDate ,
                        'Not Coded' AS PayeeName ,
                        REPLACE(ISNULL(claim.CLM_CREATOR, 'Not Coded'),'Uncoded','Not Coded') AS ClaimsUserName ,
                        MIN(claim.ATTACHMENT_DT) AS ClaimsAttachmentDate ,
                        MIN(ISNULL(claim.CLM_CLOSED_DATE, '01-01-2099')) AS ClaimsClosedDate ,
                        0.00 AS GrossLossALAEIncurred ,
                        0.00 AS GrossLossIncurred ,
                        0.00 AS GrossExpenseIncurred ,
                        0.00 AS GrossSalSubIncurred ,
                        0.00 AS NetLossALAEIncurred ,
                        0.00 AS NetLossIncurred ,
                        0.00 AS NetExpenseIncurred ,
                        0.00 AS NetSalSubIncurred ,
                        0.00 AS GrossIndemnityPaid ,
                        0.00 AS GrossExpensePaid ,
                        0.00 AS GrossALAEPaid ,
                        0.00 AS GrossDefensePaid ,
                        0.00 AS GrossLitigationPaid ,
                        0.00 AS GrossLegalPaid ,
                        0.00 AS GrossSalvagePaid ,
                        0.00 AS GrossSubrogationPaid ,
                        0.00 AS NetIndemnityPaid ,
                        0.00 AS NetExpensePaid ,
                        0.00 AS NetALAEPaid ,
                        0.00 AS NetDefensePaid ,
                        0.00 AS NetLitigationPaid ,
                        0.00 AS NetLegalPaid ,
                        0.00 AS NetSalvagePaid ,
                        0.00 AS NetSubrogationPaid ,
                        0.00 AS GrossIndemnityRsrv ,
                        0.00 AS GrossExpenseRsrv ,
                        0.00 AS GrossALAERsrv ,
                        0.00 AS GrossDefenseRsrv ,
                        0.00 AS GrossLitigationRsrv ,
                        0.00 AS GrossLegalRsrv ,
                        0.00 AS GrossSalvageRsrv ,
                        0.00 AS GrossSubrogationRsrv ,
                        0.00 AS NetIndemnityRsrv ,
                        0.00 AS NetExpenseRsrv ,
                        0.00 AS NetALAERsrv ,
                        0.00 AS NetDefenseRsrv ,
                        0.00 AS NetLitigationRsrv ,
                        0.00 AS NetLegalRsrv ,
                        0.00 AS NetSalvageRsrv ,
                        0.00 AS NetSubrogationRsrv ,
                        0.00 AS DefenseDeductiblePaid ,
                        0.00 AS DefenseDeductibleReserve ,
                        0.00 AS DefenseDeductibleRecovered ,
                        0.00 AS IndemnityDeductiblePaid ,
                        0.00 AS IndemnityDeductibleReserve ,
                        0.00 AS IndemnityDeductibleRecovered ,
                        0.00 AS LAERecovered ,
                        0.00 AS IndemnityOtherRecovered ,
                        0.00 AS GrossIndExpPaid ,
                        0.00 AS GrossALAEDefLegLitPaid ,
                        0.00 AS GrossSalSubPaid ,
                        0.00 AS TotalGrossPaid ,
                        0.00 AS RecoveryAmount ,
                        0.00 AS TotalNetPaid ,
                        0.00 AS NetIndExpPaid ,
                        0.00 AS NetALAEDefLegLitPaid ,
                        0.00 AS NetSalSubPaid ,
                        DATEDIFF(day, MIN(claim.ADVSD_DT),
                                 MIN(claim.ATTACHMENT_DT)) AS ClaimAge ,
                        0 AS OpenClaimFlag ,
                        0 AS TransactionFlag ,
                        1 AS SummaryFlag ,
                        1 AS ClaimOpenedFlag ,
                        0 AS ClaimClosedFlag ,
                        0 AS ClaimPendingFlag ,
                        0 AS PaymentFlag ,
                        0 AS LegacyFlag ,
                        pol.BrokerRegion ,
                        pol.Industry ,
                        pol.Program ,
                        pol.BrokerGroup ,
                        pol.Broker ,
                        pol.SubLineOfBusiness ,
                        pol.PropertyCasualty ,
                        REPLACE(SUBSTRING(ISNULL(claim.ACTN_SEVERITY_CODE, 'Not Coded'),
                                  1, 255),'Uncoded','Not Coded') AS ActionSeverityCode ,
                        MAX(pol.Limit_USD) AS PolicyLimit_USD ,
                        MAX(pol.Attach_USD) AS PolicyAttach_USD
                FROM    EDW_Staging.dbo.dash_Direct_Claims_Final_New AS claim -- get policy level dimension members 
                        INNER JOIN stage.PolicyDetail pol ON claim.PLCY_NBR = pol.PolicyNumber COLLATE DATABASE_DEFAULT

      -- only claims opened after starting cut-off (BuildParameters)
                WHERE   --claim.ATTACHMENT_DT >= '2007-01-01' --
                        claim.ATTACHMENT_DT >= @StartYear
   --
                GROUP BY pol.Segment ,
                        pol.Region ,
                        pol.Office ,
                        pol.BusinessType ,
                        pol.LineOfBusiness ,
                        claim.PLCY_NBR ,
                        claim.CLM_MSTR_REF ,
                        ISNULL(claim.CLM_STAT_NAME, 'Not Coded') ,
                        ISNULL(claim.LVL1_CAT_CD, 'Not Coded'),
                        ISNULL(claim.LVL1_CAT_NAME, 'Not Coded') ,
                        ISNULL(claim.LOSS_CAUSE_NAME, '') ,
                        ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') ,
                        ISNULL(claim.ACTN_CD, 'Not Coded'),
                        SUBSTRING(pol.PolicySource,1,15),
                        ISNULL(claim.CLAIM_SOURCE, '') ,
                        ISNULL(claim.ASSRD_NAME, '') ,
                        ISNULL(claim.CLAIMANT_NAME, '') ,
                        ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
                        ISNULL(claim.PROD_CD, 'Not Coded') ,
                        ISNULL(claim.PROD_NAME, 'Not Coded') ,
                        ISNULL(claim.LOSS_CAUSE_CD, '') ,
                        ISNULL(claim.LOSS_AREA_CD, '') ,
                        ISNULL(claim.LOSS_AREA_NAME, '') ,
                        ISNULL(claim.CLM_CREATOR, 'Not Coded') ,
                        pol.BrokerRegion ,
                        pol.Industry ,
                        pol.Program ,
                        pol.BrokerGroup ,
                        pol.Broker ,
                        pol.SubLineOfBusiness ,
                        pol.PropertyCasualty ,
                        ISNULL(claim.ACTN_SEVERITY_CODE, 'Not Coded')


   /*
    * 
    * Step 15 - Create summary data for DIRECT claim close
    *
    */
      
        INSERT  INTO stage.ClaimDetail
                ( Period ,
                  Segment ,
                  Region ,
                  Office ,
                  BusinessType ,
                  LineOfBusiness ,
                  PolicyNumber ,
                  ClaimMasterRef ,
                  LossFromDate ,
                  ClaimStatus ,
                  Level1CatCode ,
                  Level1CatName ,
                  CauseofLossName ,
                  ClaimHandler ,
                  ActionCode ,
                  ClaimReserveUSD ,
                  ClaimPaidUSD ,
                  ClaimType ,
                  PolicySource ,
                  ClaimSource ,
                  Assured ,
                  Claimant ,
                  SeverityCode ,
                  NetClaimReserveUSD ,
                  NetClaimPaidUSD ,
                  ProductCode ,
                  Product ,
                  CauseOfLossCode ,
                  LossAreaCode ,
                  LossAreaName ,
                  AdvisedDate ,
                  TransactionDate ,
                  PayeeName ,
                  ClaimsUserName ,
                  ClaimsAttachmentDate ,
                  ClaimsClosedDate ,
                  GrossLossALAEIncurred ,
                  GrossLossIncurred ,
                  GrossExpenseIncurred ,
                  GrossSalSubIncurred ,
                  NetLossALAEIncurred ,
                  NetLossIncurred ,
                  NetExpenseIncurred ,
                  NetSalSubIncurred ,
                  GrossIndemnityPaid ,
                  GrossExpensePaid ,
                  GrossALAEPaid ,
                  GrossDefensePaid ,
                  GrossLitigationPaid ,
                  GrossLegalPaid ,
                  GrossSalvagePaid ,
                  GrossSubrogationPaid ,
                  NetIndemnityPaid ,
                  NetExpensePaid ,
                  NetALAEPaid ,
                  NetDefensePaid ,
                  NetLitigationPaid ,
                  NetLegalPaid ,
                  NetSalvagePaid ,
                  NetSubrogationPaid ,
                  GrossIndemnityRsrv ,
                  GrossExpenseRsrv ,
                  GrossALAERsrv ,
                  GrossDefenseRsrv ,
                  GrossLitigationRsrv ,
                  GrossLegalRsrv ,
                  GrossSalvageRsrv ,
                  GrossSubrogationRsrv ,
                  NetIndemnityRsrv ,
                  NetExpenseRsrv ,
                  NetALAERsrv ,
                  NetDefenseRsrv ,
                  NetLitigationRsrv ,
                  NetLegalRsrv ,
                  NetSalvageRsrv ,
                  NetSubrogationRsrv ,
                  DefenseDeductiblePaid ,
                  DefenseDeductibleReserve ,
                  DefenseDeductibleRecovered ,
                  IndemnityDeductiblePaid ,
                  IndemnityDeductibleReserve ,
                  IndemnityDeductibleRecovered ,
                  LAERecovered ,
                  IndemnityOtherRecovered ,
                  GrossIndExpPaid ,
                  GrossALAEDefLegLitPaid ,
                  GrossSalSubPaid ,
                  TotalGrossPaid ,
                  RecoveryAmount ,
                  TotalNetPaid ,
                  NetIndExpPaid ,
                  NetALAEDefLegLitPaid ,
                  NetSalSubPaid ,
                  ClaimAge ,
                  OpenClaimFlag ,
                  TransactionFlag ,
                  SummaryFlag ,
                  ClaimOpenedFlag ,
                  ClaimClosedFlag ,
                  ClaimPendingFlag ,
                  PaymentFlag ,
                  LegacyFlag ,
                  BrokerRegion ,
                  Industry ,
                  Program ,
                  BrokerGroup ,
                  Broker ,
                  SubLineOfBusiness ,
                  PropertyCasualty ,
                  ActionSeverityCode ,
                  PolicyLimit_USD ,
                  PolicyAttach_USD
                )
                SELECT  MAX(CONVERT(VARCHAR(4), YEAR(claim.CLM_CLOSED_DATE))
                            + RIGHT('000'
                                    + CONVERT(VARCHAR(2), MONTH(claim.CLM_CLOSED_DATE)),
                                    3)) AS Period ,
                        pol.Segment ,
                        pol.Region ,
                        pol.Office ,
                        pol.BusinessType ,
                        pol.LineOfBusiness ,
                        claim.PLCY_NBR AS PolicyNumber ,
                        claim.CLM_MSTR_REF AS ClaimMasterRef ,
                        MAX(claim.DT_LOSS_FROM) AS LossFromDate ,
                        ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus ,
                        REPLACE(ISNULL(claim.LVL1_CAT_CD, 'Not Coded'),'Uncoded','Not Coded') AS Level1CatCode ,
                        REPLACE(ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'),'Uncoded','Not Coded') AS Level1CatName ,
                        ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName ,
                        REPLACE(ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'),'Uncoded','Not Coded') AS ClaimHandler ,
                        REPLACE(ISNULL(claim.ACTN_CD, 'Not Coded'),'Uncoded','Not Coded') AS ActionCode ,
                        0.00 AS ReserveByClaim ,
                        0.00 AS PaidByClaim ,
                        'Not Coded' AS ClaimType ,
                        SUBSTRING(pol.PolicySource,1,15) AS PolicySource ,
                        ISNULL(claim.CLAIM_SOURCE, '') AS ClaimSource ,
                        ISNULL(claim.ASSRD_NAME, '') ,
                        ISNULL(claim.CLAIMANT_NAME, '') ,
                        REPLACE(ISNULL(claim.SEVERITY_CODE, 'Not Coded'),'Uncoded','Not Coded') ,
                        0.00 AS NetClaimReserveUSD ,
                        0.00 AS NetClaimPaidUSD ,
      -- Dashboard 2011:
                        ISNULL(claim.PROD_CD, 'Not Coded') AS ProductCode ,
                        ISNULL(claim.PROD_NAME, 'Not Coded') AS Product ,
                        ISNULL(claim.LOSS_CAUSE_CD, '') AS CauseOfLossCode ,
                        ISNULL(claim.LOSS_AREA_CD, '') AS LossAreaCode ,
                        ISNULL(claim.LOSS_AREA_NAME, '') AS LossAreaName ,
                        MAX(claim.ADVSD_DT) AS AdvisedDate ,
                        '01/01/1900' AS TransactionDate ,
                        'Not Coded' AS PayeeName ,
                        'Not Coded' AS ClaimsUserName ,
                        '01/01/1900' AS ClaimsAttachmentDate ,
                        MAX(claim.CLM_CLOSED_DATE) AS ClaimsClosedDate ,
                        0.00 AS GrossLossALAEIncurred ,
                        0.00 AS GrossLossIncurred ,
                        0.00 AS GrossExpenseIncurred ,
                        0.00 AS GrossSalSubIncurred ,
                        0.00 AS NetLossALAEIncurred ,
                        0.00 AS NetLossIncurred ,
                        0.00 AS NetExpenseIncurred ,
                        0.00 AS NetSalSubIncurred ,
                        0.00 AS GrossIndemnityPaid ,
                        0.00 AS GrossExpensePaid ,
                        0.00 AS GrossALAEPaid ,
                        0.00 AS GrossDefensePaid ,
                        0.00 AS GrossLitigationPaid ,
                        0.00 AS GrossLegalPaid ,
                        0.00 AS GrossSalvagePaid ,
                        0.00 AS GrossSubrogationPaid ,
                        0.00 AS NetIndemnityPaid ,
                        0.00 AS NetExpensePaid ,
                        0.00 AS NetALAEPaid ,
                        0.00 AS NetDefensePaid ,
                        0.00 AS NetLitigationPaid ,
                        0.00 AS NetLegalPaid ,
                        0.00 AS NetSalvagePaid ,
                        0.00 AS NetSubrogationPaid ,
                        0.00 AS GrossIndemnityRsrv ,
                        0.00 AS GrossExpenseRsrv ,
                        0.00 AS GrossALAERsrv ,
                        0.00 AS GrossDefenseRsrv ,
                        0.00 AS GrossLitigationRsrv ,
                        0.00 AS GrossLegalRsrv ,
                        0.00 AS GrossSalvageRsrv ,
                        0.00 AS GrossSubrogationRsrv ,
                        0.00 AS NetIndemnityRsrv ,
                        0.00 AS NetExpenseRsrv ,
                        0.00 AS NetALAERsrv ,
                        0.00 AS NetDefenseRsrv ,
                        0.00 AS NetLitigationRsrv ,
                        0.00 AS NetLegalRsrv ,
                        0.00 AS NetSalvageRsrv ,
                        0.00 AS NetSubrogationRsrv ,
                        0.00 AS DefenseDeductiblePaid ,
                        0.00 AS DefenseDeductibleReserve ,
                        0.00 AS DefenseDeductibleRecovered ,
                        0.00 AS IndemnityDeductiblePaid ,
                        0.00 AS IndemnityDeductibleReserve ,
                        0.00 AS IndemnityDeductibleRecovered ,
                        0.00 AS LAERecovered ,
                        0.00 AS IndemnityOtherRecovered ,
                        0.00 AS GrossIndExpPaid ,
                        0.00 AS GrossALAEDefLegLitPaid ,
                        0.00 AS GrossSalSubPaid ,
                        0.00 AS TotalGrossPaid ,
                        0.00 AS RecoveryAmount ,
                        0.00 AS TotalNetPaid ,
                        0.00 AS NetIndExpPaid ,
                        0.00 AS NetALAEDefLegLitPaid ,
                        0.00 AS NetSalSubPaid ,
                        0.00 AS ClaimAge ,
                        0 AS OpenClaimFlag ,
                        0 AS TransactionFlag ,
                        1 AS SummaryFlag ,
                        0 AS ClaimOpenedFlag ,
                        1 AS ClaimClosedFlag ,
                        0 AS ClaimPendingFlag ,
                        0 AS PaymentFlag ,
                        0 AS LegacyFlag ,
                        pol.BrokerRegion ,
                        pol.Industry ,
                        pol.Program ,
                        pol.BrokerGroup ,
                        pol.Broker ,
                        pol.SubLineOfBusiness ,
                        pol.PropertyCasualty ,
                        REPLACE(SUBSTRING(ISNULL(claim.ACTN_SEVERITY_CODE, 'Not Coded'),
                                  1, 255),'Uncoded','Not Coded') AS ActionSeverityCode ,
                        MAX(pol.Limit_USD) AS PolicyLimit_USD ,
                        MAX(pol.Attach_USD) AS PolicyAttach_USD
                FROM    EDW_Staging.dbo.dash_Direct_Claims_Final_New AS claim -- get policy level dimension members 
                        INNER JOIN stage.PolicyDetail pol ON claim.PLCY_NBR = pol.PolicyNumber COLLATE DATABASE_DEFAULT

      -- include only claims closed after starting cutoff (BuildParameters)
                WHERE   --claim.CLM_CLOSED_DATE >= '2007-01-01'--
                        claim.CLM_CLOSED_DATE >= @StartYear
                        AND claim.CLM_STAT_NAME IN ( 'Closed', 'Finalised' )
                        AND claim.CLM_CLOSED_DATE IS NOT NULL
   --
                GROUP BY pol.Segment ,
                        pol.Region ,
                        pol.Office ,
                        pol.BusinessType ,
                        pol.LineOfBusiness ,
                        claim.PLCY_NBR ,
                        claim.CLM_MSTR_REF ,
                        ISNULL(claim.CLM_STAT_NAME, 'Not Coded') ,
                        ISNULL(claim.LVL1_CAT_CD, 'Not Coded'),
                        ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'),
                        ISNULL(claim.LOSS_CAUSE_NAME, '') ,
                        ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') ,
                        ISNULL(claim.ACTN_CD, 'Not Coded') ,
                        SUBSTRING(pol.PolicySource,1,15),
                        ISNULL(claim.CLAIM_SOURCE, '') ,
                        ISNULL(claim.ASSRD_NAME, '') ,
                        ISNULL(claim.CLAIMANT_NAME, '') ,
                        ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
                        ISNULL(claim.PROD_CD, 'Not Coded') ,
                        ISNULL(claim.PROD_NAME, 'Not Coded') ,
                        ISNULL(claim.LOSS_CAUSE_CD, '') ,
                        ISNULL(claim.LOSS_AREA_CD, '') ,
                        ISNULL(claim.LOSS_AREA_NAME, '') ,
                        pol.BrokerRegion ,
                        pol.Industry ,
                        pol.Program ,
                        pol.BrokerGroup ,
                        pol.Broker ,
                        pol.SubLineOfBusiness ,
                        pol.PropertyCasualty ,
                        ISNULL(claim.ACTN_SEVERITY_CODE, 'Not Coded')

   /*
    * 
    * Step 15B - Update claims user dimension for DIRECT claim close
    *
    */



   -- add ClaimsUserName for person who last touched the closed claim
        UPDATE  stage.ClaimDetail
        SET     ClaimsUserName = c3.ClaimsUserName
        FROM    stage.ClaimDetail cd -- find the claims user associated with the last transaction for the claim
                INNER JOIN ( SELECT claim.PLCY_NBR AS PolicyNumber ,
                                    claim.CLM_MSTR_REF AS ClaimMasterRef ,
                                    claim.Reporting_Date AS Reporting_Date ,
                                    REPLACE(ISNULL(claim.CLM_USR_NAME, 'Not Coded'),'Uncoded','Not Coded') AS ClaimsUserName
                             FROM   EDW_Staging.dbo.dash_Direct_Claims_Final_New claim -- find last claim transaction based on Reporting_Date
                                    INNER JOIN ( SELECT c1.PLCY_NBR AS PolicyNumber ,
                                                        c1.CLM_MSTR_REF AS ClaimMasterRef ,
                                                        MAX(c1.Reporting_Date) AS Reporting_Date
                                                 FROM   EDW_Staging.dbo.dash_Direct_Claims_Final_New c1
                                                 WHERE  c1.PLCY_NBR IS NOT NULL
                                                        AND c1.CLM_USR_NAME IS NOT NULL
                                                 GROUP BY c1.PLCY_NBR ,
                                                        c1.CLM_MSTR_REF
                                               ) c2 ON claim.PLCY_NBR = c2.PolicyNumber COLLATE DATABASE_DEFAULT
                                                       AND claim.CLM_MSTR_REF = c2.ClaimMasterRef COLLATE DATABASE_DEFAULT
                                                       AND claim.Reporting_Date = c2.Reporting_Date
                             WHERE  claim.CLM_USR_NAME IS NOT NULL
                           ) c3 ON cd.PolicyNumber = c3.PolicyNumber COLLATE DATABASE_DEFAULT
                                   AND cd.ClaimMasterRef = c3.ClaimMasterRef COLLATE DATABASE_DEFAULT
                                   AND cd.ClaimClosedFlag = 1



   
 /*
    * 
    * Step 17 - Create pending summary for DIRECT claim opening
    *
    */



        SELECT DISTINCT
                d.Period ,
                d.Date AS StartDate ,
                DATEADD(MONTH, 1, d.Date) AS EndDate
        INTO    #dt
        FROM    dbo.StageDimension d
                INNER JOIN admin.BuildParameters p ON d.Period >= p.ParameterValue
                                                      AND p.ParameterName = 'BuildStart'
        WHERE   d.Date <= GETDATE()


        CREATE STATISTICS stats1 ON #dt (enddate) WITH SAMPLE 50 PERCENT
        CREATE NONCLUSTERED INDEX dt_index_1 ON #dt (EndDate)
     

        -- collapse transactional claim detail data into summary data
        SELECT  DISTINCT claim.PLCY_NBR,
                claim.CLM_MSTR_REF,
                claim.DT_LOSS_FROM,
                claim.CLM_STAT_NAME,
                claim.LVL1_CAT_CD,
                claim.LVL1_CAT_NAME,
                claim.LOSS_CAUSE_NAME,
                claim.CLM_HNDLR_NAME,
                claim.ACTN_CD,
                claim.CLAIM_SOURCE,
                claim.ASSRD_NAME,
                claim.CLAIMANT_NAME,
                claim.SEVERITY_CODE,
                claim.PROD_CD,
                claim.PROD_NAME,
                claim.LOSS_CAUSE_CD,
                claim.LOSS_AREA_CD,
                claim.LOSS_AREA_NAME,
                claim.ADVSD_DT,
                claim.ATTACHMENT_DT,
                claim.CLM_CLOSED_DATE,
                claim.ACTN_SEVERITY_CODE
 
        INTO    #claim1
        FROM    EDW_Staging.dbo.dash_Direct_Claims_Final_New claim 

      
     
        SELECT  #dt.Period AS Period ,
                pol.Segment ,
                pol.Region ,
                pol.Office ,
                pol.BusinessType ,
                pol.LineOfBusiness ,
                claim.PLCY_NBR AS PolicyNumber ,
                claim.CLM_MSTR_REF AS ClaimMasterRef ,
                        --MIN(
                claim.DT_LOSS_FROM --) 
                        AS LossFromDate ,
                ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus ,
                REPLACE(ISNULL(claim.LVL1_CAT_CD, 'Not Coded'),'Uncoded','Not Coded') AS Level1CatCode ,
                REPLACE(ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'),'Uncoded','Not Coded') AS Level1CatName ,
                ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName ,
                REPLACE(ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'),'Uncoded','Not Coded') AS ClaimHandler ,
                REPLACE(ISNULL(claim.ACTN_CD, 'Not Coded'),'Uncoded','Not Coded') AS ActionCode ,
                SUBSTRING(pol.PolicySource,1,15) AS PolicySource,
                ISNULL(claim.CLAIM_SOURCE, '') AS ClaimSource ,
                ISNULL(claim.ASSRD_NAME, '') AS Assured ,
                ISNULL(claim.CLAIMANT_NAME, '') AS Claimant ,
                REPLACE(ISNULL(claim.SEVERITY_CODE, 'Not Coded'),'Uncoded','Not Coded') AS SeverityCode ,

      -- Dashboard 2011:
                ISNULL(claim.PROD_CD, 'Not Coded') AS ProductCode ,
                ISNULL(claim.PROD_NAME, 'Not Coded') AS Product ,
                ISNULL(claim.LOSS_CAUSE_CD, '') AS CauseOfLossCode ,
                ISNULL(claim.LOSS_AREA_CD, '') AS LossAreaCode ,
                ISNULL(claim.LOSS_AREA_NAME, '') AS LossAreaName ,
                        --MIN(
                claim.ADVSD_DT --) 
                        AS AdvisedDate ,
                '01/01/1900' AS TransactionDate ,
                'Not Coded' AS PayeeName ,
                'Not Coded' AS ClaimsUserName ,
                        --MIN(
                claim.ATTACHMENT_DT --) 
                        AS ClaimsAttachmentDate ,
                        --MIN(
                ISNULL(claim.CLM_CLOSED_DATE, '01-01-2099') --) 
                        AS ClaimsClosedDate ,
                pol.BrokerRegion ,
                pol.Industry ,
                pol.Program ,
                pol.BrokerGroup ,
                pol.Broker ,
                pol.SubLineOfBusiness ,
                pol.PropertyCasualty ,
                REPLACE(SUBSTRING(ISNULL(claim.ACTN_SEVERITY_CODE, 'Not Coded'), 1,
                          255),'Uncoded','Not Coded') AS ActionSeverityCode ,
                        --MAX(
                pol.Limit_USD --) 
                        AS PolicyLimit_USD ,
                        --MAX(
                pol.Attach_USD --) 
                        AS PolicyAttach_USD
        INTO    #temp1
        FROM    -- generate in-force limits for each policy
                         -- join to claims where attachment date on or before period and closed date after
                #claim1 claim -- get policy level dimension members 
                INNER JOIN stage.PolicyDetail pol -- WITH (index(missing_index_1)) 
                ON claim.PLCY_NBR = pol.PolicyNumber COLLATE DATABASE_DEFAULT
                INNER JOIN #dt ON claim.ATTACHMENT_DT < #dt.EndDate
                                  AND CASE WHEN claim.CLM_CLOSED_DATE IS NULL
                                           THEN '01-01-2099'
                                           WHEN claim.CLM_CLOSED_DATE = '01-01-1900'
                                           THEN '01-01-2099'
                                           ELSE claim.CLM_CLOSED_DATE
                                      END >= #dt.EndDate
                                                       

		
        INSERT  INTO stage.ClaimDetail
                ( Period ,
                  Segment ,
                  Region ,
                  Office ,
                  BusinessType ,
                  LineOfBusiness ,
                  PolicyNumber ,
                  ClaimMasterRef ,
                  LossFromDate ,
                  ClaimStatus ,
                  Level1CatCode ,
                  Level1CatName ,
                  CauseofLossName ,
                  ClaimHandler ,
                  ActionCode ,
                  ClaimReserveUSD ,
                  ClaimPaidUSD ,
                  ClaimType ,
                  PolicySource ,
                  ClaimSource ,
                  Assured ,
                  Claimant ,
                  SeverityCode ,
                  NetClaimReserveUSD ,
                  NetClaimPaidUSD ,
                  ProductCode ,
                  Product ,
                  CauseOfLossCode ,
                  LossAreaCode ,
                  LossAreaName ,
                  AdvisedDate ,
                  TransactionDate ,
                  PayeeName ,
                  ClaimsUserName ,
                  ClaimsAttachmentDate ,
                  ClaimsClosedDate ,
                  GrossLossALAEIncurred ,
                  GrossLossIncurred ,
                  GrossExpenseIncurred ,
                  GrossSalSubIncurred ,
                  NetLossALAEIncurred ,
                  NetLossIncurred ,
                  NetExpenseIncurred ,
                  NetSalSubIncurred ,
                  GrossIndemnityPaid ,
                  GrossExpensePaid ,
                  GrossALAEPaid ,
                  GrossDefensePaid ,
                  GrossLitigationPaid ,
                  GrossLegalPaid ,
                  GrossSalvagePaid ,
                  GrossSubrogationPaid ,
                  NetIndemnityPaid ,
                  NetExpensePaid ,
                  NetALAEPaid ,
                  NetDefensePaid ,
                  NetLitigationPaid ,
                  NetLegalPaid ,
                  NetSalvagePaid ,
                  NetSubrogationPaid ,
                  GrossIndemnityRsrv ,
                  GrossExpenseRsrv ,
                  GrossALAERsrv ,
                  GrossDefenseRsrv ,
                  GrossLitigationRsrv ,
                  GrossLegalRsrv ,
                  GrossSalvageRsrv ,
                  GrossSubrogationRsrv ,
                  NetIndemnityRsrv ,
                  NetExpenseRsrv ,
                  NetALAERsrv ,
                  NetDefenseRsrv ,
                  NetLitigationRsrv ,
                  NetLegalRsrv ,
                  NetSalvageRsrv ,
                  NetSubrogationRsrv ,
                  DefenseDeductiblePaid ,
                  DefenseDeductibleReserve ,
                  DefenseDeductibleRecovered ,
                  IndemnityDeductiblePaid ,
                  IndemnityDeductibleReserve ,
                  IndemnityDeductibleRecovered ,
                  LAERecovered ,
                  IndemnityOtherRecovered ,
                  GrossIndExpPaid ,
                  GrossALAEDefLegLitPaid ,
                  GrossSalSubPaid ,
                  TotalGrossPaid ,
                  RecoveryAmount ,
                  TotalNetPaid ,
                  NetIndExpPaid ,
                  NetALAEDefLegLitPaid ,
                  NetSalSubPaid ,
                  ClaimAge ,
                  OpenClaimFlag ,
                  TransactionFlag ,
                  SummaryFlag ,
                  ClaimOpenedFlag ,
                  ClaimClosedFlag ,
                  ClaimPendingFlag ,
                  PaymentFlag ,
                  LegacyFlag ,
                  BrokerRegion ,
                  Industry ,
                  Program ,
                  BrokerGroup ,
                  Broker ,
                  SubLineOfBusiness ,
                  PropertyCasualty ,
                  ActionSeverityCode ,
                  PolicyLimit_USD ,
                  PolicyAttach_USD
                )
                SELECT  Period ,
                        Segment ,
                        Region ,
                        Office ,
                        BusinessType ,
                        LineOfBusiness ,
                        PolicyNumber ,
                        ClaimMasterRef ,
                        MIN(LossFromDate) AS LossFromDate ,
                        ClaimStatus ,
                        Level1CatCode ,
                        Level1CatName ,
                        CauseofLossName ,
                        ClaimHandler ,
                        ActionCode ,
                        0.00 AS ClaimReserveUSD ,
                        0.00 AS ClaimPaidUSD ,
                        'Not Coded' AS ClaimType ,
                        PolicySource,
                        ClaimSource ,
                        Assured ,
                        Claimant ,
                        SeverityCode ,
                        0.00 AS NetClaimReserveUSD ,
                        0.00 AS NetClaimPaidUSD ,
                        ProductCode ,
                        Product ,
                        CauseOfLossCode ,
                        LossAreaCode ,
                        LossAreaName ,
                        MIN(AdvisedDate) AS AdvisedDate ,
                        TransactionDate ,
                        PayeeName ,
                        ClaimsUserName ,
                        MIN(ClaimsAttachmentDate) AS ClaimsAttachmentDate ,
                        MIN(ClaimsClosedDate) AS ClaimsClosedDate ,
                        0.00 AS GrossLossALAEIncurred ,
                        0.00 AS GrossLossIncurred ,
                        0.00 AS GrossExpenseIncurred ,
                        0.00 AS GrossSalSubIncurred ,
                        0.00 AS NetLossALAEIncurred ,
                        0.00 AS NetLossIncurred ,
                        0.00 AS NetExpenseIncurred ,
                        0.00 AS NetSalSubIncurred ,
                        0.00 AS GrossIndemnityPaid ,
                        0.00 AS GrossExpensePaid ,
                        0.00 AS GrossALAEPaid ,
                        0.00 AS GrossDefensePaid ,
                        0.00 AS GrossLitigationPaid ,
                        0.00 AS GrossLegalPaid ,
                        0.00 AS GrossSalvagePaid ,
                        0.00 AS GrossSubrogationPaid ,
                        0.00 AS NetIndemnityPaid ,
                        0.00 AS NetExpensePaid ,
                        0.00 AS NetALAEPaid ,
                        0.00 AS NetDefensePaid ,
                        0.00 AS NetLitigationPaid ,
                        0.00 AS NetLegalPaid ,
                        0.00 AS NetSalvagePaid ,
                        0.00 AS NetSubrogationPaid ,
                        0.00 AS GrossIndemnityRsrv ,
                        0.00 AS GrossExpenseRsrv ,
                        0.00 AS GrossALAERsrv ,
                        0.00 AS GrossDefenseRsrv ,
                        0.00 AS GrossLitigationRsrv ,
                        0.00 AS GrossLegalRsrv ,
                        0.00 AS GrossSalvageRsrv ,
                        0.00 AS GrossSubrogationRsrv ,
                        0.00 AS NetIndemnityRsrv ,
                        0.00 AS NetExpenseRsrv ,
                        0.00 AS NetALAERsrv ,
                        0.00 AS NetDefenseRsrv ,
                        0.00 AS NetLitigationRsrv ,
                        0.00 AS NetLegalRsrv ,
                        0.00 AS NetSalvageRsrv ,
                        0.00 AS NetSubrogationRsrv ,
                        0.00 AS DefenseDeductiblePaid ,
                        0.00 AS DefenseDeductibleReserve ,
                        0.00 AS DefenseDeductibleRecovered ,
                        0.00 AS IndemnityDeductiblePaid ,
                        0.00 AS IndemnityDeductibleReserve ,
                        0.00 AS IndemnityDeductibleRecovered ,
                        0.00 AS LAERecovered ,
                        0.00 AS IndemnityOtherRecovered ,
                        0.00 AS GrossIndExpPaid ,
                        0.00 AS GrossALAEDefLegLitPaid ,
                        0.00 AS GrossSalSubPaid ,
                        0.00 AS TotalGrossPaid ,
                        0.00 AS RecoveryAmount ,
                        0.00 AS TotalNetPaid ,
                        0.00 AS NetIndExpPaid ,
                        0.00 AS NetALAEDefLegLitPaid ,
                        0.00 AS NetSalSubPaid ,
                        0 AS ClaimAge ,
                        0 AS OpenClaimFlag ,
                        0 AS TransactionFlag ,
                        1 AS SummaryFlag ,
                        0 AS ClaimOpenedFlag ,
                        0 AS ClaimClosedFlag ,
                        1 AS ClaimPendingFlag ,
                        0 AS PaymentFlag ,
                        0 AS LegacyFlag ,
                        BrokerRegion ,
                        Industry ,
                        Program ,
                        BrokerGroup ,
                        Broker ,
                        SubLineOfBusiness ,
                        PropertyCasualty ,
                        ActionSeverityCode ,
                        MAX(PolicyLimit_USD) AS PolicyLimit_USD ,
                        MAX(PolicyAttach_USD) AS PolicyAttach_USD
                FROM    #temp1
                GROUP BY Period ,
                        Segment ,
                        Region ,
                        Office ,
                        BusinessType ,
                        LineOfBusiness ,
                        PolicyNumber ,
                        ClaimMasterRef ,
                        ClaimStatus ,
                        Level1CatCode ,
                        Level1CatName ,
                        CauseofLossName ,
                        ClaimHandler ,
                        ActionCode ,
                        PolicySource,
                        ClaimSource ,
                        Assured ,
                        Claimant ,
                        SeverityCode ,
                        ProductCode ,
                        Product ,
                        CauseOfLossCode ,
                        LossAreaCode ,
                        LossAreaName ,
                        TransactionDate ,
                        PayeeName ,
                        ClaimsUserName ,
                        BrokerRegion ,
                        Industry ,
                        Program ,
                        BrokerGroup ,
                        Broker ,
                        SubLineOfBusiness ,
                        PropertyCasualty ,
                        ActionSeverityCode 
                


		                                        
    
   /*
    * 
    * Step 19 - Tidy up dimension members for Claims data
    *
    */

   /*
    * 
    * Step 20 - Create missing StageDimension members for Claims data
    *
    */

        INSERT  INTO dbo.StageDimension
   --
                SELECT DISTINCT
                        clm.Period ,
                        CONVERT(VARCHAR, RIGHT(clm.Period, 2)) + '/01/'
                        + CONVERT(VARCHAR, LEFT(clm.Period, 4)) AS Date ,
                        clm.Segment ,
                        clm.Region ,
                        clm.Office ,
                        clm.BusinessType ,
                        clm.LineOfBusiness
                FROM    stage.claimDetail clm -- find missing common dimension members through unmatched left outer join
                        LEFT OUTER JOIN dbo.StageDimension dim ON clm.Period = dim.Period
                                                              AND clm.Segment = dim.Segment
                                                              AND clm.Region = dim.Region
                                                              AND clm.Office = dim.Office
                                                              AND clm.BusinessType = dim.BusinessType
                                                              AND clm.LineOfBusiness = dim.LineOfBusiness
      -- unmatched left outer join after starting cutoff indicates missing dim member
                WHERE   clm.Period >= @StartYr
                        AND dim.DimensionID IS NULL     

       
   /*
    * 
    * Step 21 - Determine Dimension IDs and store data into dbo.StageClaim
    *
    */


        INSERT  INTO dbo.StageClaim
                ( DimensionID ,
                  PolicyNumber ,
                  ClaimMasterRef ,
                  LossFromDate ,
                  ClaimStatus ,
                  Level1CatCode ,
                  Level1CatName ,
                  CauseofLossName ,
                  ClaimHandler ,
                  ActionCode ,
                  ClaimReserveUSD ,
                  ClaimPaidUSD ,
                  ClaimType ,
                  PolicySource ,
                  ClaimSource ,
                  Assured ,
                  Claimant ,
                  SeverityCode ,
                  NetClaimReserveUSD ,
                  NetClaimPaidUSD ,
                  ProductCode ,
                  Product ,
                  CauseOfLossCode ,
                  LossAreaCode ,
                  LossAreaName ,
                  AdvisedDate ,
                  TransactionDate ,
                  PayeeName ,
                  ClaimsUserName ,
                  ClaimsAttachmentDate ,
                  ClaimsClosedDate ,
                  GrossLossALAEIncurred ,
                  GrossLossIncurred ,
                  GrossExpenseIncurred ,
                  GrossSalSubIncurred ,
                  NetLossALAEIncurred ,
                  NetLossIncurred ,
                  NetExpenseIncurred ,
                  NetSalSubIncurred ,
                  GrossIndemnityPaid ,
                  GrossExpensePaid ,
                  GrossALAEPaid ,
                  GrossDefensePaid ,
                  GrossLitigationPaid ,
                  GrossLegalPaid ,
                  GrossSalvagePaid ,
                  GrossSubrogationPaid ,
                  NetIndemnityPaid ,
                  NetExpensePaid ,
                  NetALAEPaid ,
                  NetDefensePaid ,
                  NetLitigationPaid ,
                  NetLegalPaid ,
                  NetSalvagePaid ,
                  NetSubrogationPaid ,
                  GrossIndemnityRsrv ,
                  GrossExpenseRsrv ,
                  GrossALAERsrv ,
                  GrossDefenseRsrv ,
                  GrossLitigationRsrv ,
                  GrossLegalRsrv ,
                  GrossSalvageRsrv ,
                  GrossSubrogationRsrv ,
                  NetIndemnityRsrv ,
                  NetExpenseRsrv ,
                  NetALAERsrv ,
                  NetDefenseRsrv ,
                  NetLitigationRsrv ,
                  NetLegalRsrv ,
                  NetSalvageRsrv ,
                  NetSubrogationRsrv ,
                  DefenseDeductiblePaid ,
                  DefenseDeductibleReserve ,
                  DefenseDeductibleRecovered ,
                  IndemnityDeductiblePaid ,
                  IndemnityDeductibleReserve ,
                  IndemnityDeductibleRecovered ,
                  LAERecovered ,
                  IndemnityOtherRecovered ,
                  GrossIndExpPaid ,
                  GrossALAEDefLegLitPaid ,
                  GrossSalSubPaid ,
                  TotalGrossPaid ,
                  RecoveryAmount ,
                  TotalNetPaid ,
                  NetIndExpPaid ,
                  NetALAEDefLegLitPaid ,
                  NetSalSubPaid ,
                  ClaimAge ,
                  OpenClaimFlag ,
                  TransactionFlag ,
                  SummaryFlag ,
                  ClaimOpenedFlag ,
                  ClaimClosedFlag ,
                  ClaimPendingFlag ,
                  PaymentFlag ,
                  LegacyFlag ,
                  BrokerRegion ,
                  Industry ,
                  Program ,
                  BrokerGroup ,
                  Broker ,
                  SubLineOfBusiness ,
                  PropertyCasualty ,
                  ActionSeverityCode ,
                  PolicyLimit_USD ,
                  PolicyAttach_USD
                )
                SELECT  dim.DimensionID ,
                        clm.PolicyNumber ,
                        clm.ClaimMasterRef ,
                        clm.LossFromDate ,
                        clm.ClaimStatus ,
                        clm.Level1CatCode ,
                        clm.Level1CatName ,
                        clm.CauseOfLossName ,
                        clm.ClaimHandler ,
                        clm.ActionCode ,
                        clm.ClaimReserveUSD ,
                        clm.ClaimPaidUSD ,
                        clm.ClaimType ,
                        clm.PolicySource ,
                        clm.ClaimSource ,
                        clm.Assured ,
                        clm.Claimant ,
                        clm.SeverityCode ,
                        clm.NetClaimReserveUSD ,
                        clm.NetClaimPaidUSD ,
                        clm.ProductCode ,
                        clm.Product ,
                        clm.CauseOfLossCode ,
                        clm.LossAreaCode ,
                        clm.LossAreaName ,
                        clm.AdvisedDate ,
                        clm.TransactionDate ,
                        clm.PayeeName ,
                        clm.ClaimsUserName ,
                        clm.ClaimsAttachmentDate ,
                        clm.ClaimsClosedDate ,
                        clm.GrossLossALAEIncurred ,
                        clm.GrossLossIncurred ,
                        clm.GrossExpenseIncurred ,
                        clm.GrossSalSubIncurred ,
                        clm.NetLossALAEIncurred ,
                        clm.NetLossIncurred ,
                        clm.NetExpenseIncurred ,
                        clm.NetSalSubIncurred ,
                        clm.GrossIndemnityPaid ,
                        clm.GrossExpensePaid ,
                        clm.GrossALAEPaid ,
                        clm.GrossDefensePaid ,
                        clm.GrossLitigationPaid ,
                        clm.GrossLegalPaid ,
                        clm.GrossSalvagePaid ,
                        clm.GrossSubrogationPaid ,
                        clm.NetIndemnityPaid ,
                        clm.NetExpensePaid ,
                        clm.NetALAEPaid ,
                        clm.NetDefensePaid ,
                        clm.NetLitigationPaid ,
                        clm.NetLegalPaid ,
                        clm.NetSalvagePaid ,
                        clm.NetSubrogationPaid ,
                        clm.GrossIndemnityRsrv ,
                        clm.GrossExpenseRsrv ,
                        clm.GrossALAERsrv ,
                        clm.GrossDefenseRsrv ,
                        clm.GrossLitigationRsrv ,
                        clm.GrossLegalRsrv ,
                        clm.GrossSalvageRsrv ,
                        clm.GrossSubrogationRsrv ,
                        clm.NetIndemnityRsrv ,
                        clm.NetExpenseRsrv ,
                        clm.NetALAERsrv ,
                        clm.NetDefenseRsrv ,
                        clm.NetLitigationRsrv ,
                        clm.NetLegalRsrv ,
                        clm.NetSalvageRsrv ,
                        clm.NetSubrogationRsrv ,
                        clm.DefenseDeductiblePaid ,
                        clm.DefenseDeductibleReserve ,
                        clm.DefenseDeductibleRecovered ,
                        clm.IndemnityDeductiblePaid ,
                        clm.IndemnityDeductibleReserve ,
                        clm.IndemnityDeductibleRecovered ,
                        clm.LAERecovered ,
                        clm.IndemnityOtherRecovered ,
                        clm.GrossIndExpPaid ,
                        clm.GrossALAEDefLegLitPaid ,
                        clm.GrossSalSubPaid ,
                        clm.TotalGrossPaid ,
                        clm.RecoveryAmount ,
                        clm.TotalNetPaid ,
                        clm.NetIndExpPaid ,
                        clm.NetALAEDefLegLitPaid ,
                        clm.NetSalSubPaid ,
                        clm.ClaimAge ,
                        clm.OpenClaimFlag ,
                        clm.TransactionFlag ,
                        clm.SummaryFlag ,
                        clm.ClaimOpenedFlag ,
                        clm.ClaimClosedFlag ,
                        clm.ClaimPendingFlag ,
                        clm.PaymentFlag ,
                        clm.LegacyFlag ,
                        clm.BrokerRegion ,
                        clm.Industry ,
                        clm.Program ,
                        clm.BrokerGroup ,
                        clm.Broker ,
                        clm.SubLineOfBusiness ,
                        clm.PropertyCasualty ,
                        clm.ActionSeverityCode ,
                        clm.PolicyLimit_USD ,
                        clm.PolicyAttach_USD
                FROM    stage.claimDetail clm -- join to common dimension table to get the DimensionID for this combo of dims
                        INNER JOIN dbo.StageDimension dim ON clm.Period = dim.Period
                                                             AND clm.Segment = dim.Segment
                                                             AND clm.Region = dim.Region
                                                             AND clm.Office = dim.Office
                                                             AND clm.BusinessType = dim.BusinessType
                                                             AND clm.LineOfBusiness = dim.LineOfBusiness
  
                
      /*
       * 
       * Step 22 - Clean up our temp tables
       *
       */
            
       drop table #dt
       drop table #temp1
       drop table #claim1

						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
        SELECT  @v_data_datetime = CURRENT_TIMESTAMP

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id						
						


    END TRY

    BEGIN CATCH
        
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


