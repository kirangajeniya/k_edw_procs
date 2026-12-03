
CREATE   VIEW [legacy].[currentperiod_earnings]
AS

/***************************************************************************************************************************************************************************************
The purpose of this view is to replace the daily earnings calculation & loading of current period's premium and commission data that takes around 1+ hr for some of the source systems.
The view will instead show the actual premium and commission figures for the current period from the RS tables directly without any further data loads
The moving current period can be controlled via the edw2 control tables, such that duplication of the current period earnings with the monthly earnings
****************************************************************************************************************************************************************************************/

WITH RDU
AS (
   SELECT CONVERT(VARCHAR(7), rdu.accounting_period_date, 111) COLLATE SQL_Latin1_General_CP1_CI_AS AS AccountingPeriod,
          rdu.accounting_period_date AS [Accounting Period Date],
          ISNULL(rdu.PREMIUMUSD, 0) AS [Premium (USD)],
          ISNULL(rdu.PREMIUM, 0) AS [Premium (Original)],
          ISNULL(rdu.CEDEDPREMIUMUSD, 0) AS [Ceded Premium (USD)],
          ISNULL(rdu.PREMIUMUSD, 0) + ISNULL(rdu.CEDEDPREMIUMUSD, 0) AS PremiumPlusCeded,
          ISNULL(rdu.NETPREMIUMUSD, 0) AS [Net Premium (USD)],
          ISNULL(rdu.CEDEDNETPREMIUMUSD, 0) AS [Ceded Net Premium (USD)],
          ISNULL(rdu.CEDING_COMMISSION_USD, 0) AS [Ceding Commission (USD)],
          ISNULL(rdu.BROKERAGEUSD, 0) AS [Brokerage (USD)],
          ISNULL(rdu.CEDED_BROKERAGE_USD, 0) AS [Ceded Brokerage (USD)],
          ISNULL(rdu.COMMISSIONUSD, 0) AS [Commission (USD)],
          ISNULL(rdu.COMMISION, 0) AS [Commission (Original)],
          ISNULL(rdu.CEDED_COMMISSION_USD, 0) AS [Ceded Commission (USD)],
          ISNULL(rdu.ACQUISITION_COST_USD, 0) AS [Acquisition Cost (USD)],
          ISNULL(rdu.ACQUISITIONCOST, 0) AS [Acquisition Cost (Original)],
          ISNULL(rdu.CEDED_ACQUISITION_COST_US, 0) AS [Ceded Acquisition Cost (USD)],
          ISNULL(rdu.AWAC_RI_OVERRIDE_USD, 0) AS [AWAC RI Override (USD)],
          ISNULL(rdu.CEDED_AWAC_RI_OVERRRIDE_U, 0) AS [Ceded AWAC RI Override (USD)],
          ISNULL(rdu.CEDED_TAX_USD, 0) AS [Ceded Tax (USD)],
          ISNULL(rdu.CEDED_PREM_TAX_DED_USD, 0) AS [Ceded Premium Tax Deduction (USD)],
          ISNULL(rdu.CEDEDPREMIUM, 0) AS [Ceded Premium (Original)],
          ISNULL(rdu.CEDEDNETPREMIUM, 0) AS [Ceded Net Premium (Original)],
          ISNULL(rdu.CEDED_ACQUISITION_COST, 0) AS [Ceded Acquisition Cost (Original)],
          ISNULL(rdu.CEDING_COMMISSION, 0) AS [Ceding Commission (Original)],
          CONVERT(VARCHAR(7), rdu.accounting_period_date, 111) COLLATE SQL_Latin1_General_CP1_CI_AS AS AdjAccountPeriod,
          rdu.TRANSACTIONICPFLAG COLLATE SQL_Latin1_General_CP1_CI_AS AS TransactionICPFlag,
          rdu.TRANSACTIONICP AS TransactionICP,
          ISNULL(rdu.DRW_SUBJECT_PREMIUM_ORIG, 0) AS subjectpremium,
          0 AS subjectpremiumearned_orig,
          ISNULL(rdu.DRW_SUBJECT_PREMIUM_ORIG, 0) AS subjectpremium_orig,
          rdu.solvency_II_regulatory_key,
          rdu.MBU,
          rdu.L01,
          rdu.L02,
          rdu.L03,
          rdu.L04,
          rdu.L05,
          rdu.L06,
          rdu.L07,
          rdu.L08,
          rdu.L09,
          rdu.L10,
          rdu.GD1,
          rdu.GD8,
          rdu.RPTCURR1_CD,
          rdu.RPTCURR1,
          rdu.RPTCURR2_CD,
          rdu.RPTCURR2,
          ISNULL(rdu.BROKERAGE, 0) AS [Brokerage (Original)],
          ISNULL(rdu.AWAC_RI_OVERRIDE, 0) AS [AWAC RI Override (Original)],
          rdu.REINSDESIGNATIONCODE1 COLLATE Latin1_General_CI_AI AS REINSDESIGNATIONCODE1,
          rdu.REINSDESIGNATIONCODE2 COLLATE Latin1_General_CI_AI AS REINSDESIGNATIONCODE2,
          rdu.DIRECT_MSTR_PLCY_OID,
          rdu.CEDED_MSTR_PLCY_OID,
          rdu.ORIG_ORIG_CURR_OID,
          rdu.TRANSACTION_INSURER_OID,
          rdu.TXN_BRCH_OID,
          rdu.PART_OID,
          rdu.REV_CD_OID,
          rdu.TRANSACTION_ASLOB_OID,
          rdu.JRNL_OID,
          rdu.source_key
   FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH (NOLOCK)
   WHERE rdu.accounting_period_date >= (CONVERT(VARCHAR(10), DATEADD(MONTH, -1, GETDATE() - DAY(GETDATE()) + 1), 23)))
SELECT mpd.PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS AS [Policy Number],
       rdu.AccountingPeriod,
       rdu.[Accounting Period Date],
       moc.ORIG_CURR_CD COLLATE SQL_Latin1_General_CP1_CI_AS AS OriginalCurrencyCode,
       mpd.BRANCH_NAME COLLATE SQL_Latin1_General_CP1_CI_AS AS Branch,
       MAP_TRX_BRCH.TXN_BRCH_CD COLLATE SQL_Latin1_General_CP1_CI_AS AS TransactionBranchCode,
       mpr.PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS AS CededPolicyNumber,
       mpr.PLCY_NAME COLLATE Latin1_General_CI_AI AS CededPolicyName,
       mpr.PLCY_TYPE_NAME AS CededPolicyType,
       aslob.TRANSACTION_ASLOB_NAME COLLATE SQL_Latin1_General_CP1_CI_AS AS TransactionASLOB,
       mpd.ASSMD_DIRECT_NAME COLLATE SQL_Latin1_General_CP1_CI_AS AS AssumedDirectFlag,
       mpd.RISK_LOC_ST_NAME COLLATE SQL_Latin1_General_CP1_CI_AS AS RiskLocationState,
       mpd.RISK_LOC_ST_CD COLLATE SQL_Latin1_General_CP1_CI_AS AS RiskLocationStateCode,
       mpd.RISK_LOC_CTRY_NAME COLLATE SQL_Latin1_General_CP1_CI_AS AS RiskLocationCountry,
       TRX_INSURER.TRANSACTION_INSURER_CODE COLLATE SQL_Latin1_General_CP1_CI_AS AS TransactionInsurerCode,
       TRX_INSURER.TRANSACTION_INSURER_NAME COLLATE SQL_Latin1_General_CP1_CI_AS AS TransactionInsurerName,
       CAST(0 AS MONEY) AS [Earned Premium (USD)],
       CAST(0 AS MONEY) AS [Earned Ceded Premium (USD)],
       CAST(0 AS MONEY) AS [Earned Premium Plus Earned Ceded (USD)],
       CAST(0 AS MONEY) AS [Earned Premium (Original)],
       CAST(0 AS MONEY) AS [Earned Ceded Premium (Original)],
       rdu.[Premium (USD)],
       rdu.[Premium (Original)],
       rdu.[Ceded Premium (USD)],
       rdu.PremiumPlusCeded,
       rdu.[Net Premium (USD)],
       rdu.[Ceded Net Premium (USD)],
       rdu.[Ceding Commission (USD)],
       rdu.[Brokerage (USD)],
       rdu.[Ceded Brokerage (USD)],
       rdu.[Commission (USD)],
       rdu.[Commission (Original)],
       rdu.[Ceded Commission (USD)],
       rdu.[Acquisition Cost (USD)],
       rdu.[Acquisition Cost (Original)],
       rdu.[Ceded Acquisition Cost (USD)],
       rdu.[AWAC RI Override (USD)],
       rdu.[Ceded AWAC RI Override (USD)],
       rdu.[Ceded Tax (USD)],
       rdu.[Ceded Premium Tax Deduction (USD)],
       0 AS [Earned Acquisition Cost (USD)],
       0 AS [Earned Ceded Acquisition Cost (USD)],
       0 AS [Earned Acquisition Cost (Original)],
       0 AS [Earned Ceded Acquisition Cost (Original)],
       rdu.[Ceded Premium (Original)],
       rdu.[Ceded Net Premium (Original)],
       rdu.[Ceded Acquisition Cost (Original)],
       rdu.[Ceding Commission (Original)],
       mpd.PLCY_TYPE_NAME COLLATE Latin1_General_CI_AI AS [Policy Type],
       mpd.INCEPT__1 AS [Inception Date],
       mpd.PLCY_STAT_NAME COLLATE Latin1_General_CI_AI AS [Policy Status],
       mpd.EXP__1 AS [Expiry Date],
       ATT_PLCY.EXP_DATE_GEN_WARRANTIES AS [EXP_DATE_GEN_WARRANTIES],
       mpd.PLCY_PROD_GRP_NAME COLLATE Latin1_General_CI_AI AS [Product Group Name],
       mpd.PLCY_PROD_DEPT_NAME COLLATE Latin1_General_CI_AI AS [Product Department Name],
       mpd.PLCY_PROD_DEPT_CD COLLATE Latin1_General_CI_AI AS [Product Department Code],
       mpd.PLCY_PROD_SECT_NAME COLLATE Latin1_General_CI_AI AS [Section Name],
       mpd.PLCY_PUC_NAME COLLATE Latin1_General_CI_AI AS PUC,
       mpd.PLCY_PUC_CD COLLATE Latin1_General_CI_AI AS [PUC Code],
       mpd.PLCY_COV_TYPE_CD AS [Policy Coverage Type Code],
       mpd.PLCY_COV_TYPE_NAME AS [Policy Coverage Type],
       mpd.BRKR_CD COLLATE Latin1_General_CI_AI AS [Broker Code],
       mpd.BRKR_NAME COLLATE Latin1_General_CI_AI AS [Broker Name],
       mpd.ASSRD_NAME COLLATE Latin1_General_CI_AI AS [Assured Name],
       CASE
           WHEN mpd.ASSRD_D_AND_B LIKE '0000%' THEN
               'Uncoded'
           ELSE
               mpd.ASSRD_D_AND_B
       END [Assured DBNumber],
       mpd.ASSRD_CTRY COLLATE Latin1_General_CI_AI AS [Assured Country],
       mpd.ASSRD_REG COLLATE Latin1_General_CI_AI AS [Assured Region],
       mpd.ASSRD_ST COLLATE Latin1_General_CI_AI AS [Assured State],
       mpd.UW_NAME COLLATE Latin1_General_CI_AI AS [Underwriter Name],
       CASE
           WHEN mpd.REASSRD_NAME = 'Uncoded' THEN
               ''
           ELSE
               mpd.REASSRD_NAME
       END COLLATE Latin1_General_CI_AI AS [Reassured Name],
       CASE
           WHEN mpd.ASSR_RPII_FLG IS NULL THEN
               'N'
           ELSE
               mpd.ASSR_RPII_FLG
       END COLLATE Latin1_General_CI_AI AS [Assured RPII Flag],
       CASE
           WHEN mpd.BRKR_RPII_FLG IS NULL THEN
               'N'
           ELSE
               mpd.BRKR_RPII_FLG
       END COLLATE Latin1_General_CI_AI AS [Broker RPII Flag],
       CASE
           WHEN mpd.REASSURED_RPII_FLAG IS NULL THEN
               'N'
           WHEN mpd.REASSURED_RPII_FLAG = 'Uncoded' THEN
               'N'
           ELSE
               mpd.REASSURED_RPII_FLAG
       END COLLATE Latin1_General_CI_AI AS [Reassured RPII Flag],
       0 AS [RPII Accounting Gross Premium (USD)],
       0 AS [RPII 2004 Accounting Gross Premium (USD)],
       0 AS [RPII Accounting Gross Ceded Premium (USD)],
       0 AS [RPII 2004 Accounting Gross Ceded Premium (USD)],
       0 AS [RPII Accounting Net Premium (USD)],
       0 AS [RPII 2004 Accounting Net Premium (USD)],
       0 AS [RPII Accounting Earned Premium (USD)],
       0 AS [RPII 2004 Accounting Earned Premium (USD)],
       0 AS [RPII Accounting Earned Ceded Premium (USD)],
       0 AS [RPII 2004 Accounting Earned Ceded Premium (USD)],
       0 AS [RPII Accounting Net Earned Ceded Premium (USD)],
       0 AS [RPII 2004 Accounting Net Earned Ceded Premium (USD)],
       CONVERT(DECIMAL(20, 2), sect_det.OCC_LIMIT * sect_det.OCC_EXCH_RT) AS [Max Occurrence Limit (USD)],
       CONVERT(DECIMAL(20, 2), sect_det.OCC_LIMIT * sect_det.OCC_EXCH_RT) AS [Min Occurrence Limit (USD)],
       CONVERT(DECIMAL(20, 2), sect_det.OCC_LIMIT * sect_det.OCC_EXCH_RT) AS [Avg Occurrence Limit (USD)],
       CONVERT(DECIMAL(20, 2), sect_det.OCC_PART_OF * sect_det.OCC_EXCH_RT) AS [Max Occurrence Part Of (USD)],
       CONVERT(DECIMAL(20, 2), sect_det.OCC_PART_OF * sect_det.OCC_EXCH_RT) AS [Min Occurrence Part Of (USD)],
       CONVERT(DECIMAL(20, 2), sect_det.OCC_PART_OF * sect_det.OCC_EXCH_RT) AS [Avg Occurrence Part Of (USD)],
       CONVERT(DECIMAL(20, 2), sect_det.OCC_ATTACH * sect_det.OCC_EXCH_RT) AS [Max Occurrence Attachment (USD)],
       CONVERT(DECIMAL(20, 2), sect_det.OCC_ATTACH * sect_det.OCC_EXCH_RT) AS [Min Occurrence Attachment (USD)],
       CONVERT(DECIMAL(20, 2), sect_det.OCC_ATTACH * sect_det.OCC_EXCH_RT) AS [Avg Occurrence Attachment (USD)],
       RTRIM(MAP_PARTICIPANT.PART_CD) COLLATE SQL_Latin1_General_CP1_CI_AS AS [Participant Code],
       MAP_PARTICIPANT.PART_NAME COLLATE SQL_Latin1_General_CP1_CI_AS AS [Participant Name],
       mpd.MSTR_PLCY_CD_2 COLLATE SQL_Latin1_General_CP1_CI_AS AS PolicySectionDetailCode,
       0 AS [Net Earned Premium (USD)],
       rdu.AdjAccountPeriod,
       ATT_PLCY.ICP COLLATE Latin1_General_CI_AI AS ICP,
       mpr.MSTR_PLCY_CD_2 COLLATE SQL_Latin1_General_CP1_CI_AS AS RIPolicySectionDetailCode,
       ATT_PLCY.ICP_FLAG COLLATE SQL_Latin1_General_CP1_CI_AS AS ICP_Flag,
       ATT_PLCY.US_BUSINESS_TYPE COLLATE Latin1_General_CI_AI AS USBusinessType,
       mpr.PLCY_SECT_NAME COLLATE SQL_Latin1_General_CP1_CI_AS AS RIPolicySectionName,
       rdu.TransactionICPFlag,
       rdu.TransactionICP,
       mpd.LOB_CD COLLATE Latin1_General_CI_AI AS LOB_CD,
       mpd.LOB_NAME COLLATE Latin1_General_CI_AI AS LOB_NAME,
       mpd.BRKRGRP_NAME COLLATE Latin1_General_CI_AI AS BRKRGRP_NAME,
       mpd.BRKRGRP_CD COLLATE Latin1_General_CI_AI AS BRKRGRP_CD,
       mpd.policy_source COLLATE SQL_Latin1_General_CP1_CI_AS AS PolicySource,
       mpd.BRCH_GRP_NAME COLLATE SQL_Latin1_General_CP1_CI_AS AS BranchGroup,
       ISNULL(ALM.actuariallob, 'Uncoded') COLLATE Latin1_General_CI_AI AS ActuarialLOB,
       mpd.ASSRD_NAIC COLLATE Latin1_General_CI_AI AS AssuredNAICCode,
       ATT_PLCY.POLICY_SUBPRODUCT COLLATE Latin1_General_CI_AI AS PolicySubProduct,
       NULL AS FinProdGroup,
       NULL AS DRG_RESERVEMAPPINGKEY,
       NULL AS DRG_POLICY_PRODUCT,
       NULL AS DRG_GOAL_PRODUCT_GRP,
       NULL AS DRG_PLAN_GROUP,
       NULL AS DRG_LINE_OF_BUSINESS,
       NULL AS DRG_ASSUMEDBUSINESS,
       NULL AS DRG_v_type_of_org_id,
       NULL AS DRG_POLICY_ACCOUNT_STATE,
       NULL AS drg_coverage,
       0 AS [MiscFeeUSD],
       0 AS [MiscFeeOrig],
       0 AS [Earned Misc Fee (USD)],
       0 AS [Earned Misc Fee (Original)],
       0 AS subjectpremiumearned,
       rdu.subjectpremium,
       0 AS subjectpremiumearned_orig,
       rdu.subjectpremium_orig,
       rdu.solvency_II_regulatory_key,
       ATT_PLCY.AwwFlag,
       ATT_PLCY.MasterAffiliateFlag COLLATE Latin1_General_CI_AI AS MasterAffiliateFlag,
       ATT_PLCY.MasterPolicyNumber COLLATE SQL_Latin1_General_CP1_CI_AS AS MasterPolicyNumber,
       apae.AFFILIATE_BUSINESSTYPE COLLATE Latin1_General_CI_AI AS AFFILIATE_BUSINESSTYPE,
       apae.AFFILIATE_BUSINESSTYPE_NAME COLLATE Latin1_General_CI_AI AS AFFILIATE_BUSINESSTYPE_NAME,
       apae.AFFILIATE_BRANCH COLLATE Latin1_General_CI_AI AS AFFILIATE_BRANCH,
       apae.AFFILIATE_BRANCH_CD AS AFFILIATE_BRANCH_CD,
       apae.AFFILIATE_BRANCH_NAME AS AFFILIATE_BRANCH_NAME,
       apae.AFFILIATE_BRANCH_NAME AS AFFILIATE_BRANCH_NAME_CA_AI,
       apae.AFFILIATE_DEPT COLLATE Latin1_General_CI_AI AS AFFILIATE_DEPT,
       apae.AFFILIATE_DEPT_CD COLLATE Latin1_General_CI_AI AS AFFILIATE_DEPT_CD,
       apae.AFFILIATE_DEPT_NAME COLLATE Latin1_General_CI_AI AS AFFILIATE_DEPT_NAME,
       apae.AFFILIATE_BRCH_GROUP COLLATE Latin1_General_CI_AI AS AFFILIATE_BRCH_GROUP,
       apae.Affiliate_Branch_Group_CD AS Affiliate_Branch_Group_CD,
       apae.AFFILIATE_BRANCH_GROUP_NAME AS AFFILIATE_BRANCH_GROUP_NAME,
       apae.AFFILIATE_PLCY_LOB COLLATE Latin1_General_CI_AI AS AFFILIATE_PLCY_LOB,
       apae.AFFILIATE_PLCY_LOB_CD COLLATE Latin1_General_CI_AI AS AFFILIATE_PLCY_LOB_CD,
       apae.AFFILIATE_PLCY_LOB_NAME COLLATE Latin1_General_CI_AI AS AFFILIATE_PLCY_LOB_NAME,
       apae.AFFILIATE_GL_T1CODE COLLATE Latin1_General_CI_AI AS AFFILIATE_GL_T1CODE,
       mpd.UW__1 COLLATE Latin1_General_CI_AI AS YOA,
       rdu.MBU,
       rdu.L01,
       rdu.L02,
       rdu.L03,
       rdu.L04,
       rdu.L05,
       rdu.L06,
       rdu.L07,
       rdu.L08,
       rdu.L09,
       rdu.L10,
       rdu.GD1,
       rdu.GD8,
       rdu.RPTCURR1_CD,
       rdu.RPTCURR1,
       rdu.RPTCURR2_CD,
       rdu.RPTCURR2,
       0 AS [Earned Premium (RPTCURR1)],
       0 AS [Earned Acquisition Cost (RPTCURR1)],
       0 AS [Earned Ceded Premium (RPTCURR1)],
       0 AS [Earned Ceded Acquisition Cost (RPTCURR1)],
       0 AS [Earned Misc Fee (RPTCURR1)],
       0 AS [Earned Subject Premium (RPTCURR1)],
       0 AS [Earned Premium (RPTCURR2)],
       0 AS [Earned Acquisition Cost (RPTCURR2)],
       0 AS [Earned Ceded Premium (RPTCURR2)],
       0 AS [Earned Ceded Acquisition Cost (RPTCURR2)],
       0 AS [Earned Misc Fee (RPTCURR2)],
       0 AS [Earned Subject Premium (RPTCURR2)],
       rdu.[Brokerage (Original)],
       rdu.[AWAC RI Override (Original)],
       rdu.REINSDESIGNATIONCODE1,
       rdu.REINSDESIGNATIONCODE2,
       mpd.ORIG_BRKR_CD COLLATE Latin1_General_CI_AI AS ORIGN_BRKR_CD,
       CASE
           WHEN REV.REV_CD_CD IN ( 'FSL', 'TRR' ) THEN
               REV.REV_CD_CD
           ELSE
               'PRM'
       END COLLATE Latin1_General_CI_AI AS TransactionREVCD
FROM RDU AS rdu --EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH(NOLOCK) 
    INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH (NOLOCK)
        ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID --and rdu.accounting_period_date >= (convert(varchar(10), dateadd(month, -1, getdate() - day(getdate()) + 1), 23))
    -- and rdu.accounting_period_date >= (select top 1 current_partition_date from EDW_PREPROD.dbo.partition_manager) 
    INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI AS mpr WITH (NOLOCK)
        ON mpr.BE_ID = rdu.CEDED_MSTR_PLCY_OID
    LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW apae WITH (NOLOCK)
        ON mpd.PLCY_NBR = apae.PLCY_NBR
    LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AS ATT_PLCY WITH (NOLOCK)
        ON mpd.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD
    LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW AS sect_det WITH (NOLOCK)
        ON sect_det.BE_ID = mpd.PLCY_SECT_DET
    INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS moc WITH (NOLOCK)
        ON moc.BE_ID = rdu.ORIG_ORIG_CURR_OID
    INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW AS TRX_INSURER WITH (NOLOCK)
        ON rdu.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID
           AND TRX_INSURER.END_DATE = '12/31/9999'
    INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH AS MAP_TRX_BRCH WITH (NOLOCK)
        ON rdu.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID
           AND MAP_TRX_BRCH.END_DATE = '12/31/9999'
    INNER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW AS MAP_PARTICIPANT WITH (NOLOCK)
        ON rdu.PART_OID = MAP_PARTICIPANT.BE_ID
           AND MAP_PARTICIPANT.END_DATE = '12/31/9999'
    --INNER JOIN (SELECT dateadd(month,1,control_value_date) as control_value_date FROM edw_preprod.edw2.build_control where control_name = 'edw_monthly_earnings_completed') as CVD ON 1 = 1
    --CROSS JOIN (SELECT dateadd(month,1,control_value_date) as control_value_date FROM edw_preprod.edw2.build_control where control_name = 'edw_monthly_earnings_completed') as CVD 
    LEFT JOIN EDW_PREPROD.dbo.MAP_REVENUE_CODE_EDW AS REV WITH (NOLOCK)
        ON REV.BE_ID = rdu.REV_CD_OID
           AND REV.END_DATE = '12/31/9999'
    LEFT JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW aslob WITH (NOLOCK)
        ON rdu.TRANSACTION_ASLOB_OID = aslob.BE_ID
           AND aslob.END_DATE = '12/31/9999'
    OUTER APPLY
(
    SELECT TOP 1
           *
    FROM DM_DataStandard.dbo.ActuarialLobMap ALM
    WHERE ISNULL(NULLIF(ALM.L01, '%'), ISNULL(rdu.L01, 'ZZZ')) = ISNULL(rdu.L01, 'ZZZ') COLLATE DATABASE_DEFAULT
          AND ISNULL(NULLIF(ALM.L03, '%'), ISNULL(rdu.L03, 'ZZZ')) = ISNULL(rdu.L03, 'ZZZ') COLLATE DATABASE_DEFAULT
          AND ISNULL(NULLIF(ALM.L06, '%'), ISNULL(rdu.L06, 'ZZZ')) = ISNULL(rdu.L06, 'ZZZ') COLLATE DATABASE_DEFAULT
          AND ISNULL(NULLIF(ALM.TransactionBranchCode, '%'), ISNULL(MAP_TRX_BRCH.TXN_BRCH_CD, '')) = ISNULL(
                                                                                                               MAP_TRX_BRCH.TXN_BRCH_CD,
                                                                                                               ''
                                                                                                           ) COLLATE DATABASE_DEFAULT
          AND ISNULL(NULLIF(ALM.source_key, -1), rdu.source_key) = rdu.source_key
    ORDER BY ALM.ActuarialLobMapId DESC
) ALM
WHERE 1 = 1
      --and rdu.accounting_period_date > (SELECT dateadd(month,1,control_value_date) as control_value_date FROM edw_preprod.edw2.build_control WITH(NOLOCK) where control_name = 'edw_monthly_earnings_completed' ) 
      AND rdu.[Accounting Period Date] >
      (
          SELECT DATEADD(MONTH, 1, control_value_date) AS control_value_date
          FROM EDW_PREPROD.edw2.build_control WITH (NOLOCK)
          WHERE control_name = 'edw_monthly_earnings_completed'
      )
      --AND rdu.source_key =5
      AND rdu.JRNL_OID = '486656';


