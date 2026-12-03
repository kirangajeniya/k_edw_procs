-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_Claim_Stage2


CREATE PROCEDURE [dbo].[usp_Dashboard_Load_Claim_Stage2]
AS 

	/*********************************************************************************************************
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
	**
	*********************************************************************************************************/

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
		
   /*
    * 
    * Step 0 - Determine build starting point
    *
    */
      
   DECLARE @StartYear int
   SELECT @StartYear = CONVERT(int,ParameterValue)
      FROM admin.BuildParameters

      -- get current config value for this one parameter
      WHERE ParameterName = 'BuildStart'


   /*
    * 
    * Step 1 - Clear out the staging table
    *
    */

   TRUNCATE TABLE dbo.StageClaim
 
 
   /*
    * 
    * Step 2 - Create a temp table for claim details
    *
    */
 
   create table claimdetail   (row_id int identity,
      [Period] [varchar](7) NULL,
      [Segment] [varchar](25) NULL,
      [Region] [varchar](25) NULL,
      [Office] [varchar](25) NULL,
      [BusinessType] [varchar](25) NULL,
      [LineOfBusiness] [varchar](30) NULL,
      [PolicyNumber] [varchar](255) NULL,
      [ClaimMasterRef] [varchar](255) NULL,
      [LossFromDate] [datetime] NULL,
      [ClaimStatus] [varchar](255) NULL,
      [Level1CatCode] [varchar](255) NULL,
      [Level1CatName] [varchar](255) NULL,
      [CauseofLossName] [varchar](255) NULL,
      [ClaimHandler] [varchar](255) NULL,
      [ActionCode] [varchar](15) NULL,
      [ClaimReserveUSD] [decimal](38, 2) NULL,
      [ClaimPaidUSD] [decimal](38, 2) NULL,
      [ClaimType] [varchar](255) NOT NULL,
      [PolicySource] [varchar](6) NOT NULL,
      [ClaimSource] [varchar](100) NULL,
      [Assured] [VARCHAR](50) NULL,
      [Claimant] [VARCHAR](255) NULL,
      [SeverityCode] [VARCHAR](255) NULL,
      [NetClaimReserveUSD] [DECIMAL](38,2) NULL,
      [NetClaimPaidUSD] [DECIMAL](38,2) NULL,
      [ProductCode] [varchar](30) NULL,
      [Product] [varchar](50) NULL,
      [CauseOfLossCode] [varchar](255) NULL,
      [LossAreaCode] [varchar](255) NULL,
      [LossAreaName] [varchar](255) NULL,
      [AdvisedDate] [datetime] NULL,
      [TransactionDate] [datetime] NULL,
      [PayeeName] [varchar](255) NULL,
      [ClaimsUserName] [varchar](255) NULL,
      [ClaimsAttachmentDate] [datetime] NULL,
      [ClaimsClosedDate] [datetime] NULL,
      [GrossLossALAEIncurred] [decimal](38, 2) NULL,
      [GrossLossIncurred] [decimal](38, 2) NULL,
      [GrossExpenseIncurred] [decimal](38, 2) NULL,
      [GrossSalSubIncurred] [decimal](38, 2) NULL,
      [NetLossALAEIncurred] [decimal](38, 2) NULL,
      [NetLossIncurred] [decimal](38, 2) NULL,
      [NetExpenseIncurred] [decimal](38, 2) NULL,
      [NetSalSubIncurred] [decimal](38, 2) NULL,
      [GrossIndemnityPaid] [decimal](38, 2) NULL,
      [GrossExpensePaid] [decimal](38, 2) NULL,
      [GrossALAEPaid] [decimal](38, 2) NULL,
      [GrossDefensePaid] [decimal](38, 2) NULL,
      [GrossLitigationPaid] [decimal](38, 2) NULL,
      [GrossLegalPaid] [decimal](38, 2) NULL,
      [GrossSalvagePaid] [decimal](38, 2) NULL,
      [GrossSubrogationPaid] [decimal](38, 2) NULL,
      [NetIndemnityPaid] [decimal](38, 2) NULL,
      [NetExpensePaid] [decimal](38, 2) NULL,
      [NetALAEPaid] [decimal](38, 2) NULL,
      [NetDefensePaid] [decimal](38, 2) NULL,
      [NetLitigationPaid] [decimal](38, 2) NULL,
      [NetLegalPaid] [decimal](38, 2) NULL,
      [NetSalvagePaid] [decimal](38, 2) NULL,
      [NetSubrogationPaid] [decimal](38, 2) NULL,
      [GrossIndemnityRsrv] [decimal](38, 2) NULL,
      [GrossExpenseRsrv] [decimal](38, 2) NULL,
      [GrossALAERsrv] [decimal](38, 2) NULL,
      [GrossDefenseRsrv] [decimal](38, 2) NULL,
      [GrossLitigationRsrv] [decimal](38, 2) NULL,
      [GrossLegalRsrv] [decimal](38, 2) NULL,
      [GrossSalvageRsrv] [decimal](38, 2) NULL,
      [GrossSubrogationRsrv] [decimal](38, 2) NULL,
      [NetIndemnityRsrv] [decimal](38, 2) NULL,
      [NetExpenseRsrv] [decimal](38, 2) NULL,
      [NetALAERsrv] [decimal](38, 2) NULL,
      [NetDefenseRsrv] [decimal](38, 2) NULL,
      [NetLitigationRsrv] [decimal](38, 2) NULL,
      [NetLegalRsrv] [decimal](38, 2) NULL,
      [NetSalvageRsrv] [decimal](38, 2) NULL,
      [NetSubrogationRsrv] [decimal](38, 2) NULL,
      [DefenseDeductiblePaid] [decimal](38, 2) NULL,
      [DefenseDeductibleReserve] [decimal](38, 2) NULL,
      [DefenseDeductibleRecovered] [decimal](38, 2) NULL,
      [IndemnityDeductiblePaid] [decimal](38, 2) NULL,
      [IndemnityDeductibleReserve] [decimal](38, 2) NULL,
      [IndemnityDeductibleRecovered] [decimal](38, 2) NULL,
      [LAERecovered] [decimal](38, 2) NULL,
      [IndemnityOtherRecovered] [decimal](38, 2) NULL,
      [GrossIndExpPaid] [decimal](38, 2) NULL,
      [GrossALAEDefLegLitPaid] [decimal](38, 2) NULL,
      [GrossSalSubPaid] [decimal](38, 2) NULL,
      [TotalGrossPaid] [decimal](38, 2) NULL,
      [RecoveryAmount] [decimal](38, 2) NULL,
      [TotalNetPaid] [decimal](38, 2) NULL,
      [NetIndExpPaid] [decimal](38, 2) NULL,
      [NetALAEDefLegLitPaid] [decimal](38, 2) NULL,
      [NetSalSubPaid] [decimal](38, 2) NULL,
      [ClaimAge] int NULL,
      [OpenClaimFlag] int NULL,
      [TransactionFlag] int NULL,
      [SummaryFlag] int NULL,
      [ClaimOpenedFlag] int NULL,
      [ClaimClosedFlag] int NULL,
      [ClaimPendingFlag] int NULL,
      [PaymentFlag] int NULL, 
      [LegacyFlag] int NULL,
      [BrokerRegion] varchar(50) NULL,
      [Industry] varchar(125) NULL, 
      [Program] varchar(30) NULL,
      [BrokerGroup] varchar(75) NULL,
      [Broker] varchar(100) NULL,
      [SubLineOfBusiness] varchar(50) NULL,
      [PropertyCasualty] varchar(25) NOT NULL,
      [ActionSeverityCode] varchar(255) NULL,
      [PolicyLimit_USD]  [decimal](38, 2) NULL,
      [PolicyAttach_USD]  [decimal](38, 2) NULL
      ) 

 ALTER TABLE claimdetail ADD CONSTRAINT
	PK_tmp_Statistics PRIMARY KEY CLUSTERED 
	(
	row_id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
 
   /*
    * 
    * Step 3 - Create a temp table for Policy dimension members
    *
    */
             
   create table policydetail     (row_id int identity,
      PolicyNumber varchar(50) NULL,
      Segment varchar(25) NOT NULL,
      Region varchar(25) NOT NULL,
      Office varchar(25) NOT NULL,
      BusinessType varchar(25) NOT NULL,
      LineOfBusiness varchar(30) NOT NULL,
      BrokerRegion varchar(50) NOT NULL,
      Industry varchar(125) NOT NULL, 
      Program varchar(30) NOT NULL,
      BrokerGroup varchar(75) NOT NULL,
      Broker varchar(100) NOT NULL,
      SubLineOfBusiness varchar(50) NOT NULL,
      PropertyCasualty varchar(25) NOT NULL,
      Limit_USD decimal(38, 2) NULL,
      Attach_USD decimal(38, 2) NULL
     ) 

		ALTER TABLE policydetail ADD CONSTRAINT
	PK_tmp_Statistics2 PRIMARY KEY CLUSTERED 
	(
	row_id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

   /*
    * 
    * Step 4 - Load historical policy data to yield claim dimension members, and limit/attachment
    *
    */
             


   INSERT policydetail (
      PolicyNumber,
      Segment,
      Region,
      Office,
      BusinessType,
      LineOfBusiness,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      Limit_USD,
      Attach_USD )
   --
   SELECT 
      SUBSTRING(mpd.PLCY_NBR,1,50) AS Policy_Number, 
      ISNULL(segm.Segment,'Not Coded') as Segment, 
      SUBSTRING(ISNULL(REPLACE (mpd.BRCH_GRP_NAME,'USA','US'),'Not Coded'),1,25) as Region,
      ISNULL(bran.Branch,'Not Coded') as Office,
      CASE segm.Segment WHEN 'US Insurance' THEN REPLACE(ISNULL(plcy.US_BUSINESS_TYPE,'Uncoded'),'Uncoded','Not Coded') COLLATE SQL_Latin1_General_CP1_CI_AS 
         ELSE ISNULL(segm.Segment,'Not Coded') END as BusinessType,
      ISNULL(lob.LineOfBusiness,'Not Coded') as LineOfBusiness,
      SUBSTRING(REPLACE(ISNULL(brkr.BROKER_ZONE, 'Not Coded'),'Uncoded', 'Not Coded'),1,50) AS Broker_Production_Region,
      CASE naic.Sector WHEN 'Uncoded' THEN 'Not Coded' 
         ELSE SUBSTRING(IsNull(naic.Sector,'Not Coded'),1,125) END AS Assured_NAIC_Industry, 
      CASE plcy.PGM_PROGRAM_MANAGER WHEN null THEN ISNULL(plcy.DR_SUBPROGRAM,'Not Coded') ELSE ISNULL(plcy.PGM_PROGRAM_MANAGER,'Not Coded') END as Program,
      SUBSTRING(ISNULL(mpd.BRKRGRP_NAME, 'Not Coded'),1,75) AS Broker_Group, 
      SUBSTRING(mpd.BRKR_LEGAL_NM,1,100) as Broker,
      SUBSTRING(REPLACE(ISNULL(lob.SubLineOfBusiness,'Not Coded'),'Uncoded', 'Not Coded'),1,50) as SubLineOfBusiness,
      CASE lob.IsProperty WHEN 1 THEN 'Property' WHEN 0 THEN 'Casualty/Specialty' ELSE 'Not Coded' END as PropertyCasualty,
      IsNull(lim.Limit_USD,0.00) as Limit_USD,
      IsNull(lim.Attach_USD,0.00) as Attach_USD
   FROM EDW_PREPROD.dbo.ATT_PLCY_EDW plcy 
 
        -- join to yield policy details
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd 
           ON plcy.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD 
           AND mpd.MSTR_PLCY_CD_1 = 'Not classified at this level'
 
        -- join to map broker region
        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRKR brkr 
           ON brkr.BRKR_CD = mpd.BRKR_CD and brkr.start_date <= getdate() and brkr.end_date > getdate()
  
        -- join to map industry code
        LEFT OUTER JOIN EDW_PREPROD.dbo.NAIC_2007 naic 
           ON mpd.ASSRD_NAIC = naic.NAIC_Code

        -- join to map Dashboard segment
        LEFT OUTER JOIN map.EdwSegment segm
           ON mpd.BRANCH_NAME = segm.EdwBranch COLLATE DATABASE_DEFAULT

        -- join to map Dashboard office
        LEFT OUTER JOIN map.EdwBranch bran
           ON mpd.BRANCH_NAME = bran.EdwBranch COLLATE DATABASE_DEFAULT

        -- join to map Dashboard Business Unit and (sub)Line of Business
        LEFT OUTER JOIN map.EdwLineOfBusiness lob
           ON mpd.PLCY_PROD_DEPT_NAME = lob.EDWLineOfBusiness COLLATE DATABASE_DEFAULT AND mpd.PLCY_LOB_NAME = lob.EDWSubLineOfBusiness COLLATE DATABASE_DEFAULT
 
        -- join section detail to yield limit & attachment
        LEFT OUTER JOIN (
              SELECT m.MSTR_PLCY_CD, 
                     CONVERT(NUMERIC(38,2),MAX(ROUND(IsNull(sd.OCC_LIMIT,0.0) * IsNull(sd.OCC_EXCH_RT,0.00),0))) as Limit_USD,
                     CONVERT(NUMERIC(38,2),MAX(ROUND(IsNull(sd.OCC_ATTACH,0.0) * IsNull(sd.OCC_EXCH_RT,0.00),0))) as Attach_USD
              FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT m 
                   INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd
                   ON m.PLCY_SECT_DET = sd.BE_ID
              GROUP BY m.MSTR_PLCY_CD 
                  HAVING MAX(IsNull(sd.OCC_LIMIT,0.00)) <> 0 or MAX(IsNull(sd.OCC_ATTACH,0.00)) <> 0 ) lim
           ON mpd.MSTR_PLCY_CD = lim.MSTR_PLCY_CD
    WHERE plcy.ICP is not NULL 
     AND plcy.POLICY_SOURCE <> 'Not classified at this level' 
     AND mpd.PLCY_PROD_DEPT_NAME <> '-9999'


   /*
    * 
    * Step 4B - Load historical TIRS policy data to yield claim dimension members
    *
    */
   
   INSERT policydetail (
      PolicyNumber,
      Segment,
      Region,
      Office,
      BusinessType,
      LineOfBusiness,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      Limit_USD,
      Attach_USD )
   --  
   SELECT 
      tirs.contract_nbr as PolicyNumber,
      ISNULL(tirs.bus_type, 'Not Coded') as Segment,
      ISNULL(REPLACE (tirs.Region,'USA','US'),'Not Coded') as Region,	
      ISNULL(branch.Branch, 'Not Coded') as Office,  
      ISNULL(tirs.bus_type, 'Not Coded') as BusinessType,
      ISNULL(lob.LineOfBusiness, 'Not Coded') as LineOfBusiness,
      ISNULL(tirs.BrokerProductionRegion, 'Not Coded') as BrokerRegion,
      'Not Coded' AS Industry,
      'Not Coded' as Program,
      ISNULL(tirs.BrokerGroup, 'Not Coded') as BrokerGroup,
      ISNULL(tirs.brkr_full_nm, 'Not Coded') as Broker,
      ISNULL(lob.SubLineOfBusiness, 'Not Coded') as SubLineOfBusiness,
      CASE lob.IsProperty 
         WHEN 1 THEN 'Property'
         WHEN 0 THEN 'Casualty/Specialty'
         ELSE 'Not Coded' 
      END as PropertyCasualty,
      0.00 as Limit_USD,
      0.00 as Attach_USD
   FROM EDW_Staging.dbo.dash_Final tirs
 
      -- map to Dashboard Office				
      LEFT JOIN map.TirsBranch branch
         ON branch.BranchTirs = tirs.rpt_ofc_nm

      -- map to Dashboard Business Unit				
      LEFT JOIN map.TirsLineOfBusiness lob
         ON lob.Office = branch.Branch
         AND lob.FactVsTreaty = tirs.trty_or_fac_text
         AND lob.ProductGroup = division_nm
         AND lob.ProductDepartment = tirs.dept_nm
   GROUP BY
      tirs.contract_nbr,
      ISNULL(tirs.bus_type, 'Not Coded'),
      ISNULL(REPLACE (tirs.Region,'USA','US'),'Not Coded'),	
      ISNULL(branch.Branch, 'Not Coded'),  
      ISNULL(tirs.bus_type, 'Not Coded'),
      ISNULL(lob.LineOfBusiness, 'Not Coded'),
      ISNULL(tirs.BrokerProductionRegion, 'Not Coded'),
      ISNULL(tirs.BrokerGroup, 'Not Coded'),
      ISNULL(tirs.brkr_full_nm, 'Not Coded'),
      ISNULL(lob.SubLineOfBusiness, 'Not Coded'),
      lob.IsProperty 


		
   /*
    * 
    * Step 5 - Load all Genius/Darwin Claim Data from the last 5 years
    *
    */
      
   INSERT INTO claimdetail (
      Period,
      Segment,
      Region,
      Office,
      BusinessType,
      LineOfBusiness,
      PolicyNumber,
      ClaimMasterRef,
      LossFromDate,
      ClaimStatus,
      Level1CatCode,
      Level1CatName,
      CauseofLossName,
      ClaimHandler,
      ActionCode,
      ClaimReserveUSD,
      ClaimPaidUSD,
      ClaimType,
      PolicySource,
      ClaimSource,
      Assured,
      Claimant,
      SeverityCode,
      NetClaimReserveUSD,
      NetClaimPaidUSD,
      ProductCode,
      Product,
      CauseOfLossCode,
      LossAreaCode,
      LossAreaName,
      AdvisedDate,
      TransactionDate,
      PayeeName,
      ClaimsUserName,
      ClaimsAttachmentDate,
      ClaimsClosedDate,
      GrossLossALAEIncurred,
      GrossLossIncurred,
      GrossExpenseIncurred,
      GrossSalSubIncurred,
      NetLossALAEIncurred,
      NetLossIncurred,
      NetExpenseIncurred,
      NetSalSubIncurred,
      GrossIndemnityPaid,
      GrossExpensePaid,
      GrossALAEPaid,
      GrossDefensePaid,
      GrossLitigationPaid,
      GrossLegalPaid,
      GrossSalvagePaid,
      GrossSubrogationPaid,
      NetIndemnityPaid,
      NetExpensePaid,
      NetALAEPaid,
      NetDefensePaid,
      NetLitigationPaid,
      NetLegalPaid,
      NetSalvagePaid,
      NetSubrogationPaid,
      GrossIndemnityRsrv,
      GrossExpenseRsrv,
      GrossALAERsrv,
      GrossDefenseRsrv,
      GrossLitigationRsrv,
      GrossLegalRsrv,
      GrossSalvageRsrv,
      GrossSubrogationRsrv,
      NetIndemnityRsrv,
      NetExpenseRsrv,
      NetALAERsrv,
      NetDefenseRsrv,
      NetLitigationRsrv,
      NetLegalRsrv,
      NetSalvageRsrv,
      NetSubrogationRsrv,
      DefenseDeductiblePaid,
      DefenseDeductibleReserve,
      DefenseDeductibleRecovered,
      IndemnityDeductiblePaid,
      IndemnityDeductibleReserve,
      IndemnityDeductibleRecovered,
      LAERecovered,
      IndemnityOtherRecovered,
      GrossIndExpPaid,
      GrossALAEDefLegLitPaid,
      GrossSalSubPaid,
      TotalGrossPaid,
      RecoveryAmount,
      TotalNetPaid,
      NetIndExpPaid,
      NetALAEDefLegLitPaid,
      NetSalSubPaid,
      ClaimAge,
      OpenClaimFlag,
      TransactionFlag,
      SummaryFlag,
      ClaimOpenedFlag,
      ClaimClosedFlag,
      ClaimPendingFlag,
      PaymentFlag, 
      LegacyFlag,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      ActionSeverityCode,
      PolicyLimit_USD,
      PolicyAttach_USD)
   SELECT CONVERT(varchar(4),YEAR(claim.Reporting_Date)) + RIGHT('000' + CONVERT(varchar(2),MONTH(claim.Reporting_Date)),3) AS Period, 
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR AS PolicyNumber, 
      claim.CLM_MSTR_REF AS ClaimMasterRef, 
      claim.DT_LOSS_FROM AS LossFromDate, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus, 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded') AS Level1CatCode, 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded') AS Level1CatName, 
      ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName, 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') AS ClaimHandler,  
      ISNULL(claim.ACTN_CD, 'Not Coded') as ActionCode,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_RES_USD,0.00))) AS ClaimReserveUSD,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_PD_USD,0.00))) AS ClaimPaidUSD,
      'Not Coded' as ClaimType, 
      'Genius' AS PolicySource,
      ISNULL(claim.CLAIM_SOURCE, '') as ClaimSource,
      ISNULL(claim.ASSRD_NAME, ''),
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_RES_NET_USD,0.00))) AS NetClaimReserveUSD,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_PD_NET_USD,0.00))) AS NetClaimPaidUSD,
      -- Dashboard 2011:
      ISNULL(claim.PROD_CD, 'Not Coded') as ProductCode,
      ISNULL(claim.PROD_NAME, 'Not Coded') as Product,
      ISNULL(claim.LOSS_CAUSE_CD, '') as CauseOfLossCode,
      ISNULL(claim.LOSS_AREA_CD, '') as LossAreaCode,
      ISNULL(claim.LOSS_AREA_NAME, '') as LossAreaName,
      claim.ADVSD_DT as AdvisedDate,
      claim.TXN_DT as TransactionDate,
      claim.PAYEE_NAME as PayeeName,
      ISNULL(claim.CLM_USR_NAME, 'Not Coded') as ClaimsUserName,
      claim.ATTACHMENT_DT as ClaimsAttachmentDate,
      ISNULL(claim.CLM_CLOSED_DATE,'01-01-2099') as ClaimsClosedDate,
      CONVERT(decimal(38,2), SUM(ISNULL(claim.CLM_INCURRED,0.00))) as GrossLossALAEIncurred,
      CONVERT(decimal(38,2), SUM(claim.CLM_IND_PD_USD+claim.CLM_EXP_PD_USD+claim.CLM_IND_RES_USD+claim.CLM_EXP_RES_USD)) as GrossLossIncurred,
      CONVERT(decimal(38,2), SUM(claim.CLM_DEF_PD_USD+claim.CLM_ALAE_PD_USD+claim.CLM_LIT_PD_USD+claim.CLM_LEG_PD_USD+claim.CLM_DEF_RES_USD+claim.CLM_ALAE_RES_USD+claim.CLM_LIT_RES_USD+claim.CLM_LEG_RES_USD)) as GrossExpenseIncurred,
      CONVERT(decimal(38,2), SUM(claim.CLM_SAL_PD_USD+claim.CLM_SUB_PD_USD+claim.CLM_SAL_RES_USD+claim.CLM_SUB_RES_USD)) as GrossSalSubIncurred,
      0.00 as NetLossALAEIncurred,
      0.00 as NetLossIncurred,
      0.00 as NetExpenseIncurred,
      0.00 as NetSalSubIncurred,
      CONVERT(decimal(38, 2), SUM(claim.CLM_IND_PD_USD))  as GrossIndemnityPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_EXP_PD_USD))  as GrossExpensePaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_ALAE_PD_USD)) as GrossALAEPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_DEF_PD_USD))  as GrossDefensePaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LIT_PD_USD))  as GrossLitigationPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LEG_PD_USD))  as GrossLegalPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SAL_PD_USD))  as GrossSalvagePaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SUB_PD_USD))  as GrossSubrogationPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_IND_PD_USD + claim.CLM_IND_PD_RI_USD))   as NetIndemnityPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_EXP_PD_USD + claim.CLM_EXP_PD_RI_USD))   as NetExpensePaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_ALAE_PD_USD + claim.CLM_ALAE_PD_RI_USD)) as NetALAEPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_DEF_PD_USD + claim.CLM_DEF_PD_RI_USD))   as NetDefensePaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LIT_PD_USD + claim.CLM_LIT_PD_RI_USD))   as NetLitigationPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LEG_PD_USD + claim.CLM_LEG_PD_RI_USD))   as NetLegalPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SAL_PD_USD + claim.CLM_SAL_PD_RI_USD))   as NetSalvagePaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SUB_PD_USD + claim.CLM_SUB_PD_RI_USD))   as NetSubrogationPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_IND_RES_USD))  as GrossIndemnityRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_EXP_RES_USD))  as GrossExpenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_ALAE_RES_USD)) as GrossALAERsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_DEF_RES_USD))  as GrossDefenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LIT_RES_USD))  as GrossLitigationRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LEG_RES_USD))  as GrossLegalRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SAL_RES_USD))  as GrossSalvageRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SUB_RES_USD))  as GrossSubrogationRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_IND_RES_USD + claim.CLM_IND_RES_RI_USD))   as NetIndemnityRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_EXP_RES_USD + claim.CLM_EXP_RES_RI_USD))   as NetExpenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_ALAE_RES_USD + claim.CLM_ALAE_RES_RI_USD)) as NetALAERsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_DEF_RES_USD + claim.CLM_DEF_RES_RI_USD))   as NetDefenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LIT_RES_USD + claim.CLM_LIT_RES_RI_USD))   as NetLitigationRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LEG_RES_USD + claim.CLM_LEG_RES_RI_USD))   as NetLegalRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SAL_RES_USD + claim.CLM_SAL_RES_RI_USD))   as NetSalvageRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SUB_RES_USD + claim.CLM_SUB_RES_RI_USD))   as NetSubrogationRsrv,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.DEF_DED_PD,0.00))) as DefenseDeductiblePaid,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.DEF_DED_RES,0.00))) as DefenseDeductibleReserve,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.DEF_DED_RECOVERED,0.00))) as DefenseDeductibleRecovered,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.IND_DED_PD,0.00))) as IndemnityDeductiblePaid,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.IND_DED_RES,0.00))) as IndemnityDeductibleReserve,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.IND_DED_RECOVERED,0.00))) as IndemnityDeductibleRecovered,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.LAE_RECOVERED,0.00))) as LAERecovered,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.IND_OTHER_RECOVERED,0.00))) as IndemnityOtherRecovered,
      0.00 as GrossIndExpPaid,
      0.00 as GrossALAEDefLegLitPaid,
      0.00 as GrossSalSubPaid,
      0.00 as TotalGrossPaid,
      CONVERT(decimal(38,2),SUM(claim.CLM_IND_PD_RI_USD+claim.CLM_EXP_PD_RI_USD+claim.CLM_ALAE_PD_RI_USD+claim.CLM_DEF_PD_RI_USD+claim.CLM_LIT_PD_RI_USD+claim.CLM_LEG_PD_RI_USD+claim.CLM_SAL_PD_RI_USD+claim.CLM_SUB_PD_RI_USD) ) as RecoveryAmount,
      0.00 as TotalNetPaid,
      0.00 as NetIndExpPaid,
      0.00 as NetALAEDefLegLitPaid,
      0.00 as NetSalSubPaid,
      0 as ClaimAge, 
      NULL as OpenClaimFlag,
      1 as TransactionFlag,
      0 as SummaryFlag,
      0 as ClaimOpenedFlag,
      0 as ClaimClosedFlag,
      0 as ClaimPendingFlag,
      0 as PaymentFlag, 
      CASE WHEN claim.CLAIM_SOURCE = 'iVOS' and claim.Reporting_Date < '2008-10-20' THEN 1 ELSE  0 END as LegacyFlag,
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      SUBSTRING(IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded'),1,255) as ActionSeverityCode,
      MAX(pol.Limit_USD) as PolicyLimit_USD,
      MAX(pol.Attach_USD) as PolicyAttach_USD
   FROM EDW_Staging.dbo.dash_Direct_Claims_Final_New AS claim 

      -- get policy level dimension members
      INNER JOIN policydetail pol
         ON claim.PLCY_NBR = pol.PolicyNumber COLLATE Latin1_General_CI_AI
 
      -- get recent claim data only (as defined in BuildParameters)	
      WHERE YEAR(claim.Reporting_Date) >= @StartYear
   --
   GROUP BY claim.Reporting_Date,
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR, 
      claim.CLM_MSTR_REF, 
      claim.DT_LOSS_FROM, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'), 
      ISNULL(claim.LOSS_CAUSE_NAME, ''), 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'), 
      ISNULL(claim.ACTN_CD, 'Not Coded'), 
      ISNULL(claim.CLAIM_SOURCE, ''),
      ISNULL(claim.ASSRD_NAME, ''), 
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      ISNULL(claim.PROD_CD, 'Not Coded'),
      ISNULL(claim.PROD_NAME, 'Not Coded'),
      ISNULL(claim.LOSS_CAUSE_CD, ''),
      ISNULL(claim.LOSS_AREA_CD, ''),
      ISNULL(claim.LOSS_AREA_NAME, ''),
      claim.ADVSD_DT,
      claim.TXN_DT,
      claim.PAYEE_NAME,
      ISNULL(claim.CLM_USR_NAME, 'Not Coded'),
      claim.ATTACHMENT_DT,
      ISNULL(claim.CLM_CLOSED_DATE,'01-01-2099'),
      CASE WHEN claim.CLAIM_SOURCE = 'iVOS' and claim.Reporting_Date < '2008-10-20' THEN 1 ELSE  0 END,
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded')


   /*
    * 
    * Step 6 - Load all Genius/Darwin Claim Reserve Data from before Dashboard inception
    *
    */
      
   INSERT INTO claimdetail (
      Period,
      Segment,
      Region,
      Office,
      BusinessType,
      LineOfBusiness,
      PolicyNumber,
      ClaimMasterRef,
      LossFromDate,
      ClaimStatus,
      Level1CatCode,
      Level1CatName,
      CauseofLossName,
      ClaimHandler,
      ActionCode,
      ClaimReserveUSD,
      ClaimPaidUSD,
      ClaimType,
      PolicySource,
      ClaimSource,
      Assured,
      Claimant,
      SeverityCode,
      NetClaimReserveUSD,
      NetClaimPaidUSD,
      ProductCode,
      Product,
      CauseOfLossCode,
      LossAreaCode,
      LossAreaName,
      AdvisedDate,
      TransactionDate,
      PayeeName,
      ClaimsUserName,
      ClaimsAttachmentDate,
      ClaimsClosedDate,
      GrossLossALAEIncurred,
      GrossLossIncurred,
      GrossExpenseIncurred,
      GrossSalSubIncurred,
      NetLossALAEIncurred,
      NetLossIncurred,
      NetExpenseIncurred,
      NetSalSubIncurred,
      GrossIndemnityPaid,
      GrossExpensePaid,
      GrossALAEPaid,
      GrossDefensePaid,
      GrossLitigationPaid,
      GrossLegalPaid,
      GrossSalvagePaid,
      GrossSubrogationPaid,
      NetIndemnityPaid,
      NetExpensePaid,
      NetALAEPaid,
      NetDefensePaid,
      NetLitigationPaid,
      NetLegalPaid,
      NetSalvagePaid,
      NetSubrogationPaid,
      GrossIndemnityRsrv,
      GrossExpenseRsrv,
      GrossALAERsrv,
      GrossDefenseRsrv,
      GrossLitigationRsrv,
      GrossLegalRsrv,
      GrossSalvageRsrv,
      GrossSubrogationRsrv,
      NetIndemnityRsrv,
      NetExpenseRsrv,
      NetALAERsrv,
      NetDefenseRsrv,
      NetLitigationRsrv,
      NetLegalRsrv,
      NetSalvageRsrv,
      NetSubrogationRsrv,
      DefenseDeductiblePaid,
      DefenseDeductibleReserve,
      DefenseDeductibleRecovered,
      IndemnityDeductiblePaid,
      IndemnityDeductibleReserve,
      IndemnityDeductibleRecovered,
      LAERecovered,
      IndemnityOtherRecovered,
      GrossIndExpPaid,
      GrossALAEDefLegLitPaid,
      GrossSalSubPaid,
      TotalGrossPaid,
      RecoveryAmount,
      TotalNetPaid,
      NetIndExpPaid,
      NetALAEDefLegLitPaid,
      NetSalSubPaid,
      ClaimAge,
      OpenClaimFlag,
      TransactionFlag,
      SummaryFlag,
      ClaimOpenedFlag,
      ClaimClosedFlag,
      ClaimPendingFlag,
      PaymentFlag, 
      LegacyFlag,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      ActionSeverityCode,
      PolicyLimit_USD,
      PolicyAttach_USD)
   SELECT CONVERT(varchar(4),@StartYear) + '001' AS Period, 
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR AS PolicyNumber, 
      claim.CLM_MSTR_REF AS ClaimMasterRef, 
      claim.DT_LOSS_FROM AS LossFromDate, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus, 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded') AS Level1CatCode, 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded') AS Level1CatName, 
      ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName, 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') AS ClaimHandler,  
      ISNULL(claim.ACTN_CD, 'Not Coded') as ActionCode,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_RES_USD,0.00))) AS ClaimReserveUSD,
      0.00 AS ClaimPaidUSD,
      'Not Coded' as ClaimType, 
      'Genius' AS PolicySource,
      ISNULL(claim.CLAIM_SOURCE, '') as ClaimSource,
      ISNULL(claim.ASSRD_NAME, ''),
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_RES_NET_USD,0.00))) AS NetClaimReserveUSD,
      0.00 AS NetClaimPaidUSD,
      -- Dashboard 2011:
      ISNULL(claim.PROD_CD, 'Not Coded') as ProductCode,
      ISNULL(claim.PROD_NAME, 'Not Coded') as Product,
      ISNULL(claim.LOSS_CAUSE_CD, '') as CauseOfLossCode,
      ISNULL(claim.LOSS_AREA_CD, '') as LossAreaCode,
      ISNULL(claim.LOSS_AREA_NAME, '') as LossAreaName,
      claim.ADVSD_DT as AdvisedDate,
      claim.TXN_DT as TransactionDate,
      claim.PAYEE_NAME as PayeeName,
      ISNULL(claim.CLM_USR_NAME, 'Not Coded') as ClaimsUserName,
      claim.ATTACHMENT_DT as ClaimsAttachmentDate,
      ISNULL(claim.CLM_CLOSED_DATE,'01-01-2099') as ClaimsClosedDate,
      0.00 as GrossLossALAEIncurred,
      0.00 as GrossLossIncurred,
      0.00 as GrossExpenseIncurred,
      0.00 as GrossSalSubIncurred,
      0.00 as NetLossALAEIncurred,
      0.00 as NetLossIncurred,
      0.00 as NetExpenseIncurred,
      0.00 as NetSalSubIncurred,
      0.00 as GrossIndemnityPaid,
      0.00 as GrossExpensePaid,
      0.00 as GrossALAEPaid,
      0.00 as GrossDefensePaid,
      0.00 as GrossLitigationPaid,
      0.00 as GrossLegalPaid,
      0.00 as GrossSalvagePaid,
      0.00 as GrossSubrogationPaid,
      0.00 as NetIndemnityPaid,
      0.00 as NetExpensePaid,
      0.00 as NetALAEPaid,
      0.00 as NetDefensePaid,
      0.00 as NetLitigationPaid,
      0.00 as NetLegalPaid,
      0.00 as NetSalvagePaid,
      0.00 as NetSubrogationPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_IND_RES_USD))  as GrossIndemnityRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_EXP_RES_USD))  as GrossExpenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_ALAE_RES_USD)) as GrossALAERsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_DEF_RES_USD))  as GrossDefenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LIT_RES_USD))  as GrossLitigationRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LEG_RES_USD))  as GrossLegalRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SAL_RES_USD))  as GrossSalvageRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SUB_RES_USD))  as GrossSubrogationRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_IND_RES_USD + claim.CLM_IND_RES_RI_USD))   as NetIndemnityRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_EXP_RES_USD + claim.CLM_EXP_RES_RI_USD))   as NetExpenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_ALAE_RES_USD + claim.CLM_ALAE_RES_RI_USD)) as NetALAERsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_DEF_RES_USD + claim.CLM_DEF_RES_RI_USD))   as NetDefenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LIT_RES_USD + claim.CLM_LIT_RES_RI_USD))   as NetLitigationRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LEG_RES_USD + claim.CLM_LEG_RES_RI_USD))   as NetLegalRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SAL_RES_USD + claim.CLM_SAL_RES_RI_USD))   as NetSalvageRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SUB_RES_USD + claim.CLM_SUB_RES_RI_USD))   as NetSubrogationRsrv,
      0.00 as DefenseDeductiblePaid,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.DEF_DED_RES,0.00))) as DefenseDeductibleReserve,
      0.00 as DefenseDeductibleRecovered,
      0.00 as IndemnityDeductiblePaid,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.IND_DED_RES,0.00))) as IndemnityDeductibleReserve,
      0.00 as IndemnityDeductibleRecovered,
      0.00 as LAERecovered,
      0.00 as IndemnityOtherRecovered,
      0.00 as GrossIndExpPaid,
      0.00 as GrossALAEDefLegLitPaid,
      0.00 as GrossSalSubPaid,
      0.00 as TotalGrossPaid,
      0.00 as RecoveryAmount,
      0.00 as TotalNetPaid,
      0.00 as NetIndExpPaid,
      0.00 as NetALAEDefLegLitPaid,
      0.00 as NetSalSubPaid,
      0 as ClaimAge, 
      NULL as OpenClaimFlag,
      1 as TransactionFlag,
      0 as SummaryFlag,
      0 as ClaimOpenedFlag,
      0 as ClaimClosedFlag,
      0 as ClaimPendingFlag,
      0 as PaymentFlag,
      1 as LegacyFlag, 
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      SUBSTRING(IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded'),1,255) as ActionSeverityCode,
      MAX(pol.Limit_USD) as PolicyLimit_USD,
      MAX(pol.Attach_USD) as PolicyAttach_USD
   FROM EDW_Staging.dbo.dash_Direct_Claims_Final_New AS claim 

      -- get policy level dimension members
      INNER JOIN policydetail pol
         ON claim.PLCY_NBR = pol.PolicyNumber COLLATE Latin1_General_CI_AI
 
      -- pre-Dashboard reserve data only (as defined in BuildParameters)	
      WHERE YEAR(claim.Reporting_Date) < 2007
         AND (claim.CLM_RES_USD <> 0.00 Or claim.CLM_RES_NET_USD <> 0)
   --
   GROUP BY pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR, 
      claim.CLM_MSTR_REF, 
      claim.DT_LOSS_FROM, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'), 
      ISNULL(claim.LOSS_CAUSE_NAME, ''), 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'), 
      ISNULL(claim.ACTN_CD, 'Not Coded'), 
      ISNULL(claim.CLAIM_SOURCE, ''),
      ISNULL(claim.ASSRD_NAME, ''), 
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      ISNULL(claim.PROD_CD, 'Not Coded'),
      ISNULL(claim.PROD_NAME, 'Not Coded'),
      ISNULL(claim.LOSS_CAUSE_CD, ''),
      ISNULL(claim.LOSS_AREA_CD, ''),
      ISNULL(claim.LOSS_AREA_NAME, ''),
      claim.ADVSD_DT,
      claim.TXN_DT,
      claim.PAYEE_NAME,
      ISNULL(claim.CLM_USR_NAME, 'Not Coded'),
      claim.ATTACHMENT_DT,
      ISNULL(claim.CLM_CLOSED_DATE,'01-01-2099'),
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded')

   /*
    * 
    * Step 7 - Derive open/closed status for Genius/Darwin Claim Data
    *
    */
    
   UPDATE  claimdetail
      SET OpenClaimFlag = 1
   -- class open/closed based on claim status
   WHERE ClaimStatus NOT IN ('Closed','Finalised') AND OpenClaimFlag is NULL


   UPDATE  claimdetail
      SET OpenClaimFlag = 0
   -- class open/closed based on claim status
   WHERE ClaimStatus IN ('Closed','Finalised') AND OpenClaimFlag is NULL
    

      
   /*
    * 
    * Step 8 - Load all TIRS Claim data from the last 5 years
    *
    */
 
      
   INSERT INTO claimdetail (
      Period,
      Segment,
      Region,
      Office,
      BusinessType,
      LineOfBusiness,
      PolicyNumber,
      ClaimMasterRef,
      LossFromDate,
      ClaimStatus,
      Level1CatCode,
      Level1CatName,
      CauseofLossName,
      ClaimHandler,
      ActionCode,
      ClaimReserveUSD,
      ClaimPaidUSD,
      ClaimType,
      PolicySource,
      ClaimSource,
      Assured,
      Claimant,
      SeverityCode,
      NetClaimReserveUSD,
      NetClaimPaidUSD,
      ProductCode,
      Product,
      CauseOfLossCode,
      LossAreaCode,
      LossAreaName,
      AdvisedDate,
      TransactionDate,
      PayeeName,
      ClaimsUserName,
      ClaimsAttachmentDate,
      ClaimsClosedDate,
      GrossLossALAEIncurred,
      GrossLossIncurred,
      GrossExpenseIncurred,
      GrossSalSubIncurred,
      NetLossALAEIncurred,
      NetLossIncurred,
      NetExpenseIncurred,
      NetSalSubIncurred,
      GrossIndemnityPaid,
      GrossExpensePaid,
      GrossALAEPaid,
      GrossDefensePaid,
      GrossLitigationPaid,
      GrossLegalPaid,
      GrossSalvagePaid,
      GrossSubrogationPaid,
      NetIndemnityPaid,
      NetExpensePaid,
      NetALAEPaid,
      NetDefensePaid,
      NetLitigationPaid,
      NetLegalPaid,
      NetSalvagePaid,
      NetSubrogationPaid,
      GrossIndemnityRsrv,
      GrossExpenseRsrv,
      GrossALAERsrv,
      GrossDefenseRsrv,
      GrossLitigationRsrv,
      GrossLegalRsrv,
      GrossSalvageRsrv,
      GrossSubrogationRsrv,
      NetIndemnityRsrv,
      NetExpenseRsrv,
      NetALAERsrv,
      NetDefenseRsrv,
      NetLitigationRsrv,
      NetLegalRsrv,
      NetSalvageRsrv,
      NetSubrogationRsrv,
      DefenseDeductiblePaid,
      DefenseDeductibleReserve,
      DefenseDeductibleRecovered,
      IndemnityDeductiblePaid,
      IndemnityDeductibleReserve,
      IndemnityDeductibleRecovered,
      LAERecovered,
      IndemnityOtherRecovered,
      GrossIndExpPaid,
      GrossALAEDefLegLitPaid,
      GrossSalSubPaid,
      TotalGrossPaid,
      RecoveryAmount,
      TotalNetPaid,
      NetIndExpPaid,
      NetALAEDefLegLitPaid,
      NetSalSubPaid,
      ClaimAge,
      OpenClaimFlag,
      TransactionFlag,
      SummaryFlag,
      ClaimOpenedFlag,
      ClaimClosedFlag,
      ClaimPendingFlag,
      PaymentFlag, 
      LegacyFlag,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      ActionSeverityCode,
      PolicyLimit_USD,
      PolicyAttach_USD)
   SELECT CONVERT(varchar(4),YEAR(claim.Reporting_Date)) + RIGHT('000' + CONVERT(varchar(2),MONTH(claim.Reporting_Date)),3) AS Period, 
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR AS PolicyNumber, 
      claim.CLM_MSTR_REF AS ClaimMasterRef, 
      claim.DT_LOSS_FROM AS LossFromDate, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus, 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded') AS Level1CatCode, 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded') AS Level1CatName, 
      ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName, 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') AS ClaimHandler,  
      ISNULL(claim.ACTN_CD, 'Not Coded') as ActionCode,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_RES_USD,0.00))) AS ClaimReserveUSD,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_PD_USD,0.00))) AS ClaimPaidUSD,
      'Not Coded' as ClaimType, 
      'TIRS' AS PolicySource,
      ISNULL(claim.CLAIM_SOURCE, '') as ClaimSource,
      SUBSTRING(ISNULL(claim.ASSRD_NAME, ''),1,50),
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_RES_NET_USD,0.00))) AS NetClaimReserveUSD,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_PD_NET_USD,0.00))) AS NetClaimPaidUSD,
      -- Dashboard 2011:
      ISNULL(claim.PROD_CD, 'Not Coded') as ProductCode,
      SUBSTRING(ISNULL(claim.PROD_NAME, 'Not Coded'),1,50) as Product,
      ISNULL(claim.LOSS_CAUSE_CD, '') as CauseOfLossCode,
      ISNULL(claim.LOSS_AREA_CD, '') as LossAreaCode,
      ISNULL(claim.LOSS_AREA_NAME, '') as LossAreaName,
      claim.ADVSD_DT as AdvisedDate,
      claim.TXN_DT as TransactionDate,
      claim.PAYEE_NAME as PayeeName,
      ISNULL(claim.CLM_USR_NAME, 'Not Coded') as ClaimsUserName,
      claim.ATTACHMENT_DT as ClaimsAttachmentDate,
      ISNULL(claim.CLM_CLOSED_DATE,'01-01-2099') as ClaimsClosedDate,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_INCURRED,0.00))) as GrossLossALAEIncurred,
      CONVERT(decimal(38,2), SUM(claim.CLM_IND_PD_USD+claim.CLM_EXP_PD_USD+claim.CLM_IND_RES_USD+claim.CLM_EXP_RES_USD)) as GrossLossIncurred,
      CONVERT(decimal(38,2), SUM(claim.CLM_DEF_PD_USD+claim.CLM_ALAE_PD_USD+claim.CLM_LIT_PD_USD+claim.CLM_LEG_PD_USD+claim.CLM_DEF_RES_USD+claim.CLM_ALAE_RES_USD+claim.CLM_LIT_RES_USD+claim.CLM_LEG_RES_USD)) as GrossExpenseIncurred,
      CONVERT(decimal(38,2), SUM(claim.CLM_SAL_PD_USD+claim.CLM_SUB_PD_USD+claim.CLM_SAL_RES_USD+claim.CLM_SUB_RES_USD)) as GrossSalSubIncurred,
      0.00 as NetLossALAEIncurred,
      0.00 as NetLossIncurred,
      0.00 as NetExpenseIncurred,
      0.00 as NetSalSubIncurred,
      CONVERT(decimal(38, 2), SUM(claim.CLM_IND_PD_USD))  as GrossIndemnityPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_EXP_PD_USD))  as GrossExpensePaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_ALAE_PD_USD)) as GrossALAEPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_DEF_PD_USD))  as GrossDefensePaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LIT_PD_USD))  as GrossLitigationPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LEG_PD_USD))  as GrossLegalPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SAL_PD_USD))  as GrossSalvagePaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SUB_PD_USD))  as GrossSubrogationPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_IND_PD_USD + claim.CLM_IND_PD_RI_USD))   as NetIndemnityPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_EXP_PD_USD + claim.CLM_EXP_PD_RI_USD))   as NetExpensePaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_ALAE_PD_USD + claim.CLM_ALAE_PD_RI_USD)) as NetALAEPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_DEF_PD_USD + claim.CLM_DEF_PD_RI_USD))   as NetDefensePaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LIT_PD_USD + claim.CLM_LIT_PD_RI_USD))   as NetLitigationPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LEG_PD_USD + claim.CLM_LEG_PD_RI_USD))   as NetLegalPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SAL_PD_USD + claim.CLM_SAL_PD_RI_USD))   as NetSalvagePaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SUB_PD_USD + claim.CLM_SUB_PD_RI_USD))   as NetSubrogationPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_IND_RES_USD))  as GrossIndemnityRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_EXP_RES_USD))  as GrossExpenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_ALAE_RES_USD)) as GrossALAERsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_DEF_RES_USD))  as GrossDefenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LIT_RES_USD))  as GrossLitigationRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LEG_RES_USD))  as GrossLegalRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SAL_RES_USD))  as GrossSalvageRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SUB_RES_USD))  as GrossSubrogationRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_IND_RES_USD + claim.CLM_IND_RES_RI_USD))   as NetIndemnityRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_EXP_RES_USD + claim.CLM_EXP_RES_RI_USD))   as NetExpenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_ALAE_RES_USD + claim.CLM_ALAE_RES_RI_USD)) as NetALAERsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_DEF_RES_USD + claim.CLM_DEF_RES_RI_USD))   as NetDefenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LIT_RES_USD + claim.CLM_LIT_RES_RI_USD))   as NetLitigationRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LEG_RES_USD + claim.CLM_LEG_RES_RI_USD))   as NetLegalRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SAL_RES_USD + claim.CLM_SAL_RES_RI_USD))   as NetSalvageRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SUB_RES_USD + claim.CLM_SUB_RES_RI_USD))   as NetSubrogationRsrv,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.DEF_DED_PD,0.00))) as DefenseDeductiblePaid,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.DEF_DED_RES,0.00))) as DefenseDeductibleReserve,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.DEF_DED_RECOVERED,0.00))) as DefenseDeductibleRecovered,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.IND_DED_PD,0.00))) as IndemnityDeductiblePaid,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.IND_DED_RES,0.00))) as IndemnityDeductibleReserve,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.IND_DED_RECOVERED,0.00))) as IndemnityDeductibleRecovered,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.LAE_RECOVERED,0.00))) as LAERecovered,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.IND_OTHER_RECOVERED,0.00))) as IndemnityOtherRecovered,
      0.00 as GrossIndExpPaid,
      0.00 as GrossALAEDefLegLitPaid,
      0.00 as GrossSalSubPaid,
      0.00 as TotalGrossPaid,
      CONVERT(decimal(38,2),SUM(claim.CLM_IND_PD_RI_USD+claim.CLM_EXP_PD_RI_USD+claim.CLM_ALAE_PD_RI_USD+claim.CLM_DEF_PD_RI_USD+claim.CLM_LIT_PD_RI_USD+claim.CLM_LEG_PD_RI_USD+claim.CLM_SAL_PD_RI_USD+claim.CLM_SUB_PD_RI_USD) ) as RecoveryAmount,
      0.00 as TotalNetPaid,
      0.00 as NetIndExpPaid,
      0.00 as NetALAEDefLegLitPaid,
      0.00 as NetSalSubPaid,
      0 as ClaimAge, 
      NULL as OpenClaimFlag,
      1 as TransactionFlag,
      0 as SummaryFlag,
      0 as ClaimOpenedFlag,
      0 as ClaimClosedFlag,
      0 as ClaimPendingFlag,
      0 as PaymentFlag, 
      0 as LegacyFlag,
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      SUBSTRING(IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded'),1,255) as ActionSeverityCode,
      MAX(pol.Limit_USD) as PolicyLimit_USD,
      MAX(pol.Attach_USD) as PolicyAttach_USD
   FROM EDW_Staging.dbo.dash_TIRS_Claims_Final_New AS claim 

      -- get policy level dimension members
      INNER JOIN policydetail pol
         ON claim.PLCY_NBR = pol.PolicyNumber COLLATE Latin1_General_CI_AI
 
      -- get recent claim data only (as defined in BuildParameters)	
      WHERE YEAR(claim.Reporting_Date) >= @StartYear
   --
   GROUP BY claim.Reporting_Date,
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR, 
      claim.CLM_MSTR_REF, 
      claim.DT_LOSS_FROM, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'), 
      ISNULL(claim.LOSS_CAUSE_NAME, ''), 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'), 
      ISNULL(claim.ACTN_CD, 'Not Coded'), 
      ISNULL(claim.CLAIM_SOURCE, ''),
      ISNULL(claim.ASSRD_NAME, ''), 
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      ISNULL(claim.PROD_CD, 'Not Coded'),
      ISNULL(claim.PROD_NAME, 'Not Coded'),
      ISNULL(claim.LOSS_CAUSE_CD, ''),
      ISNULL(claim.LOSS_AREA_CD, ''),
      ISNULL(claim.LOSS_AREA_NAME, ''),
      claim.ADVSD_DT,
      claim.TXN_DT,
      claim.PAYEE_NAME,
      ISNULL(claim.CLM_USR_NAME, 'Not Coded'),
      claim.ATTACHMENT_DT,
      ISNULL(claim.CLM_CLOSED_DATE,'01-01-2099'),
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded')


   /*
    * 
    * Step 9 - Load all TIRS Claim Reserve Data from before Dashboard inception
    *
    */
      
   INSERT INTO claimdetail (
      Period,
      Segment,
      Region,
      Office,
      BusinessType,
      LineOfBusiness,
      PolicyNumber,
      ClaimMasterRef,
      LossFromDate,
      ClaimStatus,
      Level1CatCode,
      Level1CatName,
      CauseofLossName,
      ClaimHandler,
      ActionCode,
      ClaimReserveUSD,
      ClaimPaidUSD,
      ClaimType,
      PolicySource,
      ClaimSource,
      Assured,
      Claimant,
      SeverityCode,
      NetClaimReserveUSD,
      NetClaimPaidUSD,
      ProductCode,
      Product,
      CauseOfLossCode,
      LossAreaCode,
      LossAreaName,
      AdvisedDate,
      TransactionDate,
      PayeeName,
      ClaimsUserName,
      ClaimsAttachmentDate,
      ClaimsClosedDate,
      GrossLossALAEIncurred,
      GrossLossIncurred,
      GrossExpenseIncurred,
      GrossSalSubIncurred,
      NetLossALAEIncurred,
      NetLossIncurred,
      NetExpenseIncurred,
      NetSalSubIncurred,
      GrossIndemnityPaid,
      GrossExpensePaid,
      GrossALAEPaid,
      GrossDefensePaid,
      GrossLitigationPaid,
      GrossLegalPaid,
      GrossSalvagePaid,
      GrossSubrogationPaid,
      NetIndemnityPaid,
      NetExpensePaid,
      NetALAEPaid,
      NetDefensePaid,
      NetLitigationPaid,
      NetLegalPaid,
      NetSalvagePaid,
      NetSubrogationPaid,
      GrossIndemnityRsrv,
      GrossExpenseRsrv,
      GrossALAERsrv,
      GrossDefenseRsrv,
      GrossLitigationRsrv,
      GrossLegalRsrv,
      GrossSalvageRsrv,
      GrossSubrogationRsrv,
      NetIndemnityRsrv,
      NetExpenseRsrv,
      NetALAERsrv,
      NetDefenseRsrv,
      NetLitigationRsrv,
      NetLegalRsrv,
      NetSalvageRsrv,
      NetSubrogationRsrv,
      DefenseDeductiblePaid,
      DefenseDeductibleReserve,
      DefenseDeductibleRecovered,
      IndemnityDeductiblePaid,
      IndemnityDeductibleReserve,
      IndemnityDeductibleRecovered,
      LAERecovered,
      IndemnityOtherRecovered,
      GrossIndExpPaid,
      GrossALAEDefLegLitPaid,
      GrossSalSubPaid,
      TotalGrossPaid,
      RecoveryAmount,
      TotalNetPaid,
      NetIndExpPaid,
      NetALAEDefLegLitPaid,
      NetSalSubPaid,
      ClaimAge,
      OpenClaimFlag,
      TransactionFlag,
      SummaryFlag,
      ClaimOpenedFlag,
      ClaimClosedFlag,
      ClaimPendingFlag,
      PaymentFlag, 
      LegacyFlag,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      ActionSeverityCode,
      PolicyLimit_USD,
      PolicyAttach_USD)
   SELECT CONVERT(varchar(4),@StartYear) + '001' AS Period, 
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR AS PolicyNumber, 
      claim.CLM_MSTR_REF AS ClaimMasterRef, 
      claim.DT_LOSS_FROM AS LossFromDate, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus, 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded') AS Level1CatCode, 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded') AS Level1CatName, 
      ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName, 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') AS ClaimHandler,  
      ISNULL(claim.ACTN_CD, 'Not Coded') as ActionCode,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_RES_USD,0.00))) AS ClaimReserveUSD,
      0.00 AS ClaimPaidUSD,
      'Not Coded' as ClaimType, 
      'TIRS' AS PolicySource,
      ISNULL(claim.CLAIM_SOURCE, '') as ClaimSource,
      SUBSTRING(ISNULL(claim.ASSRD_NAME, ''),1,50),
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.CLM_RES_NET_USD,0.00))) AS NetClaimReserveUSD,
      0.00 AS NetClaimPaidUSD,
      -- Dashboard 2011:
      ISNULL(claim.PROD_CD, 'Not Coded') as ProductCode,
      SUBSTRING(ISNULL(claim.PROD_NAME, 'Not Coded'),1,50) as Product,
      ISNULL(claim.LOSS_CAUSE_CD, '') as CauseOfLossCode,
      ISNULL(claim.LOSS_AREA_CD, '') as LossAreaCode,
      ISNULL(claim.LOSS_AREA_NAME, '') as LossAreaName,
      claim.ADVSD_DT as AdvisedDate,
      claim.TXN_DT as TransactionDate,
      claim.PAYEE_NAME as PayeeName,
      ISNULL(claim.CLM_USR_NAME, 'Not Coded') as ClaimsUserName,
      claim.ATTACHMENT_DT as ClaimsAttachmentDate,
      ISNULL(claim.CLM_CLOSED_DATE,'01-01-2099') as ClaimsClosedDate,
      0.00 as GrossLossALAEIncurred,
      0.00 as GrossLossIncurred,
      0.00 as GrossExpenseIncurred,
      0.00 as GrossSalSubIncurred,
      0.00 as NetLossALAEIncurred,
      0.00 as NetLossIncurred,
      0.00 as NetExpenseIncurred,
      0.00 as NetSalSubIncurred,
      0.00 as GrossIndemnityPaid,
      0.00 as GrossExpensePaid,
      0.00 as GrossALAEPaid,
      0.00 as GrossDefensePaid,
      0.00 as GrossLitigationPaid,
      0.00 as GrossLegalPaid,
      0.00 as GrossSalvagePaid,
      0.00 as GrossSubrogationPaid,
      0.00 as NetIndemnityPaid,
      0.00 as NetExpensePaid,
      0.00 as NetALAEPaid,
      0.00 as NetDefensePaid,
      0.00 as NetLitigationPaid,
      0.00 as NetLegalPaid,
      0.00 as NetSalvagePaid,
      0.00 as NetSubrogationPaid,
      CONVERT(decimal(38, 2), SUM(claim.CLM_IND_RES_USD))  as GrossIndemnityRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_EXP_RES_USD))  as GrossExpenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_ALAE_RES_USD)) as GrossALAERsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_DEF_RES_USD))  as GrossDefenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LIT_RES_USD))  as GrossLitigationRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LEG_RES_USD))  as GrossLegalRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SAL_RES_USD))  as GrossSalvageRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SUB_RES_USD))  as GrossSubrogationRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_IND_RES_USD + claim.CLM_IND_RES_RI_USD))   as NetIndemnityRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_EXP_RES_USD + claim.CLM_EXP_RES_RI_USD))   as NetExpenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_ALAE_RES_USD + claim.CLM_ALAE_RES_RI_USD)) as NetALAERsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_DEF_RES_USD + claim.CLM_DEF_RES_RI_USD))   as NetDefenseRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LIT_RES_USD + claim.CLM_LIT_RES_RI_USD))   as NetLitigationRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_LEG_RES_USD + claim.CLM_LEG_RES_RI_USD))   as NetLegalRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SAL_RES_USD + claim.CLM_SAL_RES_RI_USD))   as NetSalvageRsrv,
      CONVERT(decimal(38, 2), SUM(claim.CLM_SUB_RES_USD + claim.CLM_SUB_RES_RI_USD))   as NetSubrogationRsrv,
      0.00 as DefenseDeductiblePaid,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.DEF_DED_RES,0.00))) as DefenseDeductibleReserve,
      0.00 as DefenseDeductibleRecovered,
      0.00 as IndemnityDeductiblePaid,
      CONVERT(decimal(38, 2), SUM(ISNULL(claim.IND_DED_RES,0.00))) as IndemnityDeductibleReserve,
      0.00 as IndemnityDeductibleRecovered,
      0.00 as LAERecovered,
      0.00 as IndemnityOtherRecovered,
      0.00 as GrossIndExpPaid,
      0.00 as GrossALAEDefLegLitPaid,
      0.00 as GrossSalSubPaid,
      0.00 as TotalGrossPaid,
      0.00 as RecoveryAmount,
      0.00 as TotalNetPaid,
      0.00 as NetIndExpPaid,
      0.00 as NetALAEDefLegLitPaid,
      0.00 as NetSalSubPaid,
      0 as ClaimAge, 
      NULL as OpenClaimFlag,
      1 as TransactionFlag,
      0 as SummaryFlag,
      0 as ClaimOpenedFlag,
      0 as ClaimClosedFlag,
      0 as ClaimPendingFlag,
      0 as PaymentFlag, 
      1 as LegacyFlag,
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      SUBSTRING(IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded'),1,255) as ActionSeverityCode,
      MAX(pol.Limit_USD) as PolicyLimit_USD,
      MAX(pol.Attach_USD) as PolicyAttach_USD
   FROM EDW_Staging.dbo.dash_TIRS_Claims_Final_New AS claim 

      -- get policy level dimension members
      INNER JOIN policydetail pol
         ON claim.PLCY_NBR = pol.PolicyNumber COLLATE Latin1_General_CI_AI
 
      -- pre-Dashboard reserve data only (as defined in BuildParameters)	
      WHERE YEAR(claim.Reporting_Date) < 2007
         AND (claim.CLM_RES_USD <> 0.00 Or claim.CLM_RES_NET_USD <> 0)
   --
   GROUP BY pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR, 
      claim.CLM_MSTR_REF, 
      claim.DT_LOSS_FROM, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'), 
      ISNULL(claim.LOSS_CAUSE_NAME, ''), 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'), 
      ISNULL(claim.ACTN_CD, 'Not Coded'), 
      ISNULL(claim.CLAIM_SOURCE, ''),
      ISNULL(claim.ASSRD_NAME, ''), 
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      ISNULL(claim.PROD_CD, 'Not Coded'),
      ISNULL(claim.PROD_NAME, 'Not Coded'),
      ISNULL(claim.LOSS_CAUSE_CD, ''),
      ISNULL(claim.LOSS_AREA_CD, ''),
      ISNULL(claim.LOSS_AREA_NAME, ''),
      claim.ADVSD_DT,
      claim.TXN_DT,
      claim.PAYEE_NAME,
      ISNULL(claim.CLM_USR_NAME, 'Not Coded'),
      claim.ATTACHMENT_DT,
      ISNULL(claim.CLM_CLOSED_DATE,'01-01-2099'),
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded')



   /*
    * 
    * Step 10 - Derive open/closed status for TIRS Claim Data
    *
    */

   UPDATE claimdetail
      SET OpenClaimFlag = 1
   -- class open/closed based on claim status
   WHERE ClaimStatus = 'Open' AND OpenClaimFlag is NULL

   UPDATE claimdetail
      SET OpenClaimFlag = 0
   -- class open/closed based on claim status
   WHERE ClaimStatus <> 'Open' AND OpenClaimFlag is NULL


   /*
    * 
    * Step 11 - Derive payment flag for all transactions (Genius & TIRS)
    *
    */

   UPDATE  claimdetail
      SET PaymentFlag = 1
   -- identify payments based on $ existence
   WHERE TransactionFlag = 1 and ClaimPaidUSD <> 0
    
 
      
   /*
    * 
    * Step 12 - Derive calculated measure columns for all data sources
    *
    * These are very basic calcs, but this encapsulates the business logic in the back-end:
    *
    */

   UPDATE claimdetail
      SET GrossIndExpPaid = GrossIndemnityPaid + GrossExpensePaid
   --
   UPDATE claimdetail
      SET GrossALAEDefLegLitPaid = GrossALAEPaid + GrossDefensePaid + GrossLegalPaid + GrossLitigationPaid
   --
   UPDATE claimdetail
      SET GrossSalSubPaid = GrossSalvagePaid + GrossSubrogationPaid
   --
   -- sum of above three measures
   UPDATE claimdetail
      SET TotalGrossPaid = GrossIndExpPaid + GrossALAEDefLegLitPaid + GrossSalSubPaid 

   UPDATE claimdetail
      SET TotalNetPaid = TotalGrossPaid + RecoveryAmount

   UPDATE claimdetail
      SET NetIndExpPaid = NetIndemnityPaid + NetExpensePaid
   --
   UPDATE claimdetail
      SET NetALAEDefLegLitPaid = NetALAEPaid + NetDefensePaid + NetLegalPaid + NetLitigationPaid
   --
   UPDATE claimdetail
      SET NetSalSubPaid = NetSalvagePaid + NetSubrogationPaid


   UPDATE claimdetail
      SET NetLossIncurred = NetIndemnityPaid + NetExpensePaid + NetIndemnityRsrv + NetExpenseRsrv
   --
   UPDATE claimdetail
      SET NetExpenseIncurred = NetALAEPaid + NetDefensePaid + NetLegalPaid + NetLitigationPaid + NetALAERsrv + NetDefenseRsrv + NetLegalRsrv + NetLitigationRsrv
   --
   UPDATE claimdetail
      SET NetSalSubIncurred = NetSalvagePaid + NetSubrogationPaid + NetSalvageRsrv + NetSubrogationRsrv
   --
   -- sum of above three measures
   UPDATE claimdetail
      SET NetLossALAEIncurred = NetLossIncurred + NetExpenseIncurred + NetSalSubIncurred
      
   /*
    * 
    * Step 13 - Create summary data for DIRECT claim opening
    *
    */

   INSERT INTO claimdetail(
      Period,
      Segment,
      Region,
      Office,
      BusinessType,
      LineOfBusiness,
      PolicyNumber,
      ClaimMasterRef,
      LossFromDate,
      ClaimStatus,
      Level1CatCode,
      Level1CatName,
      CauseofLossName,
      ClaimHandler,
      ActionCode,
      ClaimReserveUSD,
      ClaimPaidUSD,
      ClaimType,
      PolicySource,
      ClaimSource,
      Assured,
      Claimant,
      SeverityCode,
      NetClaimReserveUSD,
      NetClaimPaidUSD,
      ProductCode,
      Product,
      CauseOfLossCode,
      LossAreaCode,
      LossAreaName,
      AdvisedDate,
      TransactionDate,
      PayeeName,
      ClaimsUserName,
      ClaimsAttachmentDate,
      ClaimsClosedDate,
      GrossLossALAEIncurred,
      GrossLossIncurred,
      GrossExpenseIncurred,
      GrossSalSubIncurred,
      NetLossALAEIncurred,
      NetLossIncurred,
      NetExpenseIncurred,
      NetSalSubIncurred,
      GrossIndemnityPaid,
      GrossExpensePaid,
      GrossALAEPaid,
      GrossDefensePaid,
      GrossLitigationPaid,
      GrossLegalPaid,
      GrossSalvagePaid,
      GrossSubrogationPaid,
      NetIndemnityPaid,
      NetExpensePaid,
      NetALAEPaid,
      NetDefensePaid,
      NetLitigationPaid,
      NetLegalPaid,
      NetSalvagePaid,
      NetSubrogationPaid,
      GrossIndemnityRsrv,
      GrossExpenseRsrv,
      GrossALAERsrv,
      GrossDefenseRsrv,
      GrossLitigationRsrv,
      GrossLegalRsrv,
      GrossSalvageRsrv,
      GrossSubrogationRsrv,
      NetIndemnityRsrv,
      NetExpenseRsrv,
      NetALAERsrv,
      NetDefenseRsrv,
      NetLitigationRsrv,
      NetLegalRsrv,
      NetSalvageRsrv,
      NetSubrogationRsrv,
      DefenseDeductiblePaid,
      DefenseDeductibleReserve,
      DefenseDeductibleRecovered,
      IndemnityDeductiblePaid,
      IndemnityDeductibleReserve,
      IndemnityDeductibleRecovered,
      LAERecovered,
      IndemnityOtherRecovered,
      GrossIndExpPaid,
      GrossALAEDefLegLitPaid,
      GrossSalSubPaid,
      TotalGrossPaid,
      RecoveryAmount,
      TotalNetPaid,
      NetIndExpPaid,
      NetALAEDefLegLitPaid,
      NetSalSubPaid,
      ClaimAge,
      OpenClaimFlag,
      TransactionFlag,
      SummaryFlag,
      ClaimOpenedFlag,
      ClaimClosedFlag,
      ClaimPendingFlag,
      PaymentFlag, 
      LegacyFlag,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      ActionSeverityCode,
      PolicyLimit_USD,
      PolicyAttach_USD)
   SELECT MIN(CONVERT(varchar(4),YEAR(claim.ATTACHMENT_DT)) + RIGHT('000' + CONVERT(varchar(2),MONTH(claim.ATTACHMENT_DT)),3)) AS Period, 
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR AS PolicyNumber, 
      claim.CLM_MSTR_REF AS ClaimMasterRef, 
      MIN(claim.DT_LOSS_FROM) AS LossFromDate, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus, 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded') AS Level1CatCode, 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded') AS Level1CatName, 
      ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName, 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') AS ClaimHandler,  
      ISNULL(claim.ACTN_CD, 'Not Coded') as ActionCode,
      0.00 AS ClaimReserveUSD,
      0.00 AS ClaimPaidUSD,
      'Not Coded' as ClaimType, 
      'Genius' AS PolicySource,
      ISNULL(claim.CLAIM_SOURCE,'') as ClaimSource,
      ISNULL(claim.ASSRD_NAME,''),
      ISNULL(claim.CLAIMANT_NAME,''),
      ISNULL(claim.SEVERITY_CODE,'Not Coded'),
      0.00 AS NetClaimReserveUSD,
      0.00 AS NetClaimPaidUSD,
      -- Dashboard 2011:
      ISNULL(claim.PROD_CD,'Not Coded') as ProductCode,
      ISNULL(claim.PROD_NAME,'Not Coded') as Product,
      ISNULL(claim.LOSS_CAUSE_CD,'') as CauseOfLossCode,
      ISNULL(claim.LOSS_AREA_CD,'') as LossAreaCode,
      ISNULL(claim.LOSS_AREA_NAME,'') as LossAreaName,
      MIN(claim.ADVSD_DT) as AdvisedDate,
      '01/01/1900' as TransactionDate,
      'Not Coded' as PayeeName,
      ISNULL(claim.CLM_CREATOR,'Not Coded') as ClaimsUserName,
      MIN(claim.ATTACHMENT_DT) as ClaimsAttachmentDate,
      MIN(ISNULL(claim.CLM_CLOSED_DATE,'01-01-2099')) as ClaimsClosedDate,
      0.00 as GrossLossALAEIncurred,
      0.00 as GrossLossIncurred,
      0.00 as GrossExpenseIncurred,
      0.00 as GrossSalSubIncurred,
      0.00 as NetLossALAEIncurred,
      0.00 as NetLossIncurred,
      0.00 as NetExpenseIncurred,
      0.00 as NetSalSubIncurred,
      0.00 as GrossIndemnityPaid,
      0.00 as GrossExpensePaid,
      0.00 as GrossALAEPaid,
      0.00 as GrossDefensePaid,
      0.00 as GrossLitigationPaid,
      0.00 as GrossLegalPaid,
      0.00 as GrossSalvagePaid,
      0.00 as GrossSubrogationPaid,
      0.00 as NetIndemnityPaid,
      0.00 as NetExpensePaid,
      0.00 as NetALAEPaid,
      0.00 as NetDefensePaid,
      0.00 as NetLitigationPaid,
      0.00 as NetLegalPaid,
      0.00 as NetSalvagePaid,
      0.00 as NetSubrogationPaid,
      0.00 as GrossIndemnityRsrv,
      0.00 as GrossExpenseRsrv,
      0.00 as GrossALAERsrv,
      0.00 as GrossDefenseRsrv,
      0.00 as GrossLitigationRsrv,
      0.00 as GrossLegalRsrv,
      0.00 as GrossSalvageRsrv,
      0.00 as GrossSubrogationRsrv,
      0.00 as NetIndemnityRsrv,
      0.00 as NetExpenseRsrv,
      0.00 as NetALAERsrv,
      0.00 as NetDefenseRsrv,
      0.00 as NetLitigationRsrv,
      0.00 as NetLegalRsrv,
      0.00 as NetSalvageRsrv,
      0.00 as NetSubrogationRsrv,
      0.00 as DefenseDeductiblePaid,
      0.00 as DefenseDeductibleReserve,
      0.00 as DefenseDeductibleRecovered,
      0.00 as IndemnityDeductiblePaid,
      0.00 as IndemnityDeductibleReserve,
      0.00 as IndemnityDeductibleRecovered,
      0.00 as LAERecovered,
      0.00 as IndemnityOtherRecovered,
      0.00 as GrossIndExpPaid,
      0.00 as GrossALAEDefLegLitPaid,
      0.00 as GrossSalSubPaid,
      0.00 as TotalGrossPaid,
      0.00 as RecoveryAmount,
      0.00 as TotalNetPaid,
      0.00 as NetIndExpPaid,
      0.00 as NetALAEDefLegLitPaid,
      0.00 as NetSalSubPaid,
      datediff(day, MIN(claim.ADVSD_DT), MIN(claim.ATTACHMENT_DT))  as ClaimAge, 
      0 as OpenClaimFlag,
      0 as TransactionFlag,
      1 as SummaryFlag,
      1 as ClaimOpenedFlag,
      0 as ClaimClosedFlag,
      0 as ClaimPendingFlag,
      0 as PaymentFlag, 
      0 as LegacyFlag,
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      SUBSTRING(IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded'),1,255) as ActionSeverityCode,
      MAX(pol.Limit_USD) as PolicyLimit_USD,
      MAX(pol.Attach_USD) as PolicyAttach_USD
   FROM EDW_Staging.dbo.dash_Direct_Claims_Final_New AS claim 

      -- get policy level dimension members 
      INNER JOIN policydetail pol
         ON claim.PLCY_NBR = pol.PolicyNumber COLLATE Latin1_General_CI_AI

      -- only claims opened after starting cut-off (BuildParameters)
      WHERE YEAR(claim.ATTACHMENT_DT) >= @StartYear
   --
   GROUP BY pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR, 
      claim.CLM_MSTR_REF, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'), 
      ISNULL(claim.LOSS_CAUSE_NAME, ''), 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'), 
      ISNULL(claim.ACTN_CD, 'Not Coded'), 
      ISNULL(claim.CLAIM_SOURCE, ''),
      ISNULL(claim.ASSRD_NAME, ''), 
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      ISNULL(claim.PROD_CD, 'Not Coded'),
      ISNULL(claim.PROD_NAME, 'Not Coded'),
      ISNULL(claim.LOSS_CAUSE_CD, ''),
      ISNULL(claim.LOSS_AREA_CD, ''),
      ISNULL(claim.LOSS_AREA_NAME, ''),
      ISNULL(claim.CLM_CREATOR, 'Not Coded'),
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded')



   /*
    * 
    * Step 14 - Create summary data for ASSUMED claim opening
    *
    */

   INSERT INTO claimdetail(
      Period,
      Segment,
      Region,
      Office,
      BusinessType,
      LineOfBusiness,
      PolicyNumber,
      ClaimMasterRef,
      LossFromDate,
      ClaimStatus,
      Level1CatCode,
      Level1CatName,
      CauseofLossName,
      ClaimHandler,
      ActionCode,
      ClaimReserveUSD,
      ClaimPaidUSD,
      ClaimType,
      PolicySource,
      ClaimSource,
      Assured,
      Claimant,
      SeverityCode,
      NetClaimReserveUSD,
      NetClaimPaidUSD,
      ProductCode,
      Product,
      CauseOfLossCode,
      LossAreaCode,
      LossAreaName,
      AdvisedDate,
      TransactionDate,
      PayeeName,
      ClaimsUserName,
      ClaimsAttachmentDate,
      ClaimsClosedDate,
      GrossLossALAEIncurred,
      GrossLossIncurred,
      GrossExpenseIncurred,
      GrossSalSubIncurred,
      NetLossALAEIncurred,
      NetLossIncurred,
      NetExpenseIncurred,
      NetSalSubIncurred,
      GrossIndemnityPaid,
      GrossExpensePaid,
      GrossALAEPaid,
      GrossDefensePaid,
      GrossLitigationPaid,
      GrossLegalPaid,
      GrossSalvagePaid,
      GrossSubrogationPaid,
      NetIndemnityPaid,
      NetExpensePaid,
      NetALAEPaid,
      NetDefensePaid,
      NetLitigationPaid,
      NetLegalPaid,
      NetSalvagePaid,
      NetSubrogationPaid,
      GrossIndemnityRsrv,
      GrossExpenseRsrv,
      GrossALAERsrv,
      GrossDefenseRsrv,
      GrossLitigationRsrv,
      GrossLegalRsrv,
      GrossSalvageRsrv,
      GrossSubrogationRsrv,
      NetIndemnityRsrv,
      NetExpenseRsrv,
      NetALAERsrv,
      NetDefenseRsrv,
      NetLitigationRsrv,
      NetLegalRsrv,
      NetSalvageRsrv,
      NetSubrogationRsrv,
      DefenseDeductiblePaid,
      DefenseDeductibleReserve,
      DefenseDeductibleRecovered,
      IndemnityDeductiblePaid,
      IndemnityDeductibleReserve,
      IndemnityDeductibleRecovered,
      LAERecovered,
      IndemnityOtherRecovered,
      GrossIndExpPaid,
      GrossALAEDefLegLitPaid,
      GrossSalSubPaid,
      TotalGrossPaid,
      RecoveryAmount,
      TotalNetPaid,
      NetIndExpPaid,
      NetALAEDefLegLitPaid,
      NetSalSubPaid,
      ClaimAge,
      OpenClaimFlag,
      TransactionFlag,
      SummaryFlag,
      ClaimOpenedFlag,
      ClaimClosedFlag,
      ClaimPendingFlag,
      PaymentFlag, 
      LegacyFlag,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      ActionSeverityCode,
      PolicyLimit_USD,
      PolicyAttach_USD)
   SELECT MIN(CONVERT(varchar(4),YEAR(claim.ATTACHMENT_DT)) + RIGHT('000' + CONVERT(varchar(2),MONTH(claim.ATTACHMENT_DT)),3)) AS Period, 
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR AS PolicyNumber, 
      claim.CLM_MSTR_REF AS ClaimMasterRef, 
      MIN(claim.DT_LOSS_FROM) AS LossFromDate, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus, 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded') AS Level1CatCode, 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded') AS Level1CatName, 
      ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName, 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') AS ClaimHandler,  
      ISNULL(claim.ACTN_CD, 'Not Coded') as ActionCode,
      0.00 AS ClaimReserveUSD,
      0.00 AS ClaimPaidUSD,
      'Not Coded' as ClaimType, 
      'TIRS' AS PolicySource,
      ISNULL(claim.CLAIM_SOURCE,'') as ClaimSource,
      SUBSTRING(ISNULL(claim.ASSRD_NAME,''),1,50),
      ISNULL(claim.CLAIMANT_NAME,''),
      ISNULL(claim.SEVERITY_CODE,'Not Coded'),
      0.00 AS NetClaimReserveUSD,
      0.00 AS NetClaimPaidUSD,
      -- Dashboard 2011:
      ISNULL(claim.PROD_CD,'Not Coded') as ProductCode,
      SUBSTRING(ISNULL(claim.PROD_NAME,'Not Coded'),1,50) as Product,
      ISNULL(claim.LOSS_CAUSE_CD,'') as CauseOfLossCode,
      ISNULL(claim.LOSS_AREA_CD,'') as LossAreaCode,
      ISNULL(claim.LOSS_AREA_NAME,'') as LossAreaName,
      MIN(claim.ADVSD_DT) as AdvisedDate,
      '01/01/1900' as TransactionDate,
      'Not Coded' as PayeeName,
      ISNULL(claim.CLM_CREATOR,'Not Coded') as ClaimsUserName,
      MIN(claim.ATTACHMENT_DT) as ClaimsAttachmentDate,
      MIN(ISNULL(claim.CLM_CLOSED_DATE,'01-01-2099')) as ClaimsClosedDate,
      0.00 as GrossLossALAEIncurred,
      0.00 as GrossLossIncurred,
      0.00 as GrossExpenseIncurred,
      0.00 as GrossSalSubIncurred,
      0.00 as NetLossALAEIncurred,
      0.00 as NetLossIncurred,
      0.00 as NetExpenseIncurred,
      0.00 as NetSalSubIncurred,
      0.00 as GrossIndemnityPaid,
      0.00 as GrossExpensePaid,
      0.00 as GrossALAEPaid,
      0.00 as GrossDefensePaid,
      0.00 as GrossLitigationPaid,
      0.00 as GrossLegalPaid,
      0.00 as GrossSalvagePaid,
      0.00 as GrossSubrogationPaid,
      0.00 as NetIndemnityPaid,
      0.00 as NetExpensePaid,
      0.00 as NetALAEPaid,
      0.00 as NetDefensePaid,
      0.00 as NetLitigationPaid,
      0.00 as NetLegalPaid,
      0.00 as NetSalvagePaid,
      0.00 as NetSubrogationPaid,
      0.00 as GrossIndemnityRsrv,
      0.00 as GrossExpenseRsrv,
      0.00 as GrossALAERsrv,
      0.00 as GrossDefenseRsrv,
      0.00 as GrossLitigationRsrv,
      0.00 as GrossLegalRsrv,
      0.00 as GrossSalvageRsrv,
      0.00 as GrossSubrogationRsrv,
      0.00 as NetIndemnityRsrv,
      0.00 as NetExpenseRsrv,
      0.00 as NetALAERsrv,
      0.00 as NetDefenseRsrv,
      0.00 as NetLitigationRsrv,
      0.00 as NetLegalRsrv,
      0.00 as NetSalvageRsrv,
      0.00 as NetSubrogationRsrv,
      0.00 as DefenseDeductiblePaid,
      0.00 as DefenseDeductibleReserve,
      0.00 as DefenseDeductibleRecovered,
      0.00 as IndemnityDeductiblePaid,
      0.00 as IndemnityDeductibleReserve,
      0.00 as IndemnityDeductibleRecovered,
      0.00 as LAERecovered,
      0.00 as IndemnityOtherRecovered,
      0.00 as GrossIndExpPaid,
      0.00 as GrossALAEDefLegLitPaid,
      0.00 as GrossSalSubPaid,
      0.00 as TotalGrossPaid,
      0.00 as RecoveryAmount,
      0.00 as TotalNetPaid,
      0.00 as NetIndExpPaid,
      0.00 as NetALAEDefLegLitPaid,
      0.00 as NetSalSubPaid,
      datediff(day, MIN(claim.ADVSD_DT), MIN(claim.ATTACHMENT_DT))  as ClaimAge, 
      0 as OpenClaimFlag,
      0 as TransactionFlag,
      1 as SummaryFlag,
      1 as ClaimOpenedFlag,
      0 as ClaimClosedFlag,
      0 as ClaimPendingFlag,
      0 as PaymentFlag, 
      0 as LegacyFlag,
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      SUBSTRING(IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded'),1,255) as ActionSeverityCode,
      MAX(pol.Limit_USD) as PolicyLimit_USD,
      MAX(pol.Attach_USD) as PolicyAttach_USD
   FROM EDW_Staging.dbo.dash_TIRS_Claims_Final_New AS claim 

      -- get policy level dimension members 
      INNER JOIN policydetail pol
         ON claim.PLCY_NBR = pol.PolicyNumber COLLATE Latin1_General_CI_AI

      -- only claims opened after starting cut-off (BuildParameters)
      WHERE YEAR(claim.ATTACHMENT_DT) >= @StartYear
   --
   GROUP BY pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR, 
      claim.CLM_MSTR_REF, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'), 
      ISNULL(claim.LOSS_CAUSE_NAME, ''), 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'), 
      ISNULL(claim.ACTN_CD, 'Not Coded'), 
      ISNULL(claim.CLAIM_SOURCE, ''),
      ISNULL(claim.ASSRD_NAME, ''), 
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      ISNULL(claim.PROD_CD, 'Not Coded'),
      ISNULL(claim.PROD_NAME, 'Not Coded'),
      ISNULL(claim.LOSS_CAUSE_CD, ''),
      ISNULL(claim.LOSS_AREA_CD, ''),
      ISNULL(claim.LOSS_AREA_NAME, ''),
      ISNULL(claim.CLM_CREATOR, 'Not Coded'),
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded')


   /*
    * 
    * Step 15 - Create summary data for DIRECT claim close
    *
    */
      
   INSERT INTO claimdetail(
      Period,
      Segment,
      Region,
      Office,
      BusinessType,
      LineOfBusiness,
      PolicyNumber,
      ClaimMasterRef,
      LossFromDate,
      ClaimStatus,
      Level1CatCode,
      Level1CatName,
      CauseofLossName,
      ClaimHandler,
      ActionCode,
      ClaimReserveUSD,
      ClaimPaidUSD,
      ClaimType,
      PolicySource,
      ClaimSource,
      Assured,
      Claimant,
      SeverityCode,
      NetClaimReserveUSD,
      NetClaimPaidUSD,
      ProductCode,
      Product,
      CauseOfLossCode,
      LossAreaCode,
      LossAreaName,
      AdvisedDate,
      TransactionDate,
      PayeeName,
      ClaimsUserName,
      ClaimsAttachmentDate,
      ClaimsClosedDate,
      GrossLossALAEIncurred,
      GrossLossIncurred,
      GrossExpenseIncurred,
      GrossSalSubIncurred,
      NetLossALAEIncurred,
      NetLossIncurred,
      NetExpenseIncurred,
      NetSalSubIncurred,
      GrossIndemnityPaid,
      GrossExpensePaid,
      GrossALAEPaid,
      GrossDefensePaid,
      GrossLitigationPaid,
      GrossLegalPaid,
      GrossSalvagePaid,
      GrossSubrogationPaid,
      NetIndemnityPaid,
      NetExpensePaid,
      NetALAEPaid,
      NetDefensePaid,
      NetLitigationPaid,
      NetLegalPaid,
      NetSalvagePaid,
      NetSubrogationPaid,
      GrossIndemnityRsrv,
      GrossExpenseRsrv,
      GrossALAERsrv,
      GrossDefenseRsrv,
      GrossLitigationRsrv,
      GrossLegalRsrv,
      GrossSalvageRsrv,
      GrossSubrogationRsrv,
      NetIndemnityRsrv,
      NetExpenseRsrv,
      NetALAERsrv,
      NetDefenseRsrv,
      NetLitigationRsrv,
      NetLegalRsrv,
      NetSalvageRsrv,
      NetSubrogationRsrv,
      DefenseDeductiblePaid,
      DefenseDeductibleReserve,
      DefenseDeductibleRecovered,
      IndemnityDeductiblePaid,
      IndemnityDeductibleReserve,
      IndemnityDeductibleRecovered,
      LAERecovered,
      IndemnityOtherRecovered,
      GrossIndExpPaid,
      GrossALAEDefLegLitPaid,
      GrossSalSubPaid,
      TotalGrossPaid,
      RecoveryAmount,
      TotalNetPaid,
      NetIndExpPaid,
      NetALAEDefLegLitPaid,
      NetSalSubPaid,
      ClaimAge,
      OpenClaimFlag,
      TransactionFlag,
      SummaryFlag,
      ClaimOpenedFlag,
      ClaimClosedFlag,
      ClaimPendingFlag,
      PaymentFlag, 
      LegacyFlag,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      ActionSeverityCode,
      PolicyLimit_USD,
      PolicyAttach_USD)
   SELECT MAX(CONVERT(varchar(4),YEAR(claim.CLM_CLOSED_DATE)) + RIGHT('000' + CONVERT(varchar(2),MONTH(claim.CLM_CLOSED_DATE)),3)) AS Period, 
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR AS PolicyNumber, 
      claim.CLM_MSTR_REF AS ClaimMasterRef, 
      MAX(claim.DT_LOSS_FROM) AS LossFromDate, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus, 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded') AS Level1CatCode, 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded') AS Level1CatName,
      ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName, 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') AS ClaimHandler,  
      ISNULL(claim.ACTN_CD, 'Not Coded') as ActionCode,
      0.00 AS ReserveByClaim,
      0.00 AS PaidByClaim,
      'Not Coded' as ClaimType, 
      'Genius' AS PolicySource,
      ISNULL(claim.CLAIM_SOURCE, '') as ClaimSource,
      ISNULL(claim.ASSRD_NAME, ''),
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      0.00 AS NetClaimReserveUSD,
      0.00 AS NetClaimPaidUSD,
      -- Dashboard 2011:
      ISNULL(claim.PROD_CD, 'Not Coded') as ProductCode,
      ISNULL(claim.PROD_NAME, 'Not Coded') as Product,
      ISNULL(claim.LOSS_CAUSE_CD, '') as CauseOfLossCode,
      ISNULL(claim.LOSS_AREA_CD, '') as LossAreaCode,
      ISNULL(claim.LOSS_AREA_NAME, '') as LossAreaName,
      MAX(claim.ADVSD_DT) as AdvisedDate,
      '01/01/1900' as TransactionDate,
      'Not Coded' as PayeeName,
      'Not Coded' as ClaimsUserName,
      '01/01/1900' as ClaimsAttachmentDate,
      MAX(claim.CLM_CLOSED_DATE) as ClaimsClosedDate,
      0.00 as GrossLossALAEIncurred,
      0.00 as GrossLossIncurred,
      0.00 as GrossExpenseIncurred,
      0.00 as GrossSalSubIncurred,
      0.00 as NetLossALAEIncurred,
      0.00 as NetLossIncurred,
      0.00 as NetExpenseIncurred,
      0.00 as NetSalSubIncurred,
      0.00 as GrossIndemnityPaid,
      0.00 as GrossExpensePaid,
      0.00 as GrossALAEPaid,
      0.00 as GrossDefensePaid,
      0.00 as GrossLitigationPaid,
      0.00 as GrossLegalPaid,
      0.00 as GrossSalvagePaid,
      0.00 as GrossSubrogationPaid,
      0.00 as NetIndemnityPaid,
      0.00 as NetExpensePaid,
      0.00 as NetALAEPaid,
      0.00 as NetDefensePaid,
      0.00 as NetLitigationPaid,
      0.00 as NetLegalPaid,
      0.00 as NetSalvagePaid,
      0.00 as NetSubrogationPaid,
      0.00 as GrossIndemnityRsrv,
      0.00 as GrossExpenseRsrv,
      0.00 as GrossALAERsrv,
      0.00 as GrossDefenseRsrv,
      0.00 as GrossLitigationRsrv,
      0.00 as GrossLegalRsrv,
      0.00 as GrossSalvageRsrv,
      0.00 as GrossSubrogationRsrv,
      0.00 as NetIndemnityRsrv,
      0.00 as NetExpenseRsrv,
      0.00 as NetALAERsrv,
      0.00 as NetDefenseRsrv,
      0.00 as NetLitigationRsrv,
      0.00 as NetLegalRsrv,
      0.00 as NetSalvageRsrv,
      0.00 as NetSubrogationRsrv,
      0.00 as DefenseDeductiblePaid,
      0.00 as DefenseDeductibleReserve,
      0.00 as DefenseDeductibleRecovered,
      0.00 as IndemnityDeductiblePaid,
      0.00 as IndemnityDeductibleReserve,
      0.00 as IndemnityDeductibleRecovered,
      0.00 as LAERecovered,
      0.00 as IndemnityOtherRecovered,
      0.00 as GrossIndExpPaid,
      0.00 as GrossALAEDefLegLitPaid,
      0.00 as GrossSalSubPaid,
      0.00 as TotalGrossPaid,
      0.00 as RecoveryAmount,
      0.00 as TotalNetPaid,
      0.00 as NetIndExpPaid,
      0.00 as NetALAEDefLegLitPaid,
      0.00 as NetSalSubPaid,
      0.00 as ClaimAge,
      0 as OpenClaimFlag,
      0 as TransactionFlag,
      1 as SummaryFlag,
      0 as ClaimOpenedFlag,
      1 as ClaimClosedFlag,
      0 as ClaimPendingFlag,
      0 as PaymentFlag, 
      0 as LegacyFlag,
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      SUBSTRING(IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded'),1,255) as ActionSeverityCode,
      MAX(pol.Limit_USD) as PolicyLimit_USD,
      MAX(pol.Attach_USD) as PolicyAttach_USD
   FROM EDW_Staging.dbo.dash_Direct_Claims_Final_New AS claim 

      -- get policy level dimension members 
      INNER JOIN policydetail pol
         ON claim.PLCY_NBR = pol.PolicyNumber COLLATE Latin1_General_CI_AI

      -- include only claims closed after starting cutoff (BuildParameters)
      WHERE YEAR(claim.CLM_CLOSED_DATE) >= @StartYear  
         AND claim.CLM_STAT_NAME IN ('Closed','Finalised')
         AND claim.CLM_CLOSED_DATE IS NOT NULL
   --
   GROUP BY pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR, 
      claim.CLM_MSTR_REF, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'), 
      ISNULL(claim.LOSS_CAUSE_NAME, ''), 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'), 
      ISNULL(claim.ACTN_CD, 'Not Coded'), 
      ISNULL(claim.CLAIM_SOURCE, ''),
      ISNULL(claim.ASSRD_NAME, ''), 
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      ISNULL(claim.PROD_CD, 'Not Coded'),
      ISNULL(claim.PROD_NAME, 'Not Coded'),
      ISNULL(claim.LOSS_CAUSE_CD, ''),
      ISNULL(claim.LOSS_AREA_CD, ''),
      ISNULL(claim.LOSS_AREA_NAME, ''),
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded')

   /*
    * 
    * Step 15B - Update claims user dimension for DIRECT claim close
    *
    */

   -- add ClaimsUserName for person who last touched the closed claim
   UPDATE claimdetail
      SET ClaimsUserName = c3.ClaimsUserName
   FROM claimdetail cd
 
   -- find the claims user associated with the last transaction for the claim
   INNER JOIN 
      (SELECT 
         claim.PLCY_NBR AS PolicyNumber, 
         claim.CLM_MSTR_REF AS ClaimMasterRef, 
         claim.Reporting_Date AS Reporting_Date,
         claim.CLM_USR_NAME AS ClaimsUserName
       FROM EDW_Staging.dbo.dash_Direct_Claims_Final_New claim
 
       -- find last claim transaction based on Reporting_Date
      INNER JOIN 
         (SELECT c1.PLCY_NBR AS PolicyNumber, 
             c1.CLM_MSTR_REF AS ClaimMasterRef, 
             MAX(c1.Reporting_Date) AS Reporting_Date
          FROM EDW_Staging.dbo.dash_Direct_Claims_Final_New c1
          WHERE c1.PLCY_NBR IS NOT NULL AND c1.CLM_USR_NAME IS NOT NULL
          GROUP BY c1.PLCY_NBR, c1.CLM_MSTR_REF) c2
      ON claim.PLCY_NBR = c2.PolicyNumber
      AND claim.CLM_MSTR_REF = c2.ClaimMasterRef
      AND claim.Reporting_Date = c2.Reporting_Date
      WHERE claim.CLM_USR_NAME IS NOT NULL) c3
   ON cd.PolicyNumber = c3.PolicyNumber COLLATE DATABASE_DEFAULT
   AND cd.ClaimMasterRef = c3.ClaimMasterRef COLLATE DATABASE_DEFAULT
   AND cd.ClaimClosedFlag = 1


   /*
    * 
    * Step 16 - Create summary data for ASSUMED claim close
    *
    */
      
   INSERT INTO claimdetail(
      Period,
      Segment,
      Region,
      Office,
      BusinessType,
      LineOfBusiness,
      PolicyNumber,
      ClaimMasterRef,
      LossFromDate,
      ClaimStatus,
      Level1CatCode,
      Level1CatName,
      CauseofLossName,
      ClaimHandler,
      ActionCode,
      ClaimReserveUSD,
      ClaimPaidUSD,
      ClaimType,
      PolicySource,
      ClaimSource,
      Assured,
      Claimant,
      SeverityCode,
      NetClaimReserveUSD,
      NetClaimPaidUSD,
      ProductCode,
      Product,
      CauseOfLossCode,
      LossAreaCode,
      LossAreaName,
      AdvisedDate,
      TransactionDate,
      PayeeName,
      ClaimsUserName,
      ClaimsAttachmentDate,
      ClaimsClosedDate,
      GrossLossALAEIncurred,
      GrossLossIncurred,
      GrossExpenseIncurred,
      GrossSalSubIncurred,
      NetLossALAEIncurred,
      NetLossIncurred,
      NetExpenseIncurred,
      NetSalSubIncurred,
      GrossIndemnityPaid,
      GrossExpensePaid,
      GrossALAEPaid,
      GrossDefensePaid,
      GrossLitigationPaid,
      GrossLegalPaid,
      GrossSalvagePaid,
      GrossSubrogationPaid,
      NetIndemnityPaid,
      NetExpensePaid,
      NetALAEPaid,
      NetDefensePaid,
      NetLitigationPaid,
      NetLegalPaid,
      NetSalvagePaid,
      NetSubrogationPaid,
      GrossIndemnityRsrv,
      GrossExpenseRsrv,
      GrossALAERsrv,
      GrossDefenseRsrv,
      GrossLitigationRsrv,
      GrossLegalRsrv,
      GrossSalvageRsrv,
      GrossSubrogationRsrv,
      NetIndemnityRsrv,
      NetExpenseRsrv,
      NetALAERsrv,
      NetDefenseRsrv,
      NetLitigationRsrv,
      NetLegalRsrv,
      NetSalvageRsrv,
      NetSubrogationRsrv,
      DefenseDeductiblePaid,
      DefenseDeductibleReserve,
      DefenseDeductibleRecovered,
      IndemnityDeductiblePaid,
      IndemnityDeductibleReserve,
      IndemnityDeductibleRecovered,
      LAERecovered,
      IndemnityOtherRecovered,
      GrossIndExpPaid,
      GrossALAEDefLegLitPaid,
      GrossSalSubPaid,
      TotalGrossPaid,
      RecoveryAmount,
      TotalNetPaid,
      NetIndExpPaid,
      NetALAEDefLegLitPaid,
      NetSalSubPaid,
      ClaimAge,
      OpenClaimFlag,
      TransactionFlag,
      SummaryFlag,
      ClaimOpenedFlag,
      ClaimClosedFlag,
      ClaimPendingFlag,
      PaymentFlag, 
      LegacyFlag,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      ActionSeverityCode,
      PolicyLimit_USD,
      PolicyAttach_USD)
   SELECT MAX(CONVERT(varchar(4),YEAR(claim.CLM_CLOSED_DATE)) + RIGHT('000' + CONVERT(varchar(2),MONTH(claim.CLM_CLOSED_DATE)),3)) AS Period, 
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR AS PolicyNumber, 
      claim.CLM_MSTR_REF AS ClaimMasterRef, 
      MAX(claim.DT_LOSS_FROM) AS LossFromDate, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus, 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded') AS Level1CatCode, 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded') AS Level1CatName,
      ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName, 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') AS ClaimHandler,  
      ISNULL(claim.ACTN_CD, 'Not Coded') as ActionCode,
      0.00 AS ReserveByClaim,
      0.00 AS PaidByClaim,
      'Not Coded' as ClaimType, 
      'TIRS' AS PolicySource,
      ISNULL(claim.CLAIM_SOURCE, '') as ClaimSource,
      SUBSTRING(ISNULL(claim.ASSRD_NAME, ''),1,50),
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      0.00 AS NetClaimReserveUSD,
      0.00 AS NetClaimPaidUSD,
      -- Dashboard 2011:
      ISNULL(claim.PROD_CD, 'Not Coded') as ProductCode,
      SUBSTRING(ISNULL(claim.PROD_NAME, 'Not Coded'),1,50) as Product,
      ISNULL(claim.LOSS_CAUSE_CD, '') as CauseOfLossCode,
      ISNULL(claim.LOSS_AREA_CD, '') as LossAreaCode,
      ISNULL(claim.LOSS_AREA_NAME, '') as LossAreaName,
      MAX(claim.ADVSD_DT) as AdvisedDate,
      '01/01/1900' as TransactionDate,
      'Not Coded' as PayeeName,
      'Not Coded' as ClaimsUserName,
      '01/01/1900' as ClaimsAttachmentDate,
      MAX(claim.CLM_CLOSED_DATE) as ClaimsClosedDate,
      0.00 as GrossLossALAEIncurred,
      0.00 as GrossLossIncurred,
      0.00 as GrossExpenseIncurred,
      0.00 as GrossSalSubIncurred,
      0.00 as NetLossALAEIncurred,
      0.00 as NetLossIncurred,
      0.00 as NetExpenseIncurred,
      0.00 as NetSalSubIncurred,
      0.00 as GrossIndemnityPaid,
      0.00 as GrossExpensePaid,
      0.00 as GrossALAEPaid,
      0.00 as GrossDefensePaid,
      0.00 as GrossLitigationPaid,
      0.00 as GrossLegalPaid,
      0.00 as GrossSalvagePaid,
      0.00 as GrossSubrogationPaid,
      0.00 as NetIndemnityPaid,
      0.00 as NetExpensePaid,
      0.00 as NetALAEPaid,
      0.00 as NetDefensePaid,
      0.00 as NetLitigationPaid,
      0.00 as NetLegalPaid,
      0.00 as NetSalvagePaid,
      0.00 as NetSubrogationPaid,
      0.00 as GrossIndemnityRsrv,
      0.00 as GrossExpenseRsrv,
      0.00 as GrossALAERsrv,
      0.00 as GrossDefenseRsrv,
      0.00 as GrossLitigationRsrv,
      0.00 as GrossLegalRsrv,
      0.00 as GrossSalvageRsrv,
      0.00 as GrossSubrogationRsrv,
      0.00 as NetIndemnityRsrv,
      0.00 as NetExpenseRsrv,
      0.00 as NetALAERsrv,
      0.00 as NetDefenseRsrv,
      0.00 as NetLitigationRsrv,
      0.00 as NetLegalRsrv,
      0.00 as NetSalvageRsrv,
      0.00 as NetSubrogationRsrv,
      0.00 as DefenseDeductiblePaid,
      0.00 as DefenseDeductibleReserve,
      0.00 as DefenseDeductibleRecovered,
      0.00 as IndemnityDeductiblePaid,
      0.00 as IndemnityDeductibleReserve,
      0.00 as IndemnityDeductibleRecovered,
      0.00 as LAERecovered,
      0.00 as IndemnityOtherRecovered,
      0.00 as GrossIndExpPaid,
      0.00 as GrossALAEDefLegLitPaid,
      0.00 as GrossSalSubPaid,
      0.00 as TotalGrossPaid,
      0.00 as RecoveryAmount,
      0.00 as TotalNetPaid,
      0.00 as NetIndExpPaid,
      0.00 as NetALAEDefLegLitPaid,
      0.00 as NetSalSubPaid,
      0.00 as ClaimAge,
      0 as OpenClaimFlag,
      0 as TransactionFlag,
      1 as SummaryFlag,
      0 as ClaimOpenedFlag,
      1 as ClaimClosedFlag,
      0 as ClaimPendingFlag,
      0 as PaymentFlag, 
      0 as LegacyFlag,
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      SUBSTRING(IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded'),1,255) as ActionSeverityCode,
      MAX(pol.Limit_USD) as PolicyLimit_USD,
      MAX(pol.Attach_USD) as PolicyAttach_USD
   FROM EDW_Staging.dbo.dash_TIRS_Claims_Final_New AS claim 

      -- get policy level dimension members 
      INNER JOIN policydetail pol
         ON claim.PLCY_NBR = pol.PolicyNumber COLLATE Latin1_General_CI_AI

      -- include only claims closed after starting cutoff (BuildParameters)
      WHERE YEAR(claim.CLM_CLOSED_DATE) >= @StartYear  
         AND claim.CLM_STAT_NAME NOT IN ('Open')
         AND claim.CLM_CLOSED_DATE IS NOT NULL
   --
   GROUP BY pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR, 
      claim.CLM_MSTR_REF, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'), 
      ISNULL(claim.LOSS_CAUSE_NAME, ''), 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'), 
      ISNULL(claim.ACTN_CD, 'Not Coded'), 
      ISNULL(claim.CLAIM_SOURCE, ''),
      ISNULL(claim.ASSRD_NAME, ''), 
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      ISNULL(claim.PROD_CD, 'Not Coded'),
      ISNULL(claim.PROD_NAME, 'Not Coded'),
      ISNULL(claim.LOSS_CAUSE_CD, ''),
      ISNULL(claim.LOSS_AREA_CD, ''),
      ISNULL(claim.LOSS_AREA_NAME, ''),
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded')

   /*
    * 
    * Step 16B - Update claims user dimension for ASSUMED claim close
    *
    */

   -- add ClaimsUserName for person who last touched the closed claim
   UPDATE claimdetail
      SET ClaimsUserName = c3.ClaimsUserName
   FROM claimdetail cd
 
   -- find the claims user associated with the last transaction for the claim
   INNER JOIN 
      (SELECT 
         claim.PLCY_NBR AS PolicyNumber, 
         claim.CLM_MSTR_REF AS ClaimMasterRef, 
         claim.Reporting_Date AS Reporting_Date,
         claim.CLM_USR_NAME AS ClaimsUserName
       FROM EDW_Staging.dbo.dash_TIRS_Claims_Final_New claim
 
       -- find last claim transaction based on Reporting_Date
      INNER JOIN 
         (SELECT c1.PLCY_NBR AS PolicyNumber, 
             c1.CLM_MSTR_REF AS ClaimMasterRef, 
             MAX(c1.Reporting_Date) AS Reporting_Date
          FROM EDW_Staging.dbo.dash_TIRS_Claims_Final_New c1
          WHERE c1.PLCY_NBR IS NOT NULL AND c1.CLM_USR_NAME IS NOT NULL
          GROUP BY c1.PLCY_NBR, c1.CLM_MSTR_REF) c2
      ON claim.PLCY_NBR = c2.PolicyNumber
      AND claim.CLM_MSTR_REF = c2.ClaimMasterRef
      AND claim.Reporting_Date = c2.Reporting_Date
      WHERE claim.CLM_USR_NAME IS NOT NULL) c3
   ON cd.PolicyNumber = c3.PolicyNumber COLLATE DATABASE_DEFAULT
   AND cd.ClaimMasterRef = c3.ClaimMasterRef COLLATE DATABASE_DEFAULT
   AND cd.ClaimClosedFlag = 1


 /*
    * 
    * Step 17 - Create pending summary for DIRECT claim opening
    *
    */

   INSERT INTO claimdetail(
      Period,
      Segment,
      Region,
      Office,
      BusinessType,
      LineOfBusiness,
      PolicyNumber,
      ClaimMasterRef,
      LossFromDate,
      ClaimStatus,
      Level1CatCode,
      Level1CatName,
      CauseofLossName,
      ClaimHandler,
      ActionCode,
      ClaimReserveUSD,
      ClaimPaidUSD,
      ClaimType,
      PolicySource,
      ClaimSource,
      Assured,
      Claimant,
      SeverityCode,
      NetClaimReserveUSD,
      NetClaimPaidUSD,
      ProductCode,
      Product,
      CauseOfLossCode,
      LossAreaCode,
      LossAreaName,
      AdvisedDate,
      TransactionDate,
      PayeeName,
      ClaimsUserName,
      ClaimsAttachmentDate,
      ClaimsClosedDate,
      GrossLossALAEIncurred,
      GrossLossIncurred,
      GrossExpenseIncurred,
      GrossSalSubIncurred,
      NetLossALAEIncurred,
      NetLossIncurred,
      NetExpenseIncurred,
      NetSalSubIncurred,
      GrossIndemnityPaid,
      GrossExpensePaid,
      GrossALAEPaid,
      GrossDefensePaid,
      GrossLitigationPaid,
      GrossLegalPaid,
      GrossSalvagePaid,
      GrossSubrogationPaid,
      NetIndemnityPaid,
      NetExpensePaid,
      NetALAEPaid,
      NetDefensePaid,
      NetLitigationPaid,
      NetLegalPaid,
      NetSalvagePaid,
      NetSubrogationPaid,
      GrossIndemnityRsrv,
      GrossExpenseRsrv,
      GrossALAERsrv,
      GrossDefenseRsrv,
      GrossLitigationRsrv,
      GrossLegalRsrv,
      GrossSalvageRsrv,
      GrossSubrogationRsrv,
      NetIndemnityRsrv,
      NetExpenseRsrv,
      NetALAERsrv,
      NetDefenseRsrv,
      NetLitigationRsrv,
      NetLegalRsrv,
      NetSalvageRsrv,
      NetSubrogationRsrv,
      DefenseDeductiblePaid,
      DefenseDeductibleReserve,
      DefenseDeductibleRecovered,
      IndemnityDeductiblePaid,
      IndemnityDeductibleReserve,
      IndemnityDeductibleRecovered,
      LAERecovered,
      IndemnityOtherRecovered,
      GrossIndExpPaid,
      GrossALAEDefLegLitPaid,
      GrossSalSubPaid,
      TotalGrossPaid,
      RecoveryAmount,
      TotalNetPaid,
      NetIndExpPaid,
      NetALAEDefLegLitPaid,
      NetSalSubPaid,
      ClaimAge,
      OpenClaimFlag,
      TransactionFlag,
      SummaryFlag,
      ClaimOpenedFlag,
      ClaimClosedFlag,
      ClaimPendingFlag,
      PaymentFlag, 
      LegacyFlag,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      ActionSeverityCode,
      PolicyLimit_USD,
      PolicyAttach_USD)
   SELECT dt.Period AS Period, 
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR AS PolicyNumber, 
      claim.CLM_MSTR_REF AS ClaimMasterRef, 
      MIN(claim.DT_LOSS_FROM) AS LossFromDate, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus, 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded') AS Level1CatCode, 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded') AS Level1CatName, 
      ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName, 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') AS ClaimHandler,  
      ISNULL(claim.ACTN_CD, 'Not Coded') as ActionCode,
      0.00 AS ClaimReserveUSD,
      0.00 AS ClaimPaidUSD,
      'Not Coded' as ClaimType, 
      'Genius' AS PolicySource,
      ISNULL(claim.CLAIM_SOURCE,'') as ClaimSource,
      ISNULL(claim.ASSRD_NAME,''),
      ISNULL(claim.CLAIMANT_NAME,''),
      ISNULL(claim.SEVERITY_CODE,'Not Coded'),
      0.00 AS NetClaimReserveUSD,
      0.00 AS NetClaimPaidUSD,
      -- Dashboard 2011:
      ISNULL(claim.PROD_CD,'Not Coded') as ProductCode,
      ISNULL(claim.PROD_NAME,'Not Coded') as Product,
      ISNULL(claim.LOSS_CAUSE_CD,'') as CauseOfLossCode,
      ISNULL(claim.LOSS_AREA_CD,'') as LossAreaCode,
      ISNULL(claim.LOSS_AREA_NAME,'') as LossAreaName,
      MIN(claim.ADVSD_DT) as AdvisedDate,
      '01/01/1900' as TransactionDate,
      'Not Coded' as PayeeName,
      'Not Coded' as ClaimsUserName,
      MIN(claim.ATTACHMENT_DT) as ClaimsAttachmentDate,
      MIN(ISNULL(claim.CLM_CLOSED_DATE,'01-01-2099')) as ClaimsClosedDate,
      0.00 as GrossLossALAEIncurred,
      0.00 as GrossLossIncurred,
      0.00 as GrossExpenseIncurred,
      0.00 as GrossSalSubIncurred,
      0.00 as NetLossALAEIncurred,
      0.00 as NetLossIncurred,
      0.00 as NetExpenseIncurred,
      0.00 as NetSalSubIncurred,
      0.00 as GrossIndemnityPaid,
      0.00 as GrossExpensePaid,
      0.00 as GrossALAEPaid,
      0.00 as GrossDefensePaid,
      0.00 as GrossLitigationPaid,
      0.00 as GrossLegalPaid,
      0.00 as GrossSalvagePaid,
      0.00 as GrossSubrogationPaid,
      0.00 as NetIndemnityPaid,
      0.00 as NetExpensePaid,
      0.00 as NetALAEPaid,
      0.00 as NetDefensePaid,
      0.00 as NetLitigationPaid,
      0.00 as NetLegalPaid,
      0.00 as NetSalvagePaid,
      0.00 as NetSubrogationPaid,
      0.00 as GrossIndemnityRsrv,
      0.00 as GrossExpenseRsrv,
      0.00 as GrossALAERsrv,
      0.00 as GrossDefenseRsrv,
      0.00 as GrossLitigationRsrv,
      0.00 as GrossLegalRsrv,
      0.00 as GrossSalvageRsrv,
      0.00 as GrossSubrogationRsrv,
      0.00 as NetIndemnityRsrv,
      0.00 as NetExpenseRsrv,
      0.00 as NetALAERsrv,
      0.00 as NetDefenseRsrv,
      0.00 as NetLitigationRsrv,
      0.00 as NetLegalRsrv,
      0.00 as NetSalvageRsrv,
      0.00 as NetSubrogationRsrv,
      0.00 as DefenseDeductiblePaid,
      0.00 as DefenseDeductibleReserve,
      0.00 as DefenseDeductibleRecovered,
      0.00 as IndemnityDeductiblePaid,
      0.00 as IndemnityDeductibleReserve,
      0.00 as IndemnityDeductibleRecovered,
      0.00 as LAERecovered,
      0.00 as IndemnityOtherRecovered,
      0.00 as GrossIndExpPaid,
      0.00 as GrossALAEDefLegLitPaid,
      0.00 as GrossSalSubPaid,
      0.00 as TotalGrossPaid,
      0.00 as RecoveryAmount,
      0.00 as TotalNetPaid,
      0.00 as NetIndExpPaid,
      0.00 as NetALAEDefLegLitPaid,
      0.00 as NetSalSubPaid,
      0 as ClaimAge, 
      0 as OpenClaimFlag,
      0 as TransactionFlag,
      1 as SummaryFlag,
      0 as ClaimOpenedFlag,
      0 as ClaimClosedFlag,
      1 as ClaimPendingFlag,
      0 as PaymentFlag, 
      0 as LegacyFlag,
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      SUBSTRING(IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded'),1,255) as ActionSeverityCode,
      MAX(pol.Limit_USD) as PolicyLimit_USD,
      MAX(pol.Attach_USD) as PolicyAttach_USD
   FROM 
       -- generate in-force limits for each policy
       (SELECT distinct d.Period, d.Date as StartDate, DATEADD(MONTH,1,d.Date) as EndDate 
           FROM dbo.StageDimension d
           INNER JOIN admin.BuildParameters p
           ON d.Period >= p.ParameterValue
           AND p.ParameterName = 'BuildStart'
           WHERE d.Date <= GETDATE()) dt
 
      -- join to claims where attachment date on or before period and closed date after
      INNER JOIN EDW_Staging.dbo.dash_Direct_Claims_Final_New AS claim 
          ON claim.ATTACHMENT_DT < dt.EndDate
          AND CASE WHEN claim.CLM_CLOSED_DATE IS NULL THEN '01-01-2099'
                WHEN claim.CLM_CLOSED_DATE = '01-01-1900' THEN '01-01-2099'
                ELSE claim.CLM_CLOSED_DATE END >= dt.EndDate

      -- get policy level dimension members 
      INNER JOIN policydetail pol
         ON claim.PLCY_NBR = pol.PolicyNumber COLLATE Latin1_General_CI_AI

   --
   GROUP BY dt.Period,
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR, 
      claim.CLM_MSTR_REF, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'), 
      ISNULL(claim.LOSS_CAUSE_NAME, ''), 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'), 
      ISNULL(claim.ACTN_CD, 'Not Coded'), 
      ISNULL(claim.CLAIM_SOURCE, ''),
      ISNULL(claim.ASSRD_NAME, ''), 
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      ISNULL(claim.PROD_CD, 'Not Coded'),
      ISNULL(claim.PROD_NAME, 'Not Coded'),
      ISNULL(claim.LOSS_CAUSE_CD, ''),
      ISNULL(claim.LOSS_AREA_CD, ''),
      ISNULL(claim.LOSS_AREA_NAME, ''),
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded')


   /*
    * 
    * Step 18 - Create pending summary for ASSUMED claim opening
    *
    */

   INSERT INTO claimdetail(
      Period,
      Segment,
      Region,
      Office,
      BusinessType,
      LineOfBusiness,
      PolicyNumber,
      ClaimMasterRef,
      LossFromDate,
      ClaimStatus,
      Level1CatCode,
      Level1CatName,
      CauseofLossName,
      ClaimHandler,
      ActionCode,
      ClaimReserveUSD,
      ClaimPaidUSD,
      ClaimType,
      PolicySource,
      ClaimSource,
      Assured,
      Claimant,
      SeverityCode,
      NetClaimReserveUSD,
      NetClaimPaidUSD,
      ProductCode,
      Product,
      CauseOfLossCode,
      LossAreaCode,
      LossAreaName,
      AdvisedDate,
      TransactionDate,
      PayeeName,
      ClaimsUserName,
      ClaimsAttachmentDate,
      ClaimsClosedDate,
      GrossLossALAEIncurred,
      GrossLossIncurred,
      GrossExpenseIncurred,
      GrossSalSubIncurred,
      NetLossALAEIncurred,
      NetLossIncurred,
      NetExpenseIncurred,
      NetSalSubIncurred,
      GrossIndemnityPaid,
      GrossExpensePaid,
      GrossALAEPaid,
      GrossDefensePaid,
      GrossLitigationPaid,
      GrossLegalPaid,
      GrossSalvagePaid,
      GrossSubrogationPaid,
      NetIndemnityPaid,
      NetExpensePaid,
      NetALAEPaid,
      NetDefensePaid,
      NetLitigationPaid,
      NetLegalPaid,
      NetSalvagePaid,
      NetSubrogationPaid,
      GrossIndemnityRsrv,
      GrossExpenseRsrv,
      GrossALAERsrv,
      GrossDefenseRsrv,
      GrossLitigationRsrv,
      GrossLegalRsrv,
      GrossSalvageRsrv,
      GrossSubrogationRsrv,
      NetIndemnityRsrv,
      NetExpenseRsrv,
      NetALAERsrv,
      NetDefenseRsrv,
      NetLitigationRsrv,
      NetLegalRsrv,
      NetSalvageRsrv,
      NetSubrogationRsrv,
      DefenseDeductiblePaid,
      DefenseDeductibleReserve,
      DefenseDeductibleRecovered,
      IndemnityDeductiblePaid,
      IndemnityDeductibleReserve,
      IndemnityDeductibleRecovered,
      LAERecovered,
      IndemnityOtherRecovered,
      GrossIndExpPaid,
      GrossALAEDefLegLitPaid,
      GrossSalSubPaid,
      TotalGrossPaid,
      RecoveryAmount,
      TotalNetPaid,
      NetIndExpPaid,
      NetALAEDefLegLitPaid,
      NetSalSubPaid,
      ClaimAge,
      OpenClaimFlag,
      TransactionFlag,
      SummaryFlag,
      ClaimOpenedFlag,
      ClaimClosedFlag,
      ClaimPendingFlag,
      PaymentFlag, 
      LegacyFlag,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      ActionSeverityCode,
      PolicyLimit_USD,
      PolicyAttach_USD)
   SELECT dt.Period AS Period, 
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR AS PolicyNumber, 
      claim.CLM_MSTR_REF AS ClaimMasterRef, 
      MIN(claim.DT_LOSS_FROM) AS LossFromDate, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded') AS ClaimStatus, 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded') AS Level1CatCode, 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded') AS Level1CatName, 
      ISNULL(claim.LOSS_CAUSE_NAME, '') AS CauseofLossName, 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded') AS ClaimHandler,  
      ISNULL(claim.ACTN_CD, 'Not Coded') as ActionCode,
      0.00 AS ClaimReserveUSD,
      0.00 AS ClaimPaidUSD,
      'Not Coded' as ClaimType, 
      'TIRS' AS PolicySource,
      ISNULL(claim.CLAIM_SOURCE,'') as ClaimSource,
      ISNULL(claim.ASSRD_NAME,''),
      ISNULL(claim.CLAIMANT_NAME,''),
      ISNULL(claim.SEVERITY_CODE,'Not Coded'),
      0.00 AS NetClaimReserveUSD,
      0.00 AS NetClaimPaidUSD,
      -- Dashboard 2011:
      ISNULL(claim.PROD_CD,'Not Coded') as ProductCode,
      ISNULL(claim.PROD_NAME,'Not Coded') as Product,
      ISNULL(claim.LOSS_CAUSE_CD,'') as CauseOfLossCode,
      ISNULL(claim.LOSS_AREA_CD,'') as LossAreaCode,
      ISNULL(claim.LOSS_AREA_NAME,'') as LossAreaName,
      MIN(claim.ADVSD_DT) as AdvisedDate,
      '01/01/1900' as TransactionDate,
      'Not Coded' as PayeeName,
      'Not Coded' as ClaimsUserName,
      MIN(claim.ATTACHMENT_DT) as ClaimsAttachmentDate,
      MIN(ISNULL(claim.CLM_CLOSED_DATE,'01-01-2099')) as ClaimsClosedDate,
      0.00 as GrossLossALAEIncurred,
      0.00 as GrossLossIncurred,
      0.00 as GrossExpenseIncurred,
      0.00 as GrossSalSubIncurred,
      0.00 as NetLossALAEIncurred,
      0.00 as NetLossIncurred,
      0.00 as NetExpenseIncurred,
      0.00 as NetSalSubIncurred,
      0.00 as GrossIndemnityPaid,
      0.00 as GrossExpensePaid,
      0.00 as GrossALAEPaid,
      0.00 as GrossDefensePaid,
      0.00 as GrossLitigationPaid,
      0.00 as GrossLegalPaid,
      0.00 as GrossSalvagePaid,
      0.00 as GrossSubrogationPaid,
      0.00 as NetIndemnityPaid,
      0.00 as NetExpensePaid,
      0.00 as NetALAEPaid,
      0.00 as NetDefensePaid,
      0.00 as NetLitigationPaid,
      0.00 as NetLegalPaid,
      0.00 as NetSalvagePaid,
      0.00 as NetSubrogationPaid,
      0.00 as GrossIndemnityRsrv,
      0.00 as GrossExpenseRsrv,
      0.00 as GrossALAERsrv,
      0.00 as GrossDefenseRsrv,
      0.00 as GrossLitigationRsrv,
      0.00 as GrossLegalRsrv,
      0.00 as GrossSalvageRsrv,
      0.00 as GrossSubrogationRsrv,
      0.00 as NetIndemnityRsrv,
      0.00 as NetExpenseRsrv,
      0.00 as NetALAERsrv,
      0.00 as NetDefenseRsrv,
      0.00 as NetLitigationRsrv,
      0.00 as NetLegalRsrv,
      0.00 as NetSalvageRsrv,
      0.00 as NetSubrogationRsrv,
      0.00 as DefenseDeductiblePaid,
      0.00 as DefenseDeductibleReserve,
      0.00 as DefenseDeductibleRecovered,
      0.00 as IndemnityDeductiblePaid,
      0.00 as IndemnityDeductibleReserve,
      0.00 as IndemnityDeductibleRecovered,
      0.00 as LAERecovered,
      0.00 as IndemnityOtherRecovered,
      0.00 as GrossIndExpPaid,
      0.00 as GrossALAEDefLegLitPaid,
      0.00 as GrossSalSubPaid,
      0.00 as TotalGrossPaid,
      0.00 as RecoveryAmount,
      0.00 as TotalNetPaid,
      0.00 as NetIndExpPaid,
      0.00 as NetALAEDefLegLitPaid,
      0.00 as NetSalSubPaid,
      0 as ClaimAge, 
      0 as OpenClaimFlag,
      0 as TransactionFlag,
      1 as SummaryFlag,
      0 as ClaimOpenedFlag,
      0 as ClaimClosedFlag,
      1 as ClaimPendingFlag,
      0 as PaymentFlag, 
      0 as LegacyFlag,
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      SUBSTRING(IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded'),1,255) as ActionSeverityCode,
      MAX(pol.Limit_USD) as PolicyLimit_USD,
      MAX(pol.Attach_USD) as PolicyAttach_USD
   FROM 
       -- generate in-force limits for each policy
       (SELECT distinct d.Period, d.Date as StartDate, DATEADD(MONTH,1,d.Date) as EndDate 
           FROM dbo.StageDimension d
           INNER JOIN admin.BuildParameters p
           ON d.Period >= p.ParameterValue
           AND p.ParameterName = 'BuildStart'
           WHERE d.Date <= GETDATE()) dt
 
      -- join to claims where attachment date on or before period and closed date after
      INNER JOIN EDW_Staging.dbo.dash_TIRS_Claims_Final_New AS claim 
          ON claim.ATTACHMENT_DT < dt.EndDate
          AND CASE WHEN claim.CLM_CLOSED_DATE IS NULL THEN '01-01-2099'
                WHEN claim.CLM_CLOSED_DATE = '01-01-1900' THEN '01-01-2099'
                ELSE claim.CLM_CLOSED_DATE END >= dt.EndDate

      -- get policy level dimension members 
      INNER JOIN policydetail pol
         ON claim.PLCY_NBR = pol.PolicyNumber COLLATE Latin1_General_CI_AI

   --
   GROUP BY dt.Period,
      pol.Segment,
      pol.Region,
      pol.Office,
      pol.BusinessType,
      pol.LineOfBusiness,
      claim.PLCY_NBR, 
      claim.CLM_MSTR_REF, 
      ISNULL(claim.CLM_STAT_NAME, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_CD, 'Not Coded'), 
      ISNULL(claim.LVL1_CAT_NAME, 'Not Coded'), 
      ISNULL(claim.LOSS_CAUSE_NAME, ''), 
      ISNULL(claim.CLM_HNDLR_NAME, 'Not Coded'), 
      ISNULL(claim.ACTN_CD, 'Not Coded'), 
      ISNULL(claim.CLAIM_SOURCE, ''),
      ISNULL(claim.ASSRD_NAME, ''), 
      ISNULL(claim.CLAIMANT_NAME, ''),
      ISNULL(claim.SEVERITY_CODE, 'Not Coded'),
      ISNULL(claim.PROD_CD, 'Not Coded'),
      ISNULL(claim.PROD_NAME, 'Not Coded'),
      ISNULL(claim.LOSS_CAUSE_CD, ''),
      ISNULL(claim.LOSS_AREA_CD, ''),
      ISNULL(claim.LOSS_AREA_NAME, ''),
      pol.BrokerRegion,
      pol.Industry, 
      pol.Program,
      pol.BrokerGroup,
      pol.Broker,
      pol.SubLineOfBusiness,
      pol.PropertyCasualty,
      IsNull(claim.ACTN_SEVERITY_CODE,'Not Coded')


   /*
    * 
    * Step 19 - Tidy up dimension members for Claims data
    *
    */

   UPDATE claimdetail
      SET  ActionCode = 'Not Coded'
   -- clean up Uncoded dimension members
   WHERE ActionCode = 'Uncoded'

   UPDATE claimdetail
      SET  SeverityCode = 'Not Coded'
   -- clean up Uncoded dimension members
   WHERE SeverityCode = 'Uncoded'

   UPDATE claimdetail
      SET  Level1CatCode = 'Not Coded'
   -- clean up Uncoded dimension members
   WHERE Level1CatCode = 'Uncoded'

   UPDATE claimdetail
      SET  Level1CatName = 'Not Coded'
   -- clean up Uncoded dimension members
   WHERE Level1CatName = 'Uncoded'

   UPDATE claimdetail
      SET  ClaimHandler = 'Not Coded'
   -- clean up Uncoded dimension members
   WHERE ClaimHandler = 'Uncoded'

   UPDATE claimdetail
      SET  ClaimsUserName = 'Not Coded'
   -- clean up Uncoded dimension members
   WHERE ClaimsUserName = 'Uncoded'

   UPDATE claimdetail
      SET  ActionSeverityCode = 'Not Coded'
   -- clean up Uncoded dimension members
   WHERE ActionSeverityCode = 'Uncoded'

   UPDATE claimdetail 
      SET Office = 'Bermuda' 
   -- To get the LOB/SubLOB break, had to use original TIRS offices, manually update them now
   WHERE Office in ('IPC RE','International')


   /*
    * 
    * Step 20 - Create missing StageDimension members for Claims data
    *
    */

   INSERT INTO dbo.StageDimension
   --
   SELECT DISTINCT clm.Period,
      CONVERT(varchar,RIGHT(clm.Period,2)) + '/01/' + CONVERT(varchar,LEFT(clm.Period,4)) as Date,
      clm.Segment,
      clm.Region,
      clm.Office,
      clm.BusinessType,
      clm.LineOfBusiness
   FROM claimdetail clm
      -- find missing common dimension members through unmatched left outer join
      LEFT OUTER JOIN dbo.StageDimension dim
         ON clm.Period = dim.Period
         AND clm.Segment = dim.Segment
         AND clm.Region = dim.Region
         AND clm.Office = dim.Office
         AND clm.BusinessType = dim.BusinessType
         AND clm.LineOfBusiness = dim.LineOfBusiness
      -- unmatched left outer join after starting cutoff indicates missing dim member
      WHERE CONVERT(INT,LEFT(clm.Period,4)) >= @StartYear
         AND dim.DimensionID IS NULL     

       
   /*
    * 
    * Step 21 - Determine Dimension IDs and store data into dbo.StageClaim
    *
    */

   INSERT INTO  dbo.StageClaim (
      DimensionID,
      PolicyNumber,
      ClaimMasterRef,
      LossFromDate,
      ClaimStatus,
      Level1CatCode,
      Level1CatName,
      CauseofLossName,
      ClaimHandler,
      ActionCode,
      ClaimReserveUSD,
      ClaimPaidUSD,
      ClaimType,
      PolicySource,
      ClaimSource,
      Assured,
      Claimant,
      SeverityCode,
      NetClaimReserveUSD,
      NetClaimPaidUSD,
      ProductCode,
      Product,
      CauseOfLossCode,
      LossAreaCode,
      LossAreaName,
      AdvisedDate,
      TransactionDate,
      PayeeName,
      ClaimsUserName,
      ClaimsAttachmentDate,
      ClaimsClosedDate,
      GrossLossALAEIncurred,
      GrossLossIncurred,
      GrossExpenseIncurred,
      GrossSalSubIncurred,
      NetLossALAEIncurred,
      NetLossIncurred,
      NetExpenseIncurred,
      NetSalSubIncurred,
      GrossIndemnityPaid,
      GrossExpensePaid,
      GrossALAEPaid,
      GrossDefensePaid,
      GrossLitigationPaid,
      GrossLegalPaid,
      GrossSalvagePaid,
      GrossSubrogationPaid,
      NetIndemnityPaid,
      NetExpensePaid,
      NetALAEPaid,
      NetDefensePaid,
      NetLitigationPaid,
      NetLegalPaid,
      NetSalvagePaid,
      NetSubrogationPaid,
      GrossIndemnityRsrv,
      GrossExpenseRsrv,
      GrossALAERsrv,
      GrossDefenseRsrv,
      GrossLitigationRsrv,
      GrossLegalRsrv,
      GrossSalvageRsrv,
      GrossSubrogationRsrv,
      NetIndemnityRsrv,
      NetExpenseRsrv,
      NetALAERsrv,
      NetDefenseRsrv,
      NetLitigationRsrv,
      NetLegalRsrv,
      NetSalvageRsrv,
      NetSubrogationRsrv,
      DefenseDeductiblePaid,
      DefenseDeductibleReserve,
      DefenseDeductibleRecovered,
      IndemnityDeductiblePaid,
      IndemnityDeductibleReserve,
      IndemnityDeductibleRecovered,
      LAERecovered,
      IndemnityOtherRecovered,
      GrossIndExpPaid,
      GrossALAEDefLegLitPaid,
      GrossSalSubPaid,
      TotalGrossPaid,
      RecoveryAmount,
      TotalNetPaid,
      NetIndExpPaid,
      NetALAEDefLegLitPaid,
      NetSalSubPaid,
      ClaimAge,
      OpenClaimFlag,
      TransactionFlag,
      SummaryFlag,
      ClaimOpenedFlag,
      ClaimClosedFlag,
      ClaimPendingFlag,
      PaymentFlag, 
      LegacyFlag,
      BrokerRegion,
      Industry, 
      Program,
      BrokerGroup,
      Broker,
      SubLineOfBusiness,
      PropertyCasualty,
      ActionSeverityCode,
      PolicyLimit_USD,
      PolicyAttach_USD)
   SELECT dim.DimensionID, 
      clm.PolicyNumber,
      clm.ClaimMasterRef ,
      clm.LossFromDate,
      clm.ClaimStatus,
      clm.Level1CatCode,
      clm.Level1CatName,
      clm.CauseOfLossName,
      clm.ClaimHandler,
      clm.ActionCode, 
      clm.ClaimReserveUSD,
      clm.ClaimPaidUSD,           
      clm.ClaimType,
      clm.PolicySource,
      clm.ClaimSource,
      clm.Assured,
      clm.Claimant,
      clm.SeverityCode,
      clm.NetClaimReserveUSD,
      clm.NetClaimPaidUSD,
      clm.ProductCode,
      clm.Product,
      clm.CauseOfLossCode,
      clm.LossAreaCode,
      clm.LossAreaName,
      clm.AdvisedDate,
      clm.TransactionDate,
      clm.PayeeName,
      clm.ClaimsUserName,
      clm.ClaimsAttachmentDate,
      clm.ClaimsClosedDate,
      clm.GrossLossALAEIncurred,
      clm.GrossLossIncurred,
      clm.GrossExpenseIncurred,
      clm.GrossSalSubIncurred,
      clm.NetLossALAEIncurred,
      clm.NetLossIncurred,
      clm.NetExpenseIncurred,
      clm.NetSalSubIncurred,
      clm.GrossIndemnityPaid,
      clm.GrossExpensePaid,
      clm.GrossALAEPaid,
      clm.GrossDefensePaid,
      clm.GrossLitigationPaid,
      clm.GrossLegalPaid,
      clm.GrossSalvagePaid,
      clm.GrossSubrogationPaid,
      clm.NetIndemnityPaid,
      clm.NetExpensePaid,
      clm.NetALAEPaid,
      clm.NetDefensePaid,
      clm.NetLitigationPaid,
      clm.NetLegalPaid,
      clm.NetSalvagePaid,
      clm.NetSubrogationPaid,
      clm.GrossIndemnityRsrv,
      clm.GrossExpenseRsrv,
      clm.GrossALAERsrv,
      clm.GrossDefenseRsrv,
      clm.GrossLitigationRsrv,
      clm.GrossLegalRsrv,
      clm.GrossSalvageRsrv,
      clm.GrossSubrogationRsrv,
      clm.NetIndemnityRsrv,
      clm.NetExpenseRsrv,
      clm.NetALAERsrv,
      clm.NetDefenseRsrv,
      clm.NetLitigationRsrv,
      clm.NetLegalRsrv,
      clm.NetSalvageRsrv,
      clm.NetSubrogationRsrv,
      clm.DefenseDeductiblePaid,
      clm.DefenseDeductibleReserve,
      clm.DefenseDeductibleRecovered,
      clm.IndemnityDeductiblePaid,
      clm.IndemnityDeductibleReserve,
      clm.IndemnityDeductibleRecovered,
      clm.LAERecovered,
      clm.IndemnityOtherRecovered,
      clm.GrossIndExpPaid,
      clm.GrossALAEDefLegLitPaid,
      clm.GrossSalSubPaid,
      clm.TotalGrossPaid,
      clm.RecoveryAmount,
      clm.TotalNetPaid,
      clm.NetIndExpPaid,
      clm.NetALAEDefLegLitPaid,
      clm.NetSalSubPaid,
      clm.ClaimAge,
      clm.OpenClaimFlag,
      clm.TransactionFlag,
      clm.SummaryFlag,
      clm.ClaimOpenedFlag,
      clm.ClaimClosedFlag,
      clm.ClaimPendingFlag,
      clm.PaymentFlag, 
      clm.LegacyFlag,
      clm.BrokerRegion,
      clm.Industry, 
      clm.Program,
      clm.BrokerGroup,
      clm.Broker,
      clm.SubLineOfBusiness,
      clm.PropertyCasualty,
      clm.ActionSeverityCode,
      clm.PolicyLimit_USD,
      clm.PolicyAttach_USD
   FROM claimdetail clm
      -- join to common dimension table to get the DimensionID for this combo of dims
      INNER JOIN dbo.StageDimension dim
         ON clm.Period = dim.Period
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
            
            
      DROP TABLE claimdetail
      DROP TABLE policydetail


						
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

