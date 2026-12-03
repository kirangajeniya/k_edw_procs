-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Audit_SRC_EDW_Compare_Insert_Audit



--SELECT * FROM etl.support.etl_alerter WHERE etl_alerter_key IN (4)
--UPDATE etl.support.etl_alerter SET schedule_override = 0 WHERE etl_alerter_key IN (4)


CREATE PROCEDURE [SSIS].[usp_LLYDS_Audit_SRC_EDW_Compare_Insert_Audit] @pnETLLoadID INT = 0
AS
    BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_Audit_SRC_EDW_Compare
* Parameters: @pnETLLoadID INT, @psAuditEmailSubject VARCHAR(4000) OUTPUT
* Purpose: Create audit results for Lloyds. This is used by the package to generate XML output
* Created By: rmotiani
* Created On: 09/24/2010
* Modified by:
* 07/12/2012	Simon Assender	Added Miami Lloyds Coverholder and changed where it went to MAP_CONTRACT for off_name to off_cd and included 15
* 02/20/2015	Tom Quinn Added logic for AWAL
**    08/19/2015  Robert Mc Gonigle  Disable old lloyds reports.
**                                   AccuRev 1620, INC0225882, CCB #5458.
*********************************************************************************************************/


        SET NOCOUNT ON

        EXEC etl.audit.log_isql_etl_start @ps_table_name = 'SSIS.usp_LLYDS_Audit_SRC_EDW_Compare_Insert_Audit'


        DECLARE @vsPrintMessage NVARCHAR(2000)= '' ,
            @vsServerName AS VARCHAR(250) ,
            @vnETLLoadID INT= 0 ,
            @vdtEntryDate DATETIME= GETDATE() ,
            @vsRowIdentifier VARCHAR(50) ,

/******************
PolicyCount
******************/
            @vnSRCPolicyCount INT= 0 ,
            @vnEDWPolicyCount INT= 0 ,
            @vnPrevEDWPolicyCount INT= 0 ,
            @vnDiffPolicyCount INT= 0 ,
            @vnMissingPolicyCount INT= 0 ,
            @vnThisLoadPolicyCount INT= 0 ,



/*************************
Gross Original Estimated
*************************/
            @vnSRCWrittenPremiumGrossOriginalEstimated MONEY= 0 ,
            @vnEDWWrittenPremiumGrossOriginalEstimated MONEY= 0 ,
            @vnPrevEDWWrittenPremiumGrossOriginalEstimated MONEY= 0 ,
            @vnDiffWrittenPremiumGrossOriginalEstimated MONEY= 0 ,
            @vnThisLoadWrittenPremiumGrossOriginalEstimated MONEY= 0 ,

/*************************
Gross Original Signed
*************************/
            @vnSRCGNSWrittenPremiumGrossOriginalSigned MONEY= 0 ,
            @vnSRCWrittenPremiumGrossOriginalSigned MONEY= 0 ,
            @vnEDWWrittenPremiumGrossOriginalSigned MONEY= 0 ,
            @vnPrevEDWWrittenPremiumGrossOriginalSigned MONEY ,
            @vnDiffWrittenPremiumGrossOriginalSigned MONEY ,
            @vnThisLoadWrittenPremiumGrossOriginalSigned MONEY ,


/******************
ClaimCount
******************/
            @vnSRCClaimCount INT= 0 ,
            @vnEDWClaimCount INT= 0 ,
            @vnPrevEDWClaimCount INT= 0 ,
            @vnDiffClaimCount INT= 0 ,
            @vnMissingClaimCount INT= 0 ,
            @vnThisLoadClaimCount INT= 0 ,
            @vnSCRClaimReserveDirectAssumed MONEY = 0 ,
            @vnSCRClaimPaymentDirectAssumed MONEY = 0 ,
            @vnDiffClaimPaymentDirectAssumed MONEY = 0 ,
            @vnDiffClaimReserveDirectAssumed MONEY = 0 ,
            @vnThisLoadClaimPaymentDirectAssumed MONEY = 0 ,
            @vnThisLoadClaimReserveDirectAssumed MONEY = 0 ,
            @vnPrevEDWClaimReserveDirectAssumed MONEY = 0 ,
            @vnPrevEDWClaimPaymentDirectAssumed MONEY = 0 ,
/********************************
Claims Reserve and Payment Direct
********************************/
            @vnEDWClaimPaymentDirect MONEY = 0 ,
            @vnEDWClaimReserveDirect MONEY = 0 ,

/********************************
Claims Reserve and Payment  Assumed 
********************************/
            @vnEDWClaimPaymentAssumed MONEY = 0 ,
            @vnEDWClaimReserveAssumed MONEY = 0 ,


/******************************

Cash
******************************/
            @vnSRCCash MONEY= 0 ,
            @vnEDWCash MONEY= 0 ,
            @vnPrevEDWCash MONEY= 0 ,
            @vnDiffCash MONEY= 0 ,
            @vnThisLoadCash MONEY= 0 ,

/*****************************

Premiums for internal audit
*****************************/
--OB Monthly
            @vnOBLKPWrittenPremiumGrossOriginalReportedDirectITD MONEY= 0 ,
            @vnOBLKPWrittenPremiumGrossOriginalReportedDirectMTD MONEY= 0 ,
            @vnOBLKPWrittenPremiumGrossOriginalReportedAssumedITD MONEY= 0 ,
            @vnOBLKPWrittenPremiumGrossOriginalReportedAssumedMTD MONEY= 0 ,

--RS
            @vnRSWrittenPremiumGrossOriginalReportedDirectITD MONEY= 0 ,
            @vnRSWrittenPremiumGrossOriginalReportedDirectMTD MONEY= 0 ,
            @vnRSWrittenPremiumGrossOriginalReportedAssumedITD MONEY= 0 ,
            @vnRSWrittenPremiumGrossOriginalReportedAssumedMTD MONEY= 0 ,

--Diff
            @vnDiffOBLKPRSWrittenPremiumGrossOriginalReportedDirectITD MONEY= 0 ,
            @vnDiffOBLKPRSWrittenPremiumGrossOriginalReportedDirectMTD MONEY= 0 ,
            @vnDiffOBLKPRSWrittenPremiumGrossOriginalReportedAssumedITD MONEY= 0 ,
            @vnDiffOBLKPRSWrittenPremiumGrossOriginalReportedAssumedMTD MONEY= 0

----variables for accounting period
        DECLARE @vdtCurrentDate DATETIME ,
            @vsAccountingPeriod VARCHAR(10)












        BEGIN TRY

/*************************
Get server name
**************************/

            SELECT  @vsServerName = CASE WHEN @@SERVERNAME LIKE '%NJT%'
                                         THEN 'NJ UAT'
                                         WHEN @@SERVERNAME LIKE '%NJP%'
                                         THEN 'NJ PROD'
                                         WHEN @@SERVERNAME LIKE '%NJC%'
                                         THEN 'NJ PROD'
                                         WHEN @@SERVERNAME LIKE '%BMT%'
                                         THEN 'BM TEST'
                                         WHEN @@SERVERNAME LIKE '%NJR%'
                                         THEN 'NJ DR'
                                    END


            SET @vnETLLoadID = @pnETLLoadID

/****************************
Clear load
****************************/

            DELETE  FROM SRC_LLOYDS_DB.audit.EDWSRCCompare
            WHERE   ETLLoadID = @vnETLLoadID



/*****************************
Get accounting period
*****************************/


            SELECT  @vdtCurrentDate = CONVERT(DATETIME, CONVERT(VARCHAR(10), GETDATE(), 101))
 
--GET the approaching closing and month end dates

            SELECT  @vsAccountingPeriod = REPLACE(ReportingMonth, '/', 'M')
            FROM    [dbo].[tvf_GetReportingPeriodDetails](GETDATE())

            SELECT  @vnPrevEDWPolicyCount = PolicyCount ,
                    @vnPrevEDWWrittenPremiumGrossOriginalEstimated = WrittenPremiumGrossOriginalEstimated ,
                    @vnPrevEDWWrittenPremiumGrossOriginalSigned = WrittenPremiumGrossOriginalSigned ,
                    @vnPrevEDWClaimCount = ClaimCount ,
                    @vnPrevEDWClaimReserveDirectAssumed = ClaimReserveDirectAssumed ,
                    @vnPrevEDWClaimPaymentDirectAssumed = ClaimPaymentDirectAssumed ,
                    @vnPrevEDWCash = Cash
            FROM    SRC_LLOYDS_DB.audit.EDWSRCCompare
            WHERE   EDWSRCCompareID = ( SELECT  MAX(EDWSRCCompareID)
                                        FROM    SRC_LLOYDS_DB.audit.EDWSRCCompare
                                        WHERE   ETLLoadID <= @vnETLLoadID
                                                AND RowIdentifier = 'EDW'
                                      )





/******************************
Get policy count
*******************************/


            SELECT  @vnSRCPolicyCount = COUNT(DISTINCT lOriginalPolicySectionKey)
                    + 8 -- adding 4 because of the policies that had their keys reused
            FROM    ( SELECT DISTINCT
                                CONVERT(VARCHAR(50), lOriginalPolicySectionKey) AS lOriginalPolicySectionKey
                      FROM      SRC_LLOYDS_DB.dbo.PolicySection PS
                                INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PS.lPolicyActivityKey = PA.lPolicyActivityKey
                                JOIN SRC_LLOYDS_DB.dbo.Policy PO ON PO.lActivePolicyActivityKey = PA.lPolicyActivityKey
                                LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = PS.lPolicySectionKey
                                LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey
                      WHERE     EIS.lEntitykey = 614
                                AND sSectionReference NOT LIKE '0%'
                                AND ( ESM.sEntitySTateMember <> 'VOID'
                                      OR sSectionReference = 'P00161V10AA'
                                    )
                      UNION ALL
                      SELECT DISTINCT
                                maporf AS lOriginalPolicySectionKey
                      FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master
                      WHERE     MACNCD IN ( 'awll', 'AWAL' )
                    ) v






            SELECT  @vnEDWPolicyCount = COUNT(DISTINCT sSectionReference)
            FROM    ( SELECT DISTINCT
                                SECT_TYPE AS sSectionReference
                      FROM      EDW_PREPROD.dbo.MAP_POLICY_DIRECT
                      WHERE     BE_ID LIKE 'LSD%'
                      UNION ALL
                      SELECT    SECTION_REFERENCE AS sSectionReference
                      FROM      EDW_PREPROD.dbo.MAP_CONTRACT
                      WHERE     PLCY_SRC = 'OPENBOX'
                                AND END_DATE = '12/31/9999'
                                AND CNTRCT_SEC <> '$NOOID'
                                AND CNTRCT_STATUS <> 'VOID'
                                AND SECTION_STATUS <> 'VOID'
                                AND SECTION_REFERENCE NOT IN ( 'P00623Q11AA',
                                                              'P00832X11AA',
                                                              'P00833F11AA' )
                      UNION ALL
                      SELECT DISTINCT
                                plcy_nbr AS sSectionReference
                      FROM      EDW_PREPROD.dbo.MAP_POLICY_DIRECT
                      WHERE     INSRD_CD IN ( 'awll', 'AWAL' )
                    ) v


/***********************
Get claims count
***********************/


            SELECT  @vnSRCClaimCount = COUNT(CS.lClaimSectionKey)
            FROM    SRC_LLOYDS_DB.dbo.ClaimSection CS
                    JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON PS.lPolicySectionKey = CS.lPolicySectionKey
                    LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = PS.lPolicySectionKey
                    LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey
            WHERE   EIS.lEntitykey = 614
                    AND sSectionReference NOT LIKE '0%'
                    AND ( ESM.sEntitySTateMember <> 'VOID'
                          OR sSectionReference = 'P00161V10AA'
                        )

            SELECT  @vnEDWClaimCount = COUNT(*)
            FROM    ( SELECT    BE_ID AS clm_cd
                      FROM      EDW_PREPROD.dbo.MAP_CLM_EDW
                      WHERE     BE_ID LIKE 'L%'
                      UNION ALL
                      SELECT DISTINCT
                                TIRS_CLM_CD
                      FROM      EDW_PREPROD.dbo.ATT_TIRS_CLM
                      WHERE     TIRS_CLM_CD LIKE 'L%'
                                AND END_DATE = '12/31/9999'
                    ) v




            SET @vnEDWClaimCount = @vnEDWClaimCount


/***********************
Get Policy count difference
************************/

            SET @vnDiffPolicyCount = @vnSRCPolicyCount - @vnEDWPolicyCount
            SET @vnThisLoadPolicyCount = @vnEDWPolicyCount
                - @vnPrevEDWPolicyCount

/**************************
Get Claims count difference
**************************/
            SET @vnDiffClaimCount = @vnSRCClaimCount - @vnEDWClaimCount
            SET @vnThisLoadClaimCount = @vnEDWClaimCount
                - @vnPrevEDWClaimCount


/************************
Get premiums
************************/

/******************
SRC
******************/


            SELECT  @vnSRCWrittenPremiumGrossOriginalEstimated = SUM(CASE
                                                              WHEN ESM.sEntitySTateMember IN (
                                                              'Submission Data Entry',
                                                              'void',
                                                              'Declined',
                                                              'Quoted' )
                                                              THEN 0
                                                              ELSE CAST(( ( PS.dActualEstimatedLinePC
                                                              / 100 )
                                                              * ( PL.dTotalRatedPremium100 ) ) AS DECIMAL(22,
                                                              2))
                                                              END) ,
                    @vnSRCWrittenPremiumGrossOriginalSigned = SUM(CASE
                                                              WHEN ESM.sEntitySTateMember IN (
                                                              'Submission Data Entry',
                                                              'void',
                                                              'Declined',
                                                              'Quoted' )
                                                              THEN 0
                                                              ELSE CAST(( ( ISNULL(PS.dActualSignedLinePC,
                                                              0) / 100 )
                                                              * ( PL.dTotalRatedPremium100 ) ) AS DECIMAL(22,
                                                              2))
                                                              END)
            FROM    src_lloyds_db.dbo.policysection ps
                    JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON ps.lPolicyActivityKey = pa.lPolicyActivityKey
                    JOIN SRC_LLOYDS_DB.dbo.Policy p ON p.lActivePolicyActivityKey = pa.lPolicyActivityKey
                    JOIN SRC_LLOYDS_DB.dbo.PolicyLiability pl ON pl.lPolicySectionKey = ps.lPolicySectionKey
                    LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = PS.lPolicySectionKey
                    LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey
                    LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c ON c.LCURRENCYKEY = pl.lLiabilityPremiumCcyKey
            WHERE   EIS.lEntitykey = 614

/* Tom Quinn - 2012-03-26 - adding Genius Singapore Lloyds as Source */

            SELECT  @vnSRCGNSWrittenPremiumGrossOriginalSigned = SUM(ZSE3.E3E3A1)
            FROM    SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1
                    INNER JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0
                    INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ZSE2 ON ZSE0.E0E0CD = ZSE2.E2E0CD ON ZSE1.E1E0CD = ZSE0.E0E0CD
                    RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP
                    RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 ON ICRUREP.IAAMCD = ZSE3.E3AMCD ON ZSE2.E2E2CD = ZSE3.E3E2CD
                                                              AND ZSE2.E2E0CD = ZSE3.E3E0CD
                    LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4 ON ZSE3.E3E4CD = ZSE4.E4E4CD
                                                              AND ZSE3.E3E2CD = ZSE4.E4E2CD
                                                              AND ZSE3.E3E0CD = ZSE4.E4E0CD
                    LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5 ON ZSE5.E5E0CD = ZSE3.E3E0CD
                                                              AND ZSE5.E5E6CD = ZSE3.E3E6CD
            WHERE   1 = 1
                    AND ( ZSE3.E3E3F1 <> N'2' )
                    AND ( ZSE5.E5RZST = '1' )
                    AND E5GRII = '1'
                    AND IAPRFG = 'y'
                    AND ZSE5.E5CNCD IN ( 'awll', 'AWAL' )
	
	/* Tom Quinn - 2012-03-26 - adding Genius Singapore Lloyds to source totals */

            SET @vnSRCWrittenPremiumGrossOriginalEstimated = @vnSRCWrittenPremiumGrossOriginalEstimated
                + @vnSRCGNSWrittenPremiumGrossOriginalSigned
            SET @vnSRCWrittenPremiumGrossOriginalSigned = @vnSRCWrittenPremiumGrossOriginalSigned
                + @vnSRCGNSWrittenPremiumGrossOriginalSigned

/***************
EDW
***************/


            SELECT  @vnEDWWrittenPremiumGrossOriginalEstimated = ISNULL(SUM(Written_Premium_Original),
                                                              0) ,
                    @vnEDWWrittenPremiumGrossOriginalSigned = ISNULL(SUM(Written_Premium_Original_Signed),
                                                              0)
            FROM    edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
            WHERE   Branch NOT IN ( 'LLOYDS', 'Miami Lloyds Coverholder', 'Lloyds China' )


 
            SELECT  @vnDiffWrittenPremiumGrossOriginalEstimated = ISNULL(( @vnSRCWrittenPremiumGrossOriginalEstimated
                                                              - @vnEDWWrittenPremiumGrossOriginalEstimated ),
                                                              0) ,
                    @vnThisLoadWrittenPremiumGrossOriginalEstimated = ISNULL(( @vnEDWWrittenPremiumGrossOriginalEstimated
                                                              - @vnPrevEDWWrittenPremiumGrossOriginalEstimated ),
                                                              0) ,
                    @vnDiffWrittenPremiumGrossOriginalSigned = ISNULL(( @vnSRCWrittenPremiumGrossOriginalSigned
                                                              - @vnEDWWrittenPremiumGrossOriginalSigned ),
                                                              0) ,
                    @vnThisLoadWrittenPremiumGrossOriginalSigned = ISNULL(( @vnEDWWrittenPremiumGrossOriginalSigned
                                                              - @vnPrevEDWWrittenPremiumGrossOriginalSigned ),
                                                              0)
 
 
 
/*************************
Claims
**************************/

            SELECT  @vnSCRClaimReserveDirectAssumed = ISNULL(SUM(CM.dTotalReserveMovementOrigShare),
                                                             0) ,
                    @vnSCRClaimPaymentDirectAssumed = ISNULL(SUM(CM.dPaidThisTimeOrigShare),
                                                             0)
            FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS ON CM.lClaimSectionKey = CS.lClaimSectionKey
                    JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON PS.lPolicySectionKey = CS.lPolicySectionKey
                    LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = PS.lPolicySectionKey
                    LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey
            WHERE   EIS.lEntitykey = 614
                    AND sSectionReference NOT LIKE '0%'
                    AND ( ESM.sEntitySTateMember <> 'VOID'
                          OR sSectionReference = 'P00161V10AA'
                        )




/*************************
EDW
**************************/
-- summary for reserve + payment by direct or assumed
            SELECT  @vnEDWClaimReserveDirect = ISNULL(SUM(CLM_RES_ORIG), 0)-- represent field FROM ClaimMovement.dTotalReserveMovementSettShare
                    ,
                    @vnEDWClaimPaymentDirect = ISNULL(SUM(CLM_PD_ORIG), 0) -- represent field FROM ClaimMovement.dPaidThisTimeSettShare
            FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
            WHERE   CLM_SECT_OID LIKE 'L%'

            SELECT  @vnEDWClaimReserveAssumed = ISNULL(SUM(CHNG_R_1
                                                           + CHNG_AC_R_1
                                                           + CHNG_RES_F_1), 0)-- represent field FROM ClaimMovement.dTotalReserveMovementSettShare
                    ,
                    @vnEDWClaimPaymentAssumed = ISNULL(SUM(IDMNT_A_1), 0)-- represent field FROM ClaimMovement.dPaidThisTimeSettShare
            FROM    EDW_PREPROD.WHSUSR.RS_RI_CLAIMS
            WHERE   CLM_CD LIKE 'L%'

/*******************************************
Find claims difference as payment or reserve
********************************************/

            SELECT  @vnDiffClaimPaymentDirectAssumed = @vnSCRClaimPaymentDirectAssumed
                    - ( @vnEDWClaimPaymentDirect + @vnEDWClaimPaymentAssumed ) ,
                    @vnDiffClaimReserveDirectAssumed = @vnSCRClaimReserveDirectAssumed
                    - ( @vnEDWClaimReserveDirect + @vnEDWClaimReserveAssumed ) ,
                    @vnThisLoadClaimReserveDirectAssumed = ( @vnEDWClaimReserveDirect
                                                             + @vnEDWClaimReserveAssumed )
                    - @vnPrevEDWClaimReserveDirectAssumed ,
                    @vnThisLoadClaimPaymentDirectAssumed = ( @vnEDWClaimPaymentDirect
                                                             + @vnEDWClaimPaymentAssumed )
                    - @vnPrevEDWClaimPaymentDirectAssumed




            SELECT  @vnSRCCash = SUM(damountshare)
            FROM    SRC_LLOYDS_DB.dbo.PolicySigning ps
                    JOIN SRC_LLOYDS_DB.dbo.PolicySection p ON ps.lPolicySectionKey = p.lPolicySectionKey
            WHERE   1 = 1
--AND p.sSectionReference IN
--(SELECTSectionReference COLLATE SQL_Latin1_General_CP1_CI_AS FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX)
                    AND ps.bDelinked = 0
                    AND p.sSectionReference NOT LIKE '00%'
---and ps.nSigningNo not in (21657,61579,61587)----execeptions---ask Dan



            SELECT  @vnEDWCash = SUM(EDWCash)
            FROM    (
---Direct
                      SELECT    SUM(CLSD_AMT_SETT) AS EDWCash
                      FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
                      WHERE     DIRECT_MSTR_PLCY_OID LIKE 'LSD%'
                      UNION ALL
--Assumed
                      SELECT    SUM(csh.NET_APPLD_AMT_SETT) AS EDWCash
                      FROM      EDW_PREPROD.WHSUSR.RS_RI_CASH csh
                                JOIN EDW_PREPROD.dbo.ATT_CONTRACT c ON c.BE_ID = csh.CONTRACT_OID
                      WHERE     c.PLCY_SRC = 'OpenBox'
                                AND c.END_DATE = '12/31/9999'
                    ) CashEDW


--SET @vnEDWCash= @vnEDWCash --+ 13880.3800
            SET @vnDiffCash = @vnSRCCash - @vnEDWCash
            SET @vnThisLoadCash = @vnEDWCash - @vnPrevEDWCash



/*********************************

OB vs RS
**********************************/


--OB Monthly

--Direct

            SELECT  @vnOBLKPWrittenPremiumGrossOriginalReportedDirectITD = SUM(Written_Premium_Original_Reporting_Monthly_Movement)
            FROM    edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
            WHERE   BusinessType = 'direct'
                    AND REPLACE(ReportingPeriod, '/', 'M') <= @vsAccountingPeriod

            SELECT  @vnOBLKPWrittenPremiumGrossOriginalReportedDirectMTD = SUM(Written_Premium_Original_Reporting_Monthly_Movement)
            FROM    edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
            WHERE   BusinessType = 'direct'
                    AND REPLACE(ReportingPeriod, '/', 'M') = @vsAccountingPeriod

---Assumed

            SELECT  @vnOBLKPWrittenPremiumGrossOriginalReportedAssumedITD = SUM(Written_Premium_Original_Reporting_Monthly_Movement)
            FROM    edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
            WHERE   BusinessType = 'assumed'
                    AND REPLACE(ReportingPeriod, '/', 'M') <= @vsAccountingPeriod


            SELECT  @vnOBLKPWrittenPremiumGrossOriginalReportedAssumedMTD = SUM(Written_Premium_Original_Reporting_Monthly_Movement)
            FROM    edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
            WHERE   BusinessType = 'assumed'
                    AND REPLACE(ReportingPeriod, '/', 'M') = @vsAccountingPeriod

---RS Direct

            SELECT  @vnRSWrittenPremiumGrossOriginalReportedDirectITD = SUM(PREMIUM)
            FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING TDS
                    JOIN EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNT_PERIOD ON TDS.ACCOUNTING_PERIOD_MONTH__ = TIME_ACCOUNT_PERIOD.BE_ID
                                                              AND TIME_ACCOUNT_PERIOD.END_DATE = '12/31/9999'
            WHERE   CONVERT(VARCHAR(20), TIME_ACCOUNT_PERIOD.MONTH_CODE) <= @vsAccountingPeriod
                    AND DIRECT_MSTR_PLCY_OID LIKE 'L%'


            SELECT  @vnRSWrittenPremiumGrossOriginalReportedDirectMTD = SUM(PREMIUM)
            FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING TDS
                    JOIN EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNT_PERIOD ON TDS.ACCOUNTING_PERIOD_MONTH__ = TIME_ACCOUNT_PERIOD.BE_ID
                                                              AND TIME_ACCOUNT_PERIOD.END_DATE = '12/31/9999'
            WHERE   CONVERT(VARCHAR(20), TIME_ACCOUNT_PERIOD.MONTH_CODE) = @vsAccountingPeriod
                    AND DIRECT_MSTR_PLCY_OID LIKE 'L%'

--RS Assumed

            SELECT  @vnRSWrittenPremiumGrossOriginalReportedAssumedITD = SUM(WRTN_PREM)
            FROM    EDW_PREPROD.WHSUSR.RS_RI_ACCT TDS
                    JOIN EDW_PREPROD.dbo.MAP_CONTRACT MC ON MC.BE_ID = TDS.CONTRACT_oid
                    JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT ON MAP_REGT_DT.BE_ID = TDS.TIRS_ACCT_RGTN_DAY__OID
            WHERE   ( ( MC.PLCY_SRC = 'TIRS'
                        AND MC.RPT_OFF_CD IN ( '10', '15', '16' )
                      )
                      OR ( MC.PLCY_SRC = 'OPENBOX' )
                    )
                    AND MC.END_DATE > GETDATE()
                    AND MC.START_DATE <= GETDATE()
                    AND MAP_REGT_DT.MONTH_CODE <= @vsAccountingPeriod

            SELECT  @vnRSWrittenPremiumGrossOriginalReportedAssumedMTD = SUM(WRTN_PREM)
            FROM    EDW_PREPROD.WHSUSR.RS_RI_ACCT TDS
                    JOIN EDW_PREPROD.dbo.MAP_CONTRACT MC ON MC.BE_ID = TDS.CONTRACT_oid
                    JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT ON MAP_REGT_DT.BE_ID = TDS.TIRS_ACCT_RGTN_DAY__OID
            WHERE   ( ( MC.PLCY_SRC = 'TIRS'
                        AND MC.RPT_OFF_CD IN ( '10', '15', '16' )
                      )
                      OR ( MC.PLCY_SRC = 'OPENBOX' )
                    )
                    AND MC.END_DATE > GETDATE()
                    AND MC.START_DATE <= GETDATE()
                    AND MAP_REGT_DT.MONTH_CODE = @vsAccountingPeriod




--Diff
            SELECT  @vnDiffOBLKPRSWrittenPremiumGrossOriginalReportedDirectITD = @vnOBLKPWrittenPremiumGrossOriginalReportedDirectITD
                    - @vnRSWrittenPremiumGrossOriginalReportedDirectITD
                    - @vnSRCGNSWrittenPremiumGrossOriginalSigned ,
                    @vnDiffOBLKPRSWrittenPremiumGrossOriginalReportedDirectMTD = @vnOBLKPWrittenPremiumGrossOriginalReportedDirectMTD
                    - @vnRSWrittenPremiumGrossOriginalReportedDirectMTD ,
                    @vnDiffOBLKPRSWrittenPremiumGrossOriginalReportedAssumedITD = @vnOBLKPWrittenPremiumGrossOriginalReportedAssumedITD
                    - @vnRSWrittenPremiumGrossOriginalReportedAssumedITD ,
                    @vnDiffOBLKPRSWrittenPremiumGrossOriginalReportedAssumedMTD = @vnOBLKPWrittenPremiumGrossOriginalReportedAssumedMTD
                    - @vnRSWrittenPremiumGrossOriginalReportedAssumedMTD


/**************************************
Insert into audit
***************************************/
            INSERT  INTO SRC_LLOYDS_DB.audit.EDWSRCCompare
                    ( ETLLoadID ,
                      EntryDate ,
                      RowIdentifier ,
                      AuditTypeID ,
                      PolicyCount ,
                      WrittenPremiumGrossOriginalEstimated ,
                      WrittenPremiumGrossOriginalSigned ,
                      ClaimCount ,
                      ClaimReserveDirectAssumed ,
                      ClaimPaymentDirectAssumed ,
                      Cash ,
                      WrittenPremiumGrossOriginalReportedDirectITD ,
                      WrittenPremiumGrossOriginalReportedDirectMTD ,
                      WrittenPremiumGrossOriginalReportedAssumedITD ,
                      WrittenPremiumGrossOriginalReportedAssumedMTD

                    )
                    SELECT  @vnETLLoadID ,
                            @vdtEntryDate ,
                            'Openbox' ,
                            1 ,
                            @vnSRCPolicyCount ,
                            @vnSRCWrittenPremiumGrossOriginalEstimated ,
                            @vnSRCWrittenPremiumGrossOriginalSigned ,
                            @vnSRCClaimCount ,
                            @vnSCRClaimReserveDirectAssumed ,
                            @vnSCRClaimPaymentDirectAssumed ,
                            @vnSRCCash ,
                            0 ,
                            0 ,
                            0 ,
                            0
                    UNION ALL
                    SELECT  @vnETLLoadID ,
                            @vdtEntryDate ,
                            'EDW' ,
                            1 ,
                            @vnEDWPolicyCount ,
                            @vnEDWWrittenPremiumGrossOriginalEstimated ,
                            @vnEDWWrittenPremiumGrossOriginalSigned ,
                            @vnEDWClaimCount ,
                            ( @vnEDWClaimReserveDirect
                              + @vnEDWClaimReserveAssumed ) ,
                            ( @vnEDWClaimPaymentDirect
                              + @vnEDWClaimPaymentAssumed ) ,
                            @vnEDWCash ,
                            0 ,
                            0 ,
                            0 ,
                            0
                    UNION ALL
                    SELECT  @vnETLLoadID ,
                            @vdtEntryDate ,
                            'Difference' ,
                            1 ,
                            @vnDiffPolicyCount ,
                            @vnDiffWrittenPremiumGrossOriginalEstimated ,
                            @vnDiffWrittenPremiumGrossOriginalSigned ,
                            @vnDiffClaimCount ,
                            @vnDiffClaimReserveDirectAssumed ,
                            @vnDiffClaimPaymentDirectAssumed ,
                            @vnDiffCash ,
                            0 ,
                            0 ,
                            0 ,
                            0
                    UNION ALL
                    SELECT  @vnETLLoadID ,
                            @vdtEntryDate ,
                            'Increment Since Last Load' ,
                            1 ,
                            @vnThisLoadPolicyCount ,
                            @vnThisLoadWrittenPremiumGrossOriginalEstimated ,
                            @vnThisLoadWrittenPremiumGrossOriginalSigned ,
                            @vnThisLoadClaimCount ,
                            @vnThisLoadClaimReserveDirectAssumed ,
                            @vnThisLoadClaimPaymentDirectAssumed ,
                            @vnThisLoadCash ,
                            0 ,
                            0 ,
                            0 ,
                            0
                    UNION ALL
                    SELECT  @vnETLLoadID ,
                            @vdtEntryDate ,
                            'Lookup OB Monthly' ,
                            2 ,
                            0 ,
                            0 ,
                            0 ,
                            0 ,
                            0 ,
                            0 ,
                            0 ,
                            @vnOBLKPWrittenPremiumGrossOriginalReportedDirectITD ,
                            @vnOBLKPWrittenPremiumGrossOriginalReportedDirectMTD ,
                            @vnOBLKPWrittenPremiumGrossOriginalReportedAssumedITD ,
                            @vnOBLKPWrittenPremiumGrossOriginalReportedAssumedMTD
                    UNION ALL
                    SELECT  @vnETLLoadID ,
                            @vdtEntryDate ,
                            'EDW Result Set' ,
                            2 ,
                            0 ,
                            0 ,
                            0 ,
                            0 ,
                            0 ,
                            0 ,
                            0 ,
                            @vnRSWrittenPremiumGrossOriginalReportedDirectITD ,
                            @vnRSWrittenPremiumGrossOriginalReportedDirectMTD ,
                            @vnRSWrittenPremiumGrossOriginalReportedAssumedITD ,
                            @vnRSWrittenPremiumGrossOriginalReportedAssumedMTD
                    UNION ALL
                    SELECT  @vnETLLoadID ,
                            @vdtEntryDate ,
                            'Difference OB and RS' ,
                            2 ,
                            0 ,
                            0 ,
                            0 ,
                            0 ,
                            0 ,
                            0 ,
                            0 ,
                            @vnDiffOBLKPRSWrittenPremiumGrossOriginalReportedDirectITD ,
                            @vnDiffOBLKPRSWrittenPremiumGrossOriginalReportedDirectMTD ,
                            @vnDiffOBLKPRSWrittenPremiumGrossOriginalReportedAssumedITD ,
                            @vnDiffOBLKPRSWrittenPremiumGrossOriginalReportedAssumedMTD

            EXEC etl.audit.log_isql_etl_end @ps_table_name = 'SSIS.usp_LLYDS_Audit_SRC_EDW_Compare_Insert_Audit' 


        END TRY

-- SELECTcount(0) FROM EDW_PREPROD.dbo.ATT_COV_EDWEND TRY

        BEGIN CATCH
            EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage---commented for now to avoid error due to string truncation
        END CATCH





        SET NOCOUNT OFF

    END




