-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Insert_DUA_Data_Stage1


CREATE PROCEDURE [SSIS].[usp_SF_Insert_DUA_Data_Stage1]
AS
    BEGIN

/**********************************************************************************************************
* SP Name:usp_SF_Insert_DUA_Data_Stage1
* Parameters: None
*			
*  
* Purpose:	Create DUA staging tables for population into Salesforce
			* Created By: tmquinn
* Created On: 08/20/2018
* Modified by:
* 08/20/2018	TQ		Initial version
* 08/11/2021	TP		Force signedlinepct to 15% for non-dua policy P028223/001 causing load faile with dups
* 

*********************************************************************************************************/


        SET NOCOUNT ON

        DECLARE @vsPrintMessage NVARCHAR(2000)= ''

        BEGIN TRY

            EXEC ETL.audit.log_isql_etl_start @ps_table_name = 'SSIS.usp_SF_Insert_DUA_Data_Stage1'

----------------- Code begins Here

-- Drop existing tables

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep01_MasterPolicyDetails' )
                DROP TABLE SRC_SF.dbo.tmp_Rep01_MasterPolicyDetails;

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep01_OpenboxPoliciesWithUMR' )
                DROP TABLE SRC_SF.dbo.tmp_Rep01_OpenboxPoliciesWithUMR;

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep01_AllMasterDetailsAndEPI' )
                DROP TABLE SRC_SF.dbo.tmp_Rep01_AllMasterDetailsAndEPI;

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep01_AllDUAClaimsDetails' )
                DROP TABLE SRC_SF.dbo.tmp_Rep01_AllDUAClaimsDetails;

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep01_AllDUAPremiumDetails' )
                DROP TABLE SRC_SF.dbo.tmp_Rep01_AllDUAPremiumDetails;

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep01_AllDUAPremiumAndClaimsDetails' )
                DROP TABLE SRC_SF.dbo.tmp_Rep01_AllDUAPremiumAndClaimsDetails;

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep01_DecCurrencyCount' )
                DROP TABLE SRC_SF.dbo.tmp_Rep01_DecCurrencyCount;

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep01_Final' )
                DROP TABLE SRC_SF.dbo.tmp_Rep01_Final;

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep01_Final_NoOriginal' )
                DROP TABLE SRC_SF.dbo.tmp_Rep01_Final_NoOriginal;

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep20_MasterPolicyDetails' )
                DROP TABLE SRC_SF.dbo.tmp_Rep20_MasterPolicyDetails;

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep20_Final' )
                DROP TABLE SRC_SF.dbo.tmp_Rep20_Final;

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep21_AllDUAPremiumDetails' )
                DROP TABLE SRC_SF.dbo.tmp_Rep21_AllDUAPremiumDetails;

            IF EXISTS ( SELECT  *
                        FROM    SRC_SF.dbo.sysobjects
                        WHERE   name = 'tmp_Rep21_Final' )
                DROP TABLE SRC_SF.dbo.tmp_Rep21_Final;



-------------------------------------------------------------------------------------------- REP01 BEGINS ******
-- Master Policy Details
            WITH    "POLICY_DIRECT0"
                      AS ( SELECT   MAP_POLICY_DIRECT.PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_NBR2] ,
                                    MAP_POLICY_DIRECT.PLCY_SECT COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT2] ,
                                    MAP_POLICY_DIRECT.PLCY_SECT_CD COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT_CD2] ,
                                    MAP_POLICY_DIRECT.MSTR_PLCY_CD_2  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_2_2 ,
                                    MAP_POLICY_DIRECT.MSTR_PLCY_CD  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_CI_AS ,
                                    MAP_POLICY_DIRECT.*
                           FROM     EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS MAP_POLICY_DIRECT
                         ),
                    "FXToPolicySectionDetailCCYAsAt"
                      AS ( SELECT   "FXRates"."ExchangeRate" AS "ExchangeRate" ,
                                    "FXRates"."JOIN_CCY_CODE" AS "JOIN_CCY_CODE"
                           FROM     "EDW_PREPROD"."dbo"."LOOKUP_FX_RATES" "FXRates"
                           WHERE    "FXRates"."JoinMonthAsAt" = ( SELECT TOP 1
                                                              ReportingMonth
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_MONTH_END
                                                              WHERE
                                                              CloseDate < GETDATE()
                                                              ORDER BY CloseDate DESC
                                                              )
                                    AND "FXRates"."JOIN_CCY_CODE" = 'USD'
                         ),
                    "FXToPolicySectionDetailUSDAsAt"
                      AS ( SELECT   "FXRates"."ExchangeRate" AS "ExchangeRate" ,
                                    "FXRates"."JOIN_CCY_CODE" AS "JOIN_CCY_CODE"
                           FROM     "EDW_PREPROD"."dbo"."LOOKUP_FX_RATES" "FXRates"
                           WHERE    "FXRates"."JoinMonthAsAt" = ( SELECT TOP 1
                                                              ReportingMonth
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_MONTH_END
                                                              WHERE
                                                              CloseDate < GETDATE()
                                                              ORDER BY CloseDate DESC
                                                              )
                         ),
                    "LOOKUP_LLOYDS_OPENBOX_binder5"
                      AS ( SELECT   "LOOKUP_LLOYDS_OPENBOX_binder"."PolicySectionDetailCode" AS "PolicySectionDetailCode" ,
                                    MIN("LOOKUP_LLOYDS_OPENBOX_binder"."RiskCode") AS "RiskCode" ,
                                    MIN("LOOKUP_LLOYDS_OPENBOX_binder"."YOA") AS "YOA"
                           FROM     "EDW_PREPROD"."dbo"."LOOKUP_LLOYDS_OPENBOX" "LOOKUP_LLOYDS_OPENBOX_binder"
                           GROUP BY "LOOKUP_LLOYDS_OPENBOX_binder"."PolicySectionDetailCode"
                         ),
                    "MAP_ORIGINAL_CURRENCY7"
                      AS ( SELECT   ORIG_CURR_CD COLLATE Latin1_General_CI_AI ORIG_CURR_CD2 ,
                                    OLD_ORIG_CURR_CD COLLATE Latin1_General_CI_AI OLD_ORIG_CURR_CD2 ,
                                    *
                           FROM     EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS MAP_ORIGINAL_CURRENCY
                         ),
                    "FXToUSDAsAt_Binder"
                      AS ( SELECT   "FXRates"."ExchangeRate" AS "ExchangeRate" ,
                                    "FXRates"."JOIN_CCY_CODE" AS "JOIN_CCY_CODE"
                           FROM     "EDW_PREPROD"."dbo"."LOOKUP_FX_RATES" "FXRates"
                           WHERE    "FXRates"."JoinMonthAsAt" = ( SELECT TOP 1
                                                              ReportingMonth
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_MONTH_END
                                                              WHERE
                                                              CloseDate < GETDATE()
                                                              ORDER BY CloseDate DESC
                                                              )
                         )
                SELECT  "D1"."C0" AS "Policy_Source" ,
                        "D1"."C1" AS "Master_Policy_Number" ,
                        "D1"."C2" AS "Master_Policy_Name" ,
                        "D1"."C3" AS "Master_Policy_Status" ,
                        "D1"."C4" AS "Master_Agreement_Type" ,
                        "D1"."C5" AS "Risk_Code" ,
                        "D1"."C6" AS "Master_UMR__Broker_Ref_" ,
                        "D1"."C7" AS "Master_Branch" ,
                        "D1"."C8" AS "Master_Policy_Inception_Date" ,
                        "D1"."C9" AS "Master_Policy_Expiry_Date" ,
                        "D1"."C10" AS "Master_Broker_Legal_Name" ,
                        "D1"."C11" AS "Master_Assured_Legal_Name" ,
                        "D1"."C12" AS "Master_Product_Department_Name" ,
                        "D1"."C13" AS "Master_Underwriter_Name" ,
                        "D1"."C14" AS "Master_Underwriting_Year" ,
                        "D1"."C15" AS "Master_Policy_Currency_Code" ,
                        SUM("D1"."C18") AS "Master_EPI__Original_" ,
                        SUM("D1"."C19") AS "Master_EPI__USD_" ,
                        "D1"."C16" AS "Master_Policy" ,
                        "D1"."C17" AS "Section_Detail_FX_Rate__CCY_As_At__"
                INTO    SRC_SF.dbo.tmp_Rep01_MasterPolicyDetails
                FROM    ( SELECT    "BINDER"."Source" AS "C0" ,
                                    LTRIM(RTRIM("BINDER"."calculatedmasterpolicy")) AS "C1" ,
                                    "POLICY_DIRECT_binder"."PLCY_NAME" AS "C2" ,
                                    "POLICY_DIRECT_binder"."PLCY_STAT_NAME" AS "C3" ,
                                    COALESCE("BINDER"."policytype",
                                             'Open Market') AS "C4" ,
                                    "LOOKUP_LLOYDS_OPENBOX_binder5"."RiskCode" AS "C5" ,
                                    "ATT_PLCY_DIRECT"."BrokerUMR" AS "C6" ,
                                    "POLICY_DIRECT_binder"."BRANCH_NAME" AS "C7" ,
                                    "POLICY_DIRECT_binder"."INCEPT__1" AS "C8" ,
                                    "POLICY_DIRECT_binder"."EXP__1" AS "C9" ,
                                    LTRIM(RTRIM("BROKER_policy_ATT_BRKR_EDW"."BRKR_LEGAL_NM")) AS "C10" ,
                                    "POLICY_DIRECT_binder"."ASSRD_LEGAL_NM" AS "C11" ,
                                    "POLICY_DIRECT_binder"."PROD_DEPT_NAME" AS "C12" ,
                                    "POLICY_DIRECT0"."UW_NAME" AS "C13" ,
                                    CASE WHEN NOT ( "LOOKUP_LLOYDS_OPENBOX_binder5"."YOA" IS NULL )
                                         THEN "LOOKUP_LLOYDS_OPENBOX_binder5"."YOA"
                                         ELSE YEAR("POLICY_DIRECT_binder"."INCEPT__1")
                                    END AS "C14" ,
                                    "MAP_ORIGINAL_CURRENCY7"."ORIG_CURR_CD" AS "C15" ,
                                    "BINDER"."policynumber" AS "C16" ,
                                    CAST("FXToPolicySectionDetailUSDAsAt"."ExchangeRate" AS DOUBLE PRECISION)
                                    / NULLIF(ISNULL("FXToPolicySectionDetailCCYAsAt"."ExchangeRate",
                                                    1000000), 0) AS "C17" ,
                                    "F_BINDER"."masterepi" AS "C18" ,
                                    "F_BINDER"."masterepi"
                                    * "FXToUSDAsAt_Binder"."ExchangeRate" AS "C19"
                          FROM      "EDW_PREPROD"."dbo"."VW_F_BINDER" "F_BINDER"
                                    LEFT OUTER JOIN "POLICY_DIRECT0" ON "POLICY_DIRECT0"."BE_ID" = "F_BINDER"."DIRECT_MSTR_PLCY_OID"
                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."ATT_BRKR_EDW" "BROKER_policy_ATT_BRKR_EDW" ON "BROKER_policy_ATT_BRKR_EDW"."BE_ID" = "POLICY_DIRECT0"."BRKR"
                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."ATT_PLCY_EDW" "ATT_PLCY_DIRECT" ON "ATT_PLCY_DIRECT"."MSTR_PLCY_CD" = "POLICY_DIRECT0"."MSTR_PLCY_CD"
                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."ATT_PLCY_SECT_DET_EDW" "ATT_PLCY_SECT_DET_DIRECT" ON "POLICY_DIRECT0"."PLCY_SECT_DET" = "ATT_PLCY_SECT_DET_DIRECT"."BE_ID"
                                    LEFT OUTER JOIN "FXToPolicySectionDetailCCYAsAt" ON NOT ( "FXToPolicySectionDetailCCYAsAt"."JOIN_CCY_CODE" IS NULL )
                                                              AND NOT ( "ATT_PLCY_SECT_DET_DIRECT"."SD_ORIG_CURR" IS NULL )
                                    LEFT OUTER JOIN "FXToPolicySectionDetailUSDAsAt" ON "FXToPolicySectionDetailUSDAsAt"."JOIN_CCY_CODE" = "ATT_PLCY_SECT_DET_DIRECT"."SD_ORIG_CURR"
                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_D_BINDER" "BINDER" ON "POLICY_DIRECT0"."PLCY_NBR" = "BINDER"."policynumber"
                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."MAP_POLICY_DIRECT" "POLICY_DIRECT_binder" ON "POLICY_DIRECT_binder"."BE_ID" = "BINDER"."DIRECT_MSTR_PLCY_OID"
                                    LEFT OUTER JOIN "LOOKUP_LLOYDS_OPENBOX_binder5" ON "POLICY_DIRECT_binder"."BE_ID" = "LOOKUP_LLOYDS_OPENBOX_binder5"."PolicySectionDetailCode"
                                    LEFT OUTER JOIN "MAP_ORIGINAL_CURRENCY7" ON "F_BINDER"."EPI_CCY" = "MAP_ORIGINAL_CURRENCY7"."OLD_ORIG_CURR_CD"
                                    LEFT OUTER JOIN "FXToUSDAsAt_Binder" ON "FXToUSDAsAt_Binder"."JOIN_CCY_CODE" = "F_BINDER"."EPI_CCY"
                          WHERE     COALESCE("BINDER"."policytype",
                                             'Open Market') LIKE 'Master%'
                                    AND NOT ( "POLICY_DIRECT_binder"."PLCY_STAT_NAME" IN (
                                              'Submission Data Entry' ) )
                        ) "D1"
                GROUP BY "D1"."C0" ,
                        "D1"."C1" ,
                        "D1"."C2" ,
                        "D1"."C3" ,
                        "D1"."C4" ,
                        "D1"."C5" ,
                        "D1"."C6" ,
                        "D1"."C7" ,
                        "D1"."C8" ,
                        "D1"."C9" ,
                        "D1"."C10" ,
                        "D1"."C11" ,
                        "D1"."C12" ,
                        "D1"."C13" ,
                        "D1"."C14" ,
                        "D1"."C15" ,
                        "D1"."C16" ,
                        "D1"."C17"

--


-- Openbox policies with UMR
            SELECT DISTINCT
                    "LOOKUP_LLOYDS_OPENBOX"."PolicyNumber" AS "Policy_Number" ,
                    "LOOKUP_LLOYDS_OPENBOX"."UMR" COLLATE Latin1_General_CI_AS AS "UMR" ,
                    "LOOKUP_LLOYDS_OPENBOX"."SignedLinePercentReporting" AS "Reporting_Line__" ,
                    "LOOKUP_LLOYDS_OPENBOX"."RiskCode" COLLATE Latin1_General_CI_AS AS "Risk_Code"
            INTO    SRC_SF.dbo.tmp_Rep01_OpenboxPoliciesWithUMR
            FROM    "EDW_PREPROD"."dbo"."LOOKUP_LLOYDS_OPENBOX" "LOOKUP_LLOYDS_OPENBOX"

-- force reporting line to 15% for P028223/001 which is causing load failure on dups
            delete FROM SRC_SF.dbo.tmp_Rep01_OpenboxPoliciesWithUMR
            where Policy_Number = 'P028223/001'

            insert into SRC_SF.dbo.tmp_Rep01_OpenboxPoliciesWithUMR
            values ('P028223/001','B60822016SG2',15.0000000,'V')

-- All Master Details and EPI
            SELECT  Policy_Source ,
                    Master_Policy_Number ,
                    Master_Policy_Name ,
                    Master_Policy_Status ,
                    Master_Agreement_Type ,
                    Risk_Code = ISNULL(q1.[Risk_Code], q2.Risk_Code) ,
                    Master_UMR = CASE WHEN ISNULL(q1.Master_UMR__Broker_Ref_,
                                                  'Uncoded') <> 'Uncoded'
                                      THEN ISNULL(q1.Master_UMR__Broker_Ref_,
                                                  'Uncoded')
                                      ELSE q2.UMR COLLATE DATABASE_DEFAULT
                                 END ,
                    q2.Reporting_Line__ ,
                    q1.Master_Branch ,
                    q1.Master_Policy_Inception_Date ,
                    q1.Master_Policy_Expiry_Date ,
                    q1.Master_Broker_Legal_Name ,
                    q1.Master_Assured_Legal_Name ,
                    q1.Master_Product_Department_Name ,
                    q1.Master_Underwriter_Name ,
                    q1.Master_Underwriting_Year ,
                    q1.Master_Policy_Currency_Code ,
                    q1.Master_EPI__Original_ ,
                    q1.Master_EPI__USD_ ,
                    MasterEPIAWShareOriginal = CASE WHEN ISNULL(q2.Reporting_Line__,
                                                              0) <> 0
                                                    THEN ( q1.Master_EPI__Original_
                                                           * q2.Reporting_Line__
                                                           / 100 )
                                                    ELSE 0
                                               END ,
                    MasterEPIAWShareUSD = CASE WHEN ISNULL(q2.Reporting_Line__,
                                                           0) <> 0
                                               THEN ( q1.Master_EPI__USD_
                                                      * q2.Reporting_Line__
                                                      / 100 )
                                               ELSE 0
                                          END ,
                    q1.Master_Policy ,
                    q1.Section_Detail_FX_Rate__CCY_As_At__
            INTO    SRC_SF.dbo.tmp_Rep01_AllMasterDetailsAndEPI
            FROM    SRC_SF.dbo.tmp_Rep01_MasterPolicyDetails q1
                    LEFT OUTER JOIN SRC_SF.dbo.tmp_Rep01_OpenboxPoliciesWithUMR q2 ON q1.Master_Policy_Number = q2.Policy_Number;

-- All DUA Claims Details
            WITH    "F_RS_Direct_Claims"
                      AS ( SELECT   1 AS CLAIM_FACT ,
                                    RS_Direct_Claim.CLM_SECT_OID CLM_BE_ID ,
                                    RS_Direct_Claim.DIRECT_MSTR_PLCY_OID AS MPD_JOIN_OID ,
                                    RS_Direct_Claim.accounting_period_date JOIN_AP_DATE ,
                                    RS_Direct_Claim.REPORTING_DAY__OID JOIN_REPORTING_DAY__OID ,
                                    RS_Direct_Claim.ENTRY_DATE_DAY__OID JOIN_ENTRY_DATE_DAY__OID ,
                                    RS_Direct_Claim.POSTING_DAY__OID JOIN_POSTING_DAY__OID ,
                                    RS_Direct_Claim.TRANSACTION_DATE_DAY__OID JOIN_TRANSACTION_DATE_DAY__OID ,
                                    MAP_POLICY_CEDED.PLCY_SECT_CD ,
                                    MAP_POLICY_CEDED.MSTR_PLCY_CD ,
                                    MAP_POLICY_CEDED.PLCY_NBR AS [CEDED_PLCY_NBR] ,
                                    MAP_POLICY_CEDED.PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS [CEDED_PLCY_NBR2] ,
                                    MAP_POLICY_CEDED.EXP__1 CededPolicyExPiryDate ,
                                    MAP_POLICY_CEDED.INCEPT__1 CededPolicyInceptionDate ,
                                    MAP_POLICY_DIRECT.INSRD_CD AS INSRD_CD ,
                                    MAP_POLICY_DIRECT.BRANCH_CD AS BRANCH_CD ,
                                    Participant.PART_CD ,
                                    Participant.PART_NAME ,
                                    RS_Direct_Claim.*
                           FROM     [EDW_PREPROD].WHSUSR.RS_DIRECT_CLAIM RS_Direct_Claim
                                    LEFT OUTER JOIN [EDW_PREPROD].dbo.MAP_POLICY_DIRECT ON MAP_POLICY_DIRECT.BE_ID = RS_Direct_Claim.DIRECT_MSTR_PLCY_OID
                                    LEFT OUTER JOIN [EDW_PREPROD].dbo.MAP_POLICY_RI
                                    AS MAP_POLICY_CEDED ON MAP_POLICY_CEDED.BE_ID = RS_Direct_Claim.CEDED_MSTR_PLCY_OID
                                    LEFT OUTER JOIN [EDW_PREPROD].dbo.MAP_PARTICIPANT_EDW Participant ON Participant.BE_ID = RS_Direct_Claim.PART_OID
                           UNION ALL
                           SELECT   0 AS CLAIM_FACT ,
                                    MAP_CLM_EDW.BE_ID CLM_BE_ID ,
                                    MAP_CLM_EDW.MSTR_PLCY_PARENT AS MPD_JOIN_OID ,
                                    MAP_CLM_EDW.ADVSD_DT JOIN_AP_DATE ,
                                    LOOKUP_TIME_PERIOD.BE_ID JOIN_REPORTING_DAY__OID ,
                                    LOOKUP_TIME_PERIOD.BE_ID JOIN_ENTRY_DATE_DAY__OID ,
                                    LOOKUP_TIME_PERIOD.BE_ID JOIN_POSTING_DAY__OID ,
                                    LOOKUP_TIME_PERIOD.BE_ID JOIN_TRANSACTION_DATE_DAY__OID ,
                                    '-9999' PLCY_SECT_CD ,
                                    '-9999' MSTR_PLCY_CD ,
                                    '-9999' [CEDED_PLCY_NBR] ,
                                    '-9999' [CEDED_PLCY_NBR2] ,
                                    NULL CededPolicyExPiryDate ,
                                    NULL CededPolicyInceptionDate ,
                                    MAP_POLICY_DIRECT.INSRD_CD AS INSRD_CD ,
                                    MAP_POLICY_DIRECT.BRANCH_CD AS BRANCH_CD ,
                                    '-9999' PART_CD ,
                                    'Uncoded' PART_NAME ,
                                    RS_Direct_Claim.*
                           FROM     [EDW_PREPROD].dbo.MAP_CLM_EDW
                                    LEFT OUTER JOIN [EDW_PREPROD].WHSUSR.RS_DIRECT_CLAIM RS_Direct_Claim ON RS_Direct_Claim.CLM_SECT_OID = 'xxx'
                                    LEFT OUTER JOIN [EDW_PREPROD].dbo.MAP_POLICY_DIRECT ON MAP_CLM_EDW.MSTR_PLCY_PARENT = MAP_POLICY_DIRECT.BE_ID
                                    LEFT OUTER JOIN [EDW_PREPROD].dbo.LOOKUP_TIME_PERIOD ON LOOKUP_TIME_PERIOD.JoinDate = MAP_CLM_EDW.ADVSD_DT
                         ),
                    "MAP_ORIGINAL_CURRENCY1"
                      AS ( SELECT   ORIG_CURR_CD COLLATE Latin1_General_CI_AI ORIG_CURR_CD2 ,
                                    OLD_ORIG_CURR_CD COLLATE Latin1_General_CI_AI OLD_ORIG_CURR_CD2 ,
                                    *
                           FROM     EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS MAP_ORIGINAL_CURRENCY
                         ),
                    "POLICY_DIRECT2"
                      AS ( SELECT   MAP_POLICY_DIRECT.PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_NBR2] ,
                                    MAP_POLICY_DIRECT.PLCY_SECT COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT2] ,
                                    MAP_POLICY_DIRECT.PLCY_SECT_CD COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT_CD2] ,
                                    MAP_POLICY_DIRECT.MSTR_PLCY_CD_2  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_2_2 ,
                                    MAP_POLICY_DIRECT.MSTR_PLCY_CD  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_CI_AS ,
                                    MAP_POLICY_DIRECT.*
                           FROM     EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS MAP_POLICY_DIRECT
                         ),
                    "RSF_All_DUA_Claims_Details"
                      AS ( SELECT   "D1"."C0" AS "Master_Policy_Number" ,
                                    "D1"."C1" AS "Detailed_Declaration_Currency_Code" ,
                                    SUM("D1"."C2") AS "Gross_Loss___ALAE_Reserve__Original_" ,
                                    SUM("D1"."C3") AS "Gross_Loss___ALAE_Paid__Original_" ,
                                    SUM("D1"."C4") AS "Gross_Loss___ALAE_Incurred__Original_" ,
                                    SUM("D1"."C5") AS "Gross_Loss___ALAE_Reserve__USD_" ,
                                    SUM("D1"."C6") AS "Gross_Loss___ALAE_Paid__USD_" ,
                                    SUM("D1"."C7") AS "Gross_Loss___ALAE_Incurred__USD_"
                           FROM     ( SELECT    LTRIM(RTRIM("BINDER"."calculatedmasterpolicy")) AS "C0" ,
                                                "MAP_ORIGINAL_CURRENCY1"."ORIG_CURR_CD" AS "C1" ,
                                                "F_RS_Direct_Claims"."CLM_RES_ORIG" AS "C2" ,
                                                "F_RS_Direct_Claims"."CLM_PD_ORIG" AS "C3" ,
                                                "F_RS_Direct_Claims"."CLM_PD_ORIG"
                                                + "F_RS_Direct_Claims"."CLM_RES_ORIG" AS "C4" ,
                                                "F_RS_Direct_Claims"."CLM_RES_USD" AS "C5" ,
                                                "F_RS_Direct_Claims"."CLM_PD_USD" AS "C6" ,
                                                "F_RS_Direct_Claims"."CLM_PD_USD"
                                                + "F_RS_Direct_Claims"."CLM_RES_USD" AS "C7"
                                      FROM      "F_RS_Direct_Claims"
                                                LEFT OUTER JOIN "MAP_ORIGINAL_CURRENCY1" ON "MAP_ORIGINAL_CURRENCY1"."BE_ID" = "F_RS_Direct_Claims"."ORIG_ORIG_CURR_OID"
                                                LEFT OUTER JOIN "POLICY_DIRECT2" ON "F_RS_Direct_Claims"."MPD_JOIN_OID" = "POLICY_DIRECT2"."BE_ID"
                                                LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_D_BINDER" "BINDER" ON "POLICY_DIRECT2"."PLCY_NBR" = "BINDER"."policynumber"
                                      WHERE     NOT ( "BINDER"."masterpolicy" IS NULL )
                                    ) "D1"
                           GROUP BY "D1"."C0" ,
                                    "D1"."C1"
                         )
                SELECT  "RSF_All_DUA_Claims_Details"."Master_Policy_Number" AS "Master_Policy_Number" ,
                        "RSF_All_DUA_Claims_Details"."Detailed_Declaration_Currency_Code" AS "Detailed_Declaration_Currency_Code" ,
                        "RSF_All_DUA_Claims_Details"."Gross_Loss___ALAE_Reserve__Original_" AS "Gross_Loss___ALAE_Reserve__Original_" ,
                        "RSF_All_DUA_Claims_Details"."Gross_Loss___ALAE_Paid__Original_" AS "Gross_Loss___ALAE_Paid__Original_" ,
                        "RSF_All_DUA_Claims_Details"."Gross_Loss___ALAE_Incurred__Original_" AS "Gross_Loss___ALAE_Incurred__Original_" ,
                        "RSF_All_DUA_Claims_Details"."Gross_Loss___ALAE_Reserve__USD_" AS "Gross_Loss___ALAE_Reserve__USD_" ,
                        "RSF_All_DUA_Claims_Details"."Gross_Loss___ALAE_Paid__USD_" AS "Gross_Loss___ALAE_Paid__USD_" ,
                        "RSF_All_DUA_Claims_Details"."Gross_Loss___ALAE_Incurred__USD_" AS "Gross_Loss___ALAE_Incurred__USD_"
                INTO    SRC_SF.dbo.tmp_Rep01_AllDUAClaimsDetails
                FROM    "RSF_All_DUA_Claims_Details"
                WHERE   "RSF_All_DUA_Claims_Details"."Gross_Loss___ALAE_Incurred__USD_" <> 0;



-- All DUA Premium Details
            WITH    "MAP_ORIGINAL_CURRENCY0"
                      AS ( SELECT   ORIG_CURR_CD COLLATE Latin1_General_CI_AI ORIG_CURR_CD2 ,
                                    OLD_ORIG_CURR_CD COLLATE Latin1_General_CI_AI OLD_ORIG_CURR_CD2 ,
                                    *
                           FROM     EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS MAP_ORIGINAL_CURRENCY
                         ),
                    "POLICY_DIRECT1"
                      AS ( SELECT   MAP_POLICY_DIRECT.PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_NBR2] ,
                                    MAP_POLICY_DIRECT.PLCY_SECT COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT2] ,
                                    MAP_POLICY_DIRECT.PLCY_SECT_CD COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT_CD2] ,
                                    MAP_POLICY_DIRECT.MSTR_PLCY_CD_2  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_2_2 ,
                                    MAP_POLICY_DIRECT.MSTR_PLCY_CD  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_CI_AS ,
                                    MAP_POLICY_DIRECT.*
                           FROM     EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS MAP_POLICY_DIRECT
                         ),
                    "RSF_AlL_DUA_Premium_Details"
                      AS ( SELECT   "D1"."C0" AS "Master_Policy_Number" ,
                                    "D1"."C1" AS "Detailed_Declaration_Currency_Code" ,
                                    SUM("D1"."C2") AS "Premium__Original_" ,
                                    SUM("D1"."C3") AS "Premium__USD_" ,
                                    SUM("D1"."C4") AS "Net_Premium__Original_" ,
                                    SUM("D1"."C5") AS "Net_Premium__USD_"
                           FROM     ( SELECT    LTRIM(RTRIM("BINDER"."calculatedmasterpolicy")) AS "C0" ,
                                                "MAP_ORIGINAL_CURRENCY0"."ORIG_CURR_CD" AS "C1" ,
                                                "F_1_RS_Direct_Underwriting"."PREMIUM" AS "C2" ,
                                                "F_1_RS_Direct_Underwriting"."PREMIUMUSD" AS "C3" ,
                                                "F_1_RS_Direct_Underwriting"."NETPREMIUM" AS "C4" ,
                                                "F_1_RS_Direct_Underwriting"."NETPREMIUMUSD" AS "C5"
                                      FROM      "EDW_PREPROD"."dbo"."VW_RS_DIRECT_UNDERWRITING" "F_1_RS_Direct_Underwriting"
                                                LEFT OUTER JOIN "MAP_ORIGINAL_CURRENCY0" ON "MAP_ORIGINAL_CURRENCY0"."BE_ID" = "F_1_RS_Direct_Underwriting"."ORIG_ORIG_CURR_OID"
                                                LEFT OUTER JOIN "POLICY_DIRECT1" ON "POLICY_DIRECT1"."BE_ID" = "F_1_RS_Direct_Underwriting"."DIRECT_MSTR_PLCY_OID"
                                                LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_D_BINDER" "BINDER" ON "POLICY_DIRECT1"."PLCY_NBR" = "BINDER"."policynumber"
                                      WHERE     NOT ( "BINDER"."masterpolicy" IS NULL )
                                    ) "D1"
                           GROUP BY "D1"."C0" ,
                                    "D1"."C1"
                         )
                SELECT  "RSF_AlL_DUA_Premium_Details"."Master_Policy_Number" AS "Master_Policy_Number" ,
                        "RSF_AlL_DUA_Premium_Details"."Detailed_Declaration_Currency_Code" AS "Detailed_Declaration_Currency_Code" ,
                        "RSF_AlL_DUA_Premium_Details"."Premium__Original_" AS "Premium__Original_" ,
                        "RSF_AlL_DUA_Premium_Details"."Premium__USD_" AS "Premium__USD_" ,
                        "RSF_AlL_DUA_Premium_Details"."Net_Premium__Original_" AS "Net_Premium__Original_" ,
                        "RSF_AlL_DUA_Premium_Details"."Net_Premium__USD_" AS "Net_Premium__USD_"
                INTO    SRC_SF.dbo.tmp_Rep01_AllDUAPremiumDetails
                FROM    "RSF_AlL_DUA_Premium_Details"
                WHERE   "RSF_AlL_DUA_Premium_Details"."Premium__Original_" <> 0;


-- All DUA Premium and Claims Details
            SELECT  COALESCE(q1.Master_Policy_Number, q2.Master_Policy_Number) Master_Policy_Number ,
                    COALESCE(q1.Detailed_Declaration_Currency_Code,
                             q2.Detailed_Declaration_Currency_Code) Detailed_Declaration_Currency_Code ,
                    ISNULL(q1.Premium__Original_, 0) Premium__Original_ ,
                    ISNULL(q1.Premium__USD_, 0) Premium__USD_ ,
                    ISNULL(q1.Net_Premium__Original_, 0) Net_Premium__Original_ ,
                    ISNULL(q1.Net_Premium__USD_, 0) Net_Premium__USD_ ,
                    ISNULL(q2.Gross_Loss___ALAE_Reserve__Original_, 0) Gross_Loss___ALAE_Reserve__Original_ ,
                    ISNULL(q2.Gross_Loss___ALAE_Paid__Original_, 0) Gross_Loss___ALAE_Paid__Original_ ,
                    ISNULL(q2.Gross_Loss___ALAE_Incurred__Original_, 0) Gross_Loss___ALAE_Incurred__Original_ ,
                    ISNULL(q2.Gross_Loss___ALAE_Reserve__USD_, 0) Gross_Loss___ALAE_Reserve__USD_ ,
                    ISNULL(q2.Gross_Loss___ALAE_Paid__USD_, 0) Gross_Loss___ALAE_Paid__USD_ ,
                    ISNULL(q2.Gross_Loss___ALAE_Incurred__USD_, 0) Gross_Loss___ALAE_Incurred__USD_
            INTO    SRC_SF.dbo.tmp_Rep01_AllDUAPremiumAndClaimsDetails
            FROM    SRC_SF.dbo.tmp_Rep01_AllDUAPremiumDetails q1
                    FULL OUTER JOIN SRC_SF.dbo.tmp_Rep01_AllDUAClaimsDetails q2 ON q1.Master_Policy_Number = q2.Master_Policy_Number
                                                              AND q1.Detailed_Declaration_Currency_Code = q2.Detailed_Declaration_Currency_Code;



-- Dec Currency Code Count Temp table
            SELECT  Master_Policy_Number ,
                    COUNT(DISTINCT Detailed_Declaration_Currency_Code) AS CountDetailed_Declaration_Currency_Code
            INTO    SRC_SF.dbo.tmp_Rep01_DecCurrencyCount
            FROM    SRC_SF.dbo.tmp_Rep01_AllDUAPremiumAndClaimsDetails
            GROUP BY Master_Policy_Number

-- Main / Rep01 Final Query
            SELECT  Policy_Source Master_Policy_Source ,
                    COALESCE(q1.Master_Policy_Number, q2.Master_Policy_Number) Master_Policy_Number ,
                    q1.Master_Policy_Name ,
                    q1.Master_Policy_Status ,
                    q1.Master_Agreement_Type ,
                    ISNULL(q1.Master_UMR, 'Uncoded') Master_UMR ,
                    ISNULL(q1.Reporting_Line__, 0) Reporting_Line__ ,
                    q1.Master_Branch ,
                    q1.Master_Policy_Inception_Date ,
                    q1.Master_Policy_Expiry_Date ,
                    q1.Master_Broker_Legal_Name ,
                    q1.Master_Assured_Legal_Name ,
                    q1.Master_Product_Department_Name ,
                    q1.Master_Underwriter_Name ,
                    q1.Master_Underwriting_Year ,
                    q1.Master_Policy_Currency_Code ,
		-- calcs here
                    ISNULL(q3.CountDetailed_Declaration_Currency_Code, 0) CountDetailed_Declaration_Currency_Code ,
                    Master_EPI__Original_calc = CASE WHEN ISNULL(q3.CountDetailed_Declaration_Currency_Code,
                                                              0) <> 0
                                                     THEN q1.Master_EPI__Original_
                                                          / q3.CountDetailed_Declaration_Currency_Code
                                                     ELSE q1.Master_EPI__Original_
                                                END ,
                    Master_EPI__USD_calc = CASE WHEN ISNULL(q3.CountDetailed_Declaration_Currency_Code,
                                                            0) <> 0
                                                THEN q1.Master_EPI__USD_
                                                     / q3.CountDetailed_Declaration_Currency_Code
                                                ELSE q1.Master_EPI__USD_
                                           END ,
                    MasterEPIAWShareOriginal_calc = CASE WHEN ISNULL(q3.CountDetailed_Declaration_Currency_Code,
                                                              0) <> 0
                                                         THEN q1.MasterEPIAWShareOriginal
                                                              / q3.CountDetailed_Declaration_Currency_Code
                                                         ELSE q1.MasterEPIAWShareOriginal
                                                    END ,
                    MasterEPIAWShareUSD_calc = CASE WHEN ISNULL(q3.CountDetailed_Declaration_Currency_Code,
                                                              0) <> 0
                                                    THEN q1.MasterEPIAWShareUSD
                                                         / q3.CountDetailed_Declaration_Currency_Code
                                                    ELSE q1.MasterEPIAWShareUSD
                                               END ,
		-- end calcs
                    ISNULL(q2.Detailed_Declaration_Currency_Code, 'Uncoded') Detailed_Declaration_Currency_Code ,
                    ISNULL(q2.Premium__Original_, 0) Premium__Original_ ,
                    ISNULL(q2.Premium__USD_, 0) Premium__USD_ ,
                    ISNULL(q2.Net_Premium__Original_, 0) Net_Premium__Original_ ,
                    ISNULL(q2.Net_Premium__USD_, 0) Net_Premium__USD_ ,
                    ISNULL(q2.Gross_Loss___ALAE_Reserve__Original_, 0) Gross_Loss___ALAE_Reserve__Original_ ,
                    ISNULL(q2.Gross_Loss___ALAE_Paid__Original_, 0) Gross_Loss___ALAE_Paid__Original_ ,
                    ISNULL(q2.Gross_Loss___ALAE_Incurred__Original_, 0) Gross_Loss___ALAE_Incurred__Original_ ,
                    ISNULL(q2.Gross_Loss___ALAE_Reserve__USD_, 0) Gross_Loss___ALAE_Reserve__USD_ ,
                    ISNULL(q2.Gross_Loss___ALAE_Paid__USD_, 0) Gross_Loss___ALAE_Paid__USD_ ,
                    ISNULL(q2.Gross_Loss___ALAE_Incurred__USD_, 0) Gross_Loss___ALAE_Incurred__USD_
            INTO    SRC_SF.dbo.tmp_Rep01_Final
            FROM    SRC_SF.dbo.tmp_Rep01_AllMasterDetailsAndEPI q1
                    LEFT OUTER JOIN SRC_SF.dbo.tmp_Rep01_DecCurrencyCount q3 ON q3.Master_Policy_Number = q1.Master_Policy_Number
                    FULL OUTER JOIN SRC_SF.dbo.tmp_Rep01_AllDUAPremiumAndClaimsDetails q2 ON q1.Master_Policy_Number = q2.Master_Policy_Number
            ORDER BY 2

-- Rep01 Final without Original Currency or Currency Code
            SELECT  Policy_Source Master_Policy_Source ,
                    COALESCE(q1.Master_Policy_Number, q2.Master_Policy_Number) Master_Policy_Number ,
                    q1.Master_Policy_Name ,
                    q1.Master_Policy_Status ,
                    q1.Master_Agreement_Type ,
                    ISNULL(q1.Master_UMR, 'Uncoded') Master_UMR ,
                    ISNULL(q1.Reporting_Line__, 0) Reporting_Line__ ,
                    q1.Master_Branch ,
                    q1.Master_Policy_Inception_Date ,
                    q1.Master_Policy_Expiry_Date ,
                    q1.Master_Broker_Legal_Name ,
                    q1.Master_Assured_Legal_Name ,
                    q1.Master_Product_Department_Name ,
                    q1.Master_Underwriter_Name ,
                    q1.Master_Underwriting_Year ,
                    q1.Master_Policy_Currency_Code ,
		-- calcs here
                    MAX(ISNULL(q3.CountDetailed_Declaration_Currency_Code, 0)) CountDetailed_Declaration_Currency_Code ,
        --Master_EPI__Original_calc = CASE WHEN ISNULL(q3.CountDetailed_Declaration_Currency_Code,
        --                                             0) <> 0
        --                                 THEN q1.Master_EPI__Original_
        --                                      / q3.CountDetailed_Declaration_Currency_Code
        --                                 ELSE q1.Master_EPI__Original_
        --                            END ,
                    Master_EPI__USD_calc = CASE WHEN MAX(ISNULL(q3.CountDetailed_Declaration_Currency_Code,
                                                              0)) <> 0
                                                THEN SUM(q1.Master_EPI__USD_
                                                         / q3.CountDetailed_Declaration_Currency_Code)
                                                ELSE SUM(q1.Master_EPI__USD_)
                                           END ,
        --MasterEPIAWShareOriginal_calc = CASE WHEN ISNULL(q3.CountDetailed_Declaration_Currency_Code,
        --                                                 0) <> 0
         --                                    THEN q1.MasterEPIAWShareOriginal
           --                                       / q3.CountDetailed_Declaration_Currency_Code
             --                                ELSE q1.MasterEPIAWShareOriginal
               --                         END ,
                    MasterEPIAWShareUSD_calc = CASE WHEN MAX(ISNULL(q3.CountDetailed_Declaration_Currency_Code,
                                                              0)) <> 0
                                                    THEN SUM(q1.MasterEPIAWShareUSD
                                                             / q3.CountDetailed_Declaration_Currency_Code)
                                                    ELSE SUM(q1.MasterEPIAWShareUSD)
                                               END ,
		-- end calcs
        --ISNULL(q2.Detailed_Declaration_Currency_Code, 'Uncoded') Detailed_Declaration_Currency_Code ,
        --ISNULL(q2.Premium__Original_, 0) Premium__Original_ ,
                    SUM(ISNULL(q2.Premium__USD_, 0)) Premium__USD_ ,
        --ISNULL(q2.Net_Premium__Original_, 0) Net_Premium__Original_ ,
                    SUM(ISNULL(q2.Net_Premium__USD_, 0)) Net_Premium__USD_ ,
        --ISNULL(q2.Gross_Loss___ALAE_Reserve__Original_, 0) Gross_Loss___ALAE_Reserve__Original_ ,
        --ISNULL(q2.Gross_Loss___ALAE_Paid__Original_, 0) Gross_Loss___ALAE_Paid__Original_ ,
        --ISNULL(q2.Gross_Loss___ALAE_Incurred__Original_, 0) Gross_Loss___ALAE_Incurred__Original_ ,
                    SUM(ISNULL(q2.Gross_Loss___ALAE_Reserve__USD_, 0)) Gross_Loss___ALAE_Reserve__USD_ ,
                    SUM(ISNULL(q2.Gross_Loss___ALAE_Paid__USD_, 0)) Gross_Loss___ALAE_Paid__USD_ ,
                    SUM(ISNULL(q2.Gross_Loss___ALAE_Incurred__USD_, 0)) Gross_Loss___ALAE_Incurred__USD_
            INTO    SRC_SF.dbo.tmp_Rep01_Final_NoOriginal
            FROM    SRC_SF.dbo.tmp_Rep01_AllMasterDetailsAndEPI q1
                    LEFT OUTER JOIN SRC_SF.dbo.tmp_Rep01_DecCurrencyCount q3 ON q3.Master_Policy_Number = q1.Master_Policy_Number
                    FULL OUTER JOIN SRC_SF.dbo.tmp_Rep01_AllDUAPremiumAndClaimsDetails q2 ON q1.Master_Policy_Number = q2.Master_Policy_Number
---WHERE   COALESCE(q1.Master_Policy_Number, q2.Master_Policy_Number) IN ('C020017/004', 'P11552N16A' )
GROUP BY            Policy_Source ,
                    COALESCE(q1.Master_Policy_Number, q2.Master_Policy_Number) ,
                    q1.Master_Policy_Name ,
                    q1.Master_Policy_Status ,
                    q1.Master_Agreement_Type ,
                    ISNULL(q1.Master_UMR, 'Uncoded') ,
                    ISNULL(q1.Reporting_Line__, 0) ,
                    q1.Master_Branch ,
                    q1.Master_Policy_Inception_Date ,
                    q1.Master_Policy_Expiry_Date ,
                    q1.Master_Broker_Legal_Name ,
                    q1.Master_Assured_Legal_Name ,
                    q1.Master_Product_Department_Name ,
                    q1.Master_Underwriter_Name ,
                    q1.Master_Underwriting_Year ,
                    q1.Master_Policy_Currency_Code
            ORDER BY 2;

-------------------------------------------------------------------------------------------- REP01 ENDS ******


-- Rep20 Binder Renewal Diary
-- Master Policy Details
-------------------------------------------------------------------------------------------- REP20 BEGINS ******
            WITH    "POLICY_DIRECT0"
                      AS ( SELECT   MAP_POLICY_DIRECT.PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_NBR2] ,
                                    MAP_POLICY_DIRECT.PLCY_SECT COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT2] ,
                                    MAP_POLICY_DIRECT.PLCY_SECT_CD COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT_CD2] ,
                                    MAP_POLICY_DIRECT.MSTR_PLCY_CD_2  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_2_2 ,
                                    MAP_POLICY_DIRECT.MSTR_PLCY_CD  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_CI_AS ,
                                    MAP_POLICY_DIRECT.*
                           FROM     EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS MAP_POLICY_DIRECT
                         ),
                    "FXToPolicySectionDetailCCYAsAt"
                      AS ( SELECT   "FXRates"."ExchangeRate" AS "ExchangeRate" ,
                                    "FXRates"."JOIN_CCY_CODE" AS "JOIN_CCY_CODE"
                           FROM     "EDW_PREPROD"."dbo"."LOOKUP_FX_RATES" "FXRates"
                           WHERE    "FXRates"."JoinMonthAsAt" = ( SELECT TOP 1
                                                              ReportingMonth
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_MONTH_END
                                                              WHERE
                                                              CloseDate < GETDATE()
                                                              ORDER BY CloseDate DESC
                                                              )
                                    AND "FXRates"."JOIN_CCY_CODE" = 'USD'
                         ),
                    "FXToPolicySectionDetailUSDAsAt"
                      AS ( SELECT   "FXRates"."ExchangeRate" AS "ExchangeRate" ,
                                    "FXRates"."JOIN_CCY_CODE" AS "JOIN_CCY_CODE"
                           FROM     "EDW_PREPROD"."dbo"."LOOKUP_FX_RATES" "FXRates"
                           WHERE    "FXRates"."JoinMonthAsAt" = ( SELECT TOP 1
                                                              ReportingMonth
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_MONTH_END
                                                              WHERE
                                                              CloseDate < GETDATE()
                                                              ORDER BY CloseDate DESC
                                                              )
                         ),
                    "LOOKUP_LLOYDS_OPENBOX_binder5"
                      AS ( SELECT   "LOOKUP_LLOYDS_OPENBOX_binder"."PolicySectionDetailCode" AS "PolicySectionDetailCode" ,
                                    MIN("LOOKUP_LLOYDS_OPENBOX_binder"."RiskCode") AS "RiskCode" ,
                                    MIN("LOOKUP_LLOYDS_OPENBOX_binder"."YOA") AS "YOA"
                           FROM     "EDW_PREPROD"."dbo"."LOOKUP_LLOYDS_OPENBOX" "LOOKUP_LLOYDS_OPENBOX_binder"
                           GROUP BY "LOOKUP_LLOYDS_OPENBOX_binder"."PolicySectionDetailCode"
                         ),
                    "MAP_ORIGINAL_CURRENCY7"
                      AS ( SELECT   ORIG_CURR_CD COLLATE Latin1_General_CI_AI ORIG_CURR_CD2 ,
                                    OLD_ORIG_CURR_CD COLLATE Latin1_General_CI_AI OLD_ORIG_CURR_CD2 ,
                                    *
                           FROM     EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS MAP_ORIGINAL_CURRENCY
                         ),
                    "FXToUSDAsAt_Binder"
                      AS ( SELECT   "FXRates"."ExchangeRate" AS "ExchangeRate" ,
                                    "FXRates"."JOIN_CCY_CODE" AS "JOIN_CCY_CODE"
                           FROM     "EDW_PREPROD"."dbo"."LOOKUP_FX_RATES" "FXRates"
                           WHERE    "FXRates"."JoinMonthAsAt" = ( SELECT TOP 1
                                                              ReportingMonth
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_MONTH_END
                                                              WHERE
                                                              CloseDate < GETDATE()
                                                              ORDER BY CloseDate DESC
                                                              )
                         )
                SELECT  "D1"."C0" AS "Policy_Source" ,
                        "D1"."C1" AS "Master_Policy_Number" ,
                        "D1"."C2" AS "Master_Policy_Name" ,
                        "D1"."C3" AS "Master_Policy_Status" ,
                        "D1"."C4" AS "Renewal_Business" ,
                        "D1"."C5" AS "Master_Agreement_Type" ,
                        "D1"."C6" AS "Risk_Code" ,
                        "D1"."C7" AS "Master_UMR__Broker_Ref_" ,
                        "D1"."C8" AS "Master_Branch" ,
                        "D1"."C9" AS "Master_Policy_Inception_Date" ,
                        "D1"."C10" AS "Master_Policy_Expiry_Date" ,
                        "D1"."C11" AS "Master_Broker_Legal_Name" ,
                        "D1"."C12" AS "Master_Assured_Legal_Name" ,
                        "D1"."C13" AS "Master_Product_Department_Name" ,
                        "D1"."C14" AS "Line_Of_Business__LOB_" ,
                        "D1"."C15" AS "Master_Underwriter_Name" ,
                        "D1"."C16" AS "Master_Underwriting_Year" ,
                        "D1"."C17" AS "Master_Policy_Currency_Code" ,
                        SUM("D1"."C20") AS "Master_EPI__Original_" ,
                        SUM("D1"."C21") AS "Master_EPI__USD_" ,
                        "D1"."C18" AS "Master_Policy" ,
                        "D1"."C19" AS "Section_Detail_FX_Rate__CCY_As_At__"
                INTO    SRC_SF.dbo.tmp_Rep20_MasterPolicyDetails
                FROM    ( SELECT    "BINDER"."Source" AS "C0" ,
                                    LTRIM(RTRIM("BINDER"."calculatedmasterpolicy")) AS "C1" ,
                                    "POLICY_DIRECT_binder"."PLCY_NAME" AS "C2" ,
                                    "POLICY_DIRECT_binder"."PLCY_STAT_NAME" AS "C3" ,
                                    "POLICY_DIRECT0"."RENEW_BUS_NAME" AS "C4" ,
                                    COALESCE("BINDER"."policytype",
                                             'Open Market') AS "C5" ,
                                    "LOOKUP_LLOYDS_OPENBOX_binder5"."RiskCode" AS "C6" ,
                                    "ATT_PLCY_DIRECT"."BrokerUMR" AS "C7" ,
                                    "POLICY_DIRECT_binder"."BRANCH_NAME" AS "C8" ,
                                    "POLICY_DIRECT_binder"."INCEPT__1" AS "C9" ,
                                    "POLICY_DIRECT_binder"."EXP__1" AS "C10" ,
                                    LTRIM(RTRIM("BROKER_policy_ATT_BRKR_EDW"."BRKR_LEGAL_NM")) AS "C11" ,
                                    "POLICY_DIRECT_binder"."ASSRD_LEGAL_NM" AS "C12" ,
                                    "POLICY_DIRECT_binder"."PROD_DEPT_NAME" AS "C13" ,
                                    "LOOKUP_PRODUCT_DEPT_LOB_PLCY"."LOB" AS "C14" ,
                                    "POLICY_DIRECT0"."UW_NAME" AS "C15" ,
                                    CASE WHEN NOT ( "LOOKUP_LLOYDS_OPENBOX_binder5"."YOA" IS NULL )
                                         THEN "LOOKUP_LLOYDS_OPENBOX_binder5"."YOA"
                                         ELSE YEAR("POLICY_DIRECT_binder"."INCEPT__1")
                                    END AS "C16" ,
                                    "MAP_ORIGINAL_CURRENCY7"."ORIG_CURR_CD" AS "C17" ,
                                    "BINDER"."policynumber" AS "C18" ,
                                    CAST("FXToPolicySectionDetailUSDAsAt"."ExchangeRate" AS DOUBLE PRECISION)
                                    / NULLIF(ISNULL("FXToPolicySectionDetailCCYAsAt"."ExchangeRate",
                                                    1000000), 0) AS "C19" ,
                                    "F_BINDER"."masterepi" AS "C20" ,
                                    "F_BINDER"."masterepi"
                                    * "FXToUSDAsAt_Binder"."ExchangeRate" AS "C21"
                          FROM      "EDW_PREPROD"."dbo"."VW_F_BINDER" "F_BINDER"
                                    LEFT OUTER JOIN "POLICY_DIRECT0" ON "POLICY_DIRECT0"."BE_ID" = "F_BINDER"."DIRECT_MSTR_PLCY_OID"
                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."ATT_BRKR_EDW" "BROKER_policy_ATT_BRKR_EDW" ON "BROKER_policy_ATT_BRKR_EDW"."BE_ID" = "POLICY_DIRECT0"."BRKR"
                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."ATT_PLCY_EDW" "ATT_PLCY_DIRECT" ON "ATT_PLCY_DIRECT"."MSTR_PLCY_CD" = "POLICY_DIRECT0"."MSTR_PLCY_CD"
                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."ATT_PLCY_SECT_DET_EDW" "ATT_PLCY_SECT_DET_DIRECT" ON "POLICY_DIRECT0"."PLCY_SECT_DET" = "ATT_PLCY_SECT_DET_DIRECT"."BE_ID"
                                    LEFT OUTER JOIN "FXToPolicySectionDetailCCYAsAt" ON NOT ( "FXToPolicySectionDetailCCYAsAt"."JOIN_CCY_CODE" IS NULL )
                                                              AND NOT ( "ATT_PLCY_SECT_DET_DIRECT"."SD_ORIG_CURR" IS NULL )
                                    LEFT OUTER JOIN "FXToPolicySectionDetailUSDAsAt" ON "FXToPolicySectionDetailUSDAsAt"."JOIN_CCY_CODE" = "ATT_PLCY_SECT_DET_DIRECT"."SD_ORIG_CURR"
                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_D_BINDER" "BINDER" ON "POLICY_DIRECT0"."PLCY_NBR" = "BINDER"."policynumber"
                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."MAP_POLICY_DIRECT" "POLICY_DIRECT_binder" ON "POLICY_DIRECT_binder"."BE_ID" = "BINDER"."DIRECT_MSTR_PLCY_OID"
                                    LEFT OUTER JOIN "LOOKUP_LLOYDS_OPENBOX_binder5" ON "POLICY_DIRECT_binder"."BE_ID" = "LOOKUP_LLOYDS_OPENBOX_binder5"."PolicySectionDetailCode"
                                    LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_PRODUCT_DEPT_LOB" "LOOKUP_PRODUCT_DEPT_LOB_PLCY" ON "LOOKUP_PRODUCT_DEPT_LOB_PLCY"."Product Group Code" = "POLICY_DIRECT0"."PLCY_PROD_GRP_CD"
                                                              AND "LOOKUP_PRODUCT_DEPT_LOB_PLCY"."Product Department Code" = "POLICY_DIRECT0"."PLCY_PROD_DEPT_CD"
                                                              AND "LOOKUP_PRODUCT_DEPT_LOB_PLCY"."LOB Code" = "POLICY_DIRECT0"."PLCY_LOB_CD"
                                    LEFT OUTER JOIN "MAP_ORIGINAL_CURRENCY7" ON "F_BINDER"."EPI_CCY" = "MAP_ORIGINAL_CURRENCY7"."OLD_ORIG_CURR_CD"
                                    LEFT OUTER JOIN "FXToUSDAsAt_Binder" ON "FXToUSDAsAt_Binder"."JOIN_CCY_CODE" = "F_BINDER"."EPI_CCY"
                          WHERE     COALESCE("BINDER"."policytype",
                                             'Open Market') LIKE 'Master%'
                                    AND NOT ( "POLICY_DIRECT_binder"."PLCY_STAT_NAME" IN (
                                              'Submission Data Entry' ) )
                        ) "D1"
                GROUP BY "D1"."C0" ,
                        "D1"."C1" ,
                        "D1"."C2" ,
                        "D1"."C3" ,
                        "D1"."C4" ,
                        "D1"."C5" ,
                        "D1"."C6" ,
                        "D1"."C7" ,
                        "D1"."C8" ,
                        "D1"."C9" ,
                        "D1"."C10" ,
                        "D1"."C11" ,
                        "D1"."C12" ,
                        "D1"."C13" ,
                        "D1"."C14" ,
                        "D1"."C15" ,
                        "D1"."C16" ,
                        "D1"."C17" ,
                        "D1"."C18" ,
                        "D1"."C19"


-- Rep20 Binder Renewal Diary
-- All Master Details and EPI
            SELECT  Policy_Source ,
                    Master_Policy_Number ,
                    Master_Policy_Name ,
                    Master_Policy_Status ,
                    Renewal_Business ,
                    Master_Agreement_Type ,
                    Risk_Code = ISNULL(q1.[Risk_Code], q2.Risk_Code) ,
                    Master_UMR = CASE WHEN ISNULL(q1.Master_UMR__Broker_Ref_,
                                                  'Uncoded') <> 'Uncoded'
                                      THEN ISNULL(q1.Master_UMR__Broker_Ref_,
                                                  'Uncoded')
                                      ELSE q2.UMR COLLATE DATABASE_DEFAULT
                                 END ,
                    q2.Reporting_Line__ ,
                    q1.Master_Branch ,
                    q1.Master_Policy_Inception_Date ,
                    q1.Master_Policy_Expiry_Date ,
                    q1.Master_Broker_Legal_Name ,
                    q1.Master_Assured_Legal_Name ,
                    q1.Master_Product_Department_Name ,
                    q1.Line_Of_Business__LOB_ ,
                    q1.Master_Underwriter_Name ,
                    q1.Master_Underwriting_Year ,
                    q1.Master_Policy_Currency_Code ,
                    q1.Master_EPI__Original_ ,
                    q1.Master_EPI__USD_ ,
                    MasterEPIAWShareOriginal = CASE WHEN ISNULL(q2.Reporting_Line__,
                                                              0) <> 0
                                                    THEN ( q1.Master_EPI__Original_
                                                           * q2.Reporting_Line__
                                                           / 100 )
                                                    ELSE 0
                                               END ,
                    MasterEPIAWShareUSD = CASE WHEN ISNULL(q2.Reporting_Line__,
                                                           0) <> 0
                                               THEN ( q1.Master_EPI__USD_
                                                      * q2.Reporting_Line__
                                                      / 100 )
                                               ELSE 0
                                          END ,
                    q1.Master_Policy ,
                    q1.Section_Detail_FX_Rate__CCY_As_At__
            INTO    SRC_SF.dbo.tmp_Rep20_Final
            FROM    SRC_SF.dbo.tmp_Rep20_MasterPolicyDetails q1
                    LEFT OUTER JOIN SRC_SF.dbo.tmp_Rep01_OpenboxPoliciesWithUMR q2 ON q1.Master_Policy_Number = q2.Policy_Number;

-- Rep20 Binder Renewal Diary
-- Rep 20 Final
            SELECT  *
            FROM    SRC_SF.dbo.tmp_Rep20_Final;
-------------------------------------------------------------------------------------------- REP20 ENDS ******

-- Rep21 Premium Income Monitoring
-- All DUA Premium Details


-------------------------------------------------------------------------------------------- REP21 BEGINS ******
            SELECT *
            into #VW_D_BINDER
            from "EDW_PREPROD"."dbo"."VW_D_BINDER";

            WITH    "MAP_ORIGINAL_CURRENCY0"
                      AS ( SELECT   ORIG_CURR_CD COLLATE Latin1_General_CI_AI ORIG_CURR_CD2 ,
                                    OLD_ORIG_CURR_CD COLLATE Latin1_General_CI_AI OLD_ORIG_CURR_CD2 ,
                                    *
                           FROM     EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS MAP_ORIGINAL_CURRENCY
                         ),
                    "POLICY_DIRECT1"
                      AS ( SELECT   MAP_POLICY_DIRECT.PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_NBR2] ,
                                    MAP_POLICY_DIRECT.PLCY_SECT COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT2] ,
                                    MAP_POLICY_DIRECT.PLCY_SECT_CD COLLATE SQL_Latin1_General_CP1_CI_AS [PLCY_SECT_CD2] ,
                                    MAP_POLICY_DIRECT.MSTR_PLCY_CD_2  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_2_2 ,
                                    MAP_POLICY_DIRECT.MSTR_PLCY_CD  COLLATE SQL_Latin1_General_CP1_CI_AS MSTR_PLCY_CD_CI_AS ,
                                    MAP_POLICY_DIRECT.*
                           FROM     EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS MAP_POLICY_DIRECT
                         ),
                    "LOOKUP_LLOYDS_OPENBOX2"
                      AS ( SELECT   "LOOKUP_LLOYDS_OPENBOX"."PolicySectionDetailCode" AS "PolicySectionDetailCode" ,
                                    MIN("LOOKUP_LLOYDS_OPENBOX"."RiskCode") AS "RiskCode" ,
                                    MIN("LOOKUP_LLOYDS_OPENBOX"."UMR") AS "UMR"
                           FROM     "EDW_PREPROD"."dbo"."LOOKUP_LLOYDS_OPENBOX" "LOOKUP_LLOYDS_OPENBOX"
                           GROUP BY "LOOKUP_LLOYDS_OPENBOX"."PolicySectionDetailCode"
                         ),
                    "RSF_All_DUA_Premiums"
                      AS ( SELECT   "D1"."C0" AS "Master_Policy_Number" ,
                                    "D1"."C1" AS "Policy_Source" ,
                                    "D1"."C2" AS "Policy_Number" ,
                                    "D1"."C3" AS "Policy_Name" ,
                                    "D1"."BN" AS "Branch_Name" ,
                                    "D1"."C4" AS "Agreement_Type" ,
                                    "D1"."C5" AS "Lloyds_UMR" ,
                                    "D1"."C6" AS "Risk_Code" ,
                                    "D1"."C7" AS "Inception_Date" ,
                                    "D1"."C8" AS "Expiry_Date" ,
                                    "D1"."C9" AS "Policy_Status" ,
                                    "D1"."C10" AS "Product_Department_Name" ,
                                    "D1"."C11" AS "Assured_Legal_Name" ,
                                    "D1"."C12" AS "Detailed_Declaration_Currency_Code" ,
                                    SUM("D1"."C13") AS "Premium__Original_" ,
                                    SUM("D1"."C14") AS "Commission__Original_" ,
                                    SUM("D1"."C15") AS "Acquisition_Cost__Original_" ,
                                    SUM("D1"."C16") AS "Brokerage__Original_" ,
                                    SUM("D1"."C17") AS "Miscellaneous_Expense__Original_" ,
                                    SUM("D1"."C18") AS "Net_Premium__Original_" ,
                                    SUM("D1"."C19") AS "Premium__USD_" ,
                                    SUM("D1"."C20") AS "Commission__USD_" ,
                                    SUM("D1"."C21") AS "Acquisition_Cost__USD_" ,
                                    SUM("D1"."C22") AS "Brokerage__USD_" ,
                                    SUM("D1"."C23") AS "Miscellaneous_Expense__USD_" ,
                                    SUM("D1"."C24") AS "Net_Premium__USD_"
                           FROM     ( SELECT    LTRIM(RTRIM("BINDER"."calculatedmasterpolicy")) AS "C0" ,
                                                "POLICY_SOURCE"."PolicySource" AS "C1" ,
                                                "POLICY_DIRECT1"."PLCY_NBR" AS "C2" ,
                                                "POLICY_DIRECT1"."PLCY_NAME" AS "C3" ,
                                                "POLICY_DIRECT1"."BRANCH_NAME" AS "BN" ,
                                                COALESCE("BINDER"."policytype",
                                                         'Open Market') AS "C4" ,
                                                "LOOKUP_LLOYDS_OPENBOX2"."UMR" AS "C5" ,
                                                "LOOKUP_LLOYDS_OPENBOX2"."RiskCode" AS "C6" ,
                                                "ATT_PLCY_DIRECT"."INCEPT__1" AS "C7" ,
                                                "ATT_PLCY_DIRECT"."EXP__1" AS "C8" ,
                                                "POLICY_DIRECT1"."PLCY_STAT_NAME" AS "C9" ,
                                                "LOOKUP_PRODUCT_DEPT_LOB_PLCY"."Product Department Name" AS "C10" ,
                                                "LOOKUP_POLICY_ASSURED_ADDRESS_Policy"."Assured_Legal_Name" AS "C11" ,
                                                "MAP_ORIGINAL_CURRENCY0"."ORIG_CURR_CD" AS "C12" ,
                                                "F_1_RS_Direct_Underwriting"."PREMIUM" AS "C13" ,
                                                "F_1_RS_Direct_Underwriting"."COMMISION" AS "C14" ,
                                                "F_1_RS_Direct_Underwriting"."ACQUISITIONCOST" AS "C15" ,
                                                "F_1_RS_Direct_Underwriting"."BROKERAGE" AS "C16" ,
                                                "F_1_RS_Direct_Underwriting"."MISC_EXP" AS "C17" ,
                                                "F_1_RS_Direct_Underwriting"."NETPREMIUM" AS "C18" ,
                                                "F_1_RS_Direct_Underwriting"."PREMIUMUSD" AS "C19" ,
                                                "F_1_RS_Direct_Underwriting"."COMMISSIONUSD" AS "C20" ,
                                                "F_1_RS_Direct_Underwriting"."ACQUISITION_COST_USD" AS "C21" ,
                                                "F_1_RS_Direct_Underwriting"."BROKERAGEUSD" AS "C22" ,
                                                "F_1_RS_Direct_Underwriting"."MISC_EXP_USD" AS "C23" ,
                                                "F_1_RS_Direct_Underwriting"."NETPREMIUMUSD" AS "C24"
                                      FROM      "EDW_PREPROD"."dbo"."VW_RS_DIRECT_UNDERWRITING" "F_1_RS_Direct_Underwriting"
                                                LEFT OUTER JOIN "MAP_ORIGINAL_CURRENCY0" ON "MAP_ORIGINAL_CURRENCY0"."BE_ID" = "F_1_RS_Direct_Underwriting"."ORIG_ORIG_CURR_OID"
                                                LEFT OUTER JOIN "POLICY_DIRECT1" ON "POLICY_DIRECT1"."BE_ID" = "F_1_RS_Direct_Underwriting"."DIRECT_MSTR_PLCY_OID"
                                                LEFT OUTER JOIN "EDW_PREPROD"."dbo"."ATT_PLCY_EDW" "ATT_PLCY_DIRECT" ON "ATT_PLCY_DIRECT"."MSTR_PLCY_CD" = "POLICY_DIRECT1"."MSTR_PLCY_CD"
                                                LEFT OUTER JOIN #VW_D_BINDER "BINDER" ON "POLICY_DIRECT1"."PLCY_NBR" = "BINDER"."policynumber"
                                                LEFT OUTER JOIN "EDW_PREPROD"."dbo"."LOOKUP_POLICY_ASSURED_ADDRESS" "LOOKUP_POLICY_ASSURED_ADDRESS_Policy" ON "LOOKUP_POLICY_ASSURED_ADDRESS_Policy"."Assured_Code" = "POLICY_DIRECT1"."ASSRD_CD"
                                                LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_PRODUCT_DEPT_LOB" "LOOKUP_PRODUCT_DEPT_LOB_PLCY" ON "LOOKUP_PRODUCT_DEPT_LOB_PLCY"."Product Group Code" = "POLICY_DIRECT1"."PLCY_PROD_GRP_CD"
                                                              AND "LOOKUP_PRODUCT_DEPT_LOB_PLCY"."Product Department Code" = "POLICY_DIRECT1"."PLCY_PROD_DEPT_CD"
                                                              AND "LOOKUP_PRODUCT_DEPT_LOB_PLCY"."LOB Code" = "POLICY_DIRECT1"."PLCY_LOB_CD"
                                                LEFT OUTER JOIN "LOOKUP_LLOYDS_OPENBOX2" ON "LOOKUP_LLOYDS_OPENBOX2"."PolicySectionDetailCode" = "POLICY_DIRECT1"."BE_ID"
                                                LEFT OUTER JOIN "EDW_PREPROD"."dbo"."VW_POLICY_SOURCE" "POLICY_SOURCE" ON "POLICY_SOURCE"."PolicySource" = "POLICY_DIRECT1"."policy_source"
                                      WHERE     NOT ( "BINDER"."masterpolicy" IS NULL )
                                    ) "D1"
                           GROUP BY "D1"."C0" ,
                                    "D1"."C1" ,
                                    "D1"."C2" ,
                                    "D1"."C3" ,
                                    "D1"."BN" ,
                                    "D1"."C4" ,
                                    "D1"."C5" ,
                                    "D1"."C6" ,
                                    "D1"."C7" ,
                                    "D1"."C8" ,
                                    "D1"."C9" ,
                                    "D1"."C10" ,
                                    "D1"."C11" ,
                                    "D1"."C12"
                         )
                SELECT  "RSF_All_DUA_Premiums"."Master_Policy_Number" AS "Master_Policy_Number" ,
                        "RSF_All_DUA_Premiums"."Policy_Source" AS "Policy_Source" ,
                        "RSF_All_DUA_Premiums"."Policy_Number" AS "Policy_Number" ,
                        "RSF_All_DUA_Premiums"."Policy_Name" AS "Policy_Name" ,
                        "RSF_All_DUA_Premiums"."Branch_Name" AS "Branch_Name" ,
                        "RSF_All_DUA_Premiums"."Agreement_Type" AS "Agreement_Type" ,
                        "RSF_All_DUA_Premiums"."Lloyds_UMR" AS "Lloyds_UMR" ,
                        "RSF_All_DUA_Premiums"."Risk_Code" AS "Risk_Code" ,
                        "RSF_All_DUA_Premiums"."Inception_Date" AS "Inception_Date" ,
                        "RSF_All_DUA_Premiums"."Expiry_Date" AS "Expiry_Date" ,
                        "RSF_All_DUA_Premiums"."Policy_Status" AS "Policy_Status" ,
                        "RSF_All_DUA_Premiums"."Product_Department_Name" AS "Product_Department_Name" ,
                        "RSF_All_DUA_Premiums"."Assured_Legal_Name" AS "Assured_Legal_Name" ,
                        "RSF_All_DUA_Premiums"."Detailed_Declaration_Currency_Code" AS "Detailed_Declaration_Currency_Code" ,
                        "RSF_All_DUA_Premiums"."Premium__Original_" AS "Premium__Original_" ,
                        "RSF_All_DUA_Premiums"."Commission__Original_" AS "Commission__Original_" ,
                        "RSF_All_DUA_Premiums"."Acquisition_Cost__Original_" AS "Acquisition_Cost__Original_" ,
                        "RSF_All_DUA_Premiums"."Brokerage__Original_" AS "Brokerage__Original_" ,
                        "RSF_All_DUA_Premiums"."Miscellaneous_Expense__Original_" AS "Miscellaneous_Expense__Original_" ,
                        "RSF_All_DUA_Premiums"."Net_Premium__Original_" AS "Net_Premium__Original_" ,
                        "RSF_All_DUA_Premiums"."Premium__USD_" AS "Premium__USD_" ,
                        "RSF_All_DUA_Premiums"."Commission__USD_" AS "Commission__USD_" ,
                        "RSF_All_DUA_Premiums"."Acquisition_Cost__USD_" AS "Acquisition_Cost__USD_" ,
                        "RSF_All_DUA_Premiums"."Brokerage__USD_" AS "Brokerage__USD_" ,
                        "RSF_All_DUA_Premiums"."Miscellaneous_Expense__USD_" AS "Miscellaneous_Expense__USD_" ,
                        "RSF_All_DUA_Premiums"."Net_Premium__USD_" AS "Net_Premium__USD_"
                INTO    SRC_SF.dbo.tmp_Rep21_AllDUAPremiumDetails
                FROM    "RSF_All_DUA_Premiums"
                WHERE   "RSF_All_DUA_Premiums"."Premium__Original_" <> 0



-- Rep21 Premium Income Monitoring
-- Main/Final

            SELECT  q1.Policy_Source Master_Policy_Source ,
                    COALESCE(q1.Master_Policy_Number, q2.Master_Policy_Number) Master_Policy_Number ,
                    q1.Master_Policy_Name ,
                    q1.Master_Agreement_Type ,
                    q1.Risk_Code Master_Risk_Code ,
                    q1.Master_Branch ,
                    q1.Master_Policy_Inception_Date ,
                    q1.Master_Policy_Expiry_Date ,
                    q1.Master_Policy_Status ,
                    q1.Master_Product_Department_Name ,
                    ISNULL(q1.Reporting_Line__, 0) Reporting_Line__ ,
                    ISNULL(q1.Master_UMR, 'Uncoded') Master_UMR ,
                    q1.Master_Broker_Legal_Name ,
                    q1.Master_Assured_Legal_Name ,
                    q1.Master_Underwriter_Name ,
                    q1.Master_Underwriting_Year ,
                    q1.Master_Policy_Currency_Code ,
                    q1.Master_EPI__Original_ ,
                    q1.Master_EPI__USD_ ,
		-- calcs here
                    ISNULL(q3.CountDetailed_Declaration_Currency_Code, 0) CountDetailed_Declaration_Currency_Code ,
                    Master_EPI__Original_calc = CASE WHEN ISNULL(q3.CountDetailed_Declaration_Currency_Code,
                                                              0) <> 0
                                                     THEN q1.Master_EPI__Original_
                                                          / q3.CountDetailed_Declaration_Currency_Code
                                                     ELSE q1.Master_EPI__Original_
                                                END ,
                    Master_EPI__USD_calc = CASE WHEN ISNULL(q3.CountDetailed_Declaration_Currency_Code,
                                                            0) <> 0
                                                THEN q1.Master_EPI__USD_
                                                     / q3.CountDetailed_Declaration_Currency_Code
                                                ELSE q1.Master_EPI__USD_
                                           END ,
                    MasterEPIAWShareOriginal_calc = CASE WHEN ISNULL(q3.CountDetailed_Declaration_Currency_Code,
                                                              0) <> 0
                                                         THEN q1.MasterEPIAWShareOriginal
                                                              / q3.CountDetailed_Declaration_Currency_Code
                                                         ELSE q1.MasterEPIAWShareOriginal
                                                    END ,
                    MasterEPIAWShareUSD_calc = CASE WHEN ISNULL(q3.CountDetailed_Declaration_Currency_Code,
                                                              0) <> 0
                                                    THEN q1.MasterEPIAWShareUSD
                                                         / q3.CountDetailed_Declaration_Currency_Code
                                                    ELSE q1.MasterEPIAWShareUSD
                                               END ,
		-- end calcs
                    q2.Policy_Number ,
                    q2.Policy_Name ,
                    q2.Branch_Name ,
                    q2.Agreement_Type ,
                    q2.Lloyds_UMR ,
                    q2.Risk_Code ,
                    q2.Inception_Date ,
                    q2.Expiry_Date ,
                    q2.Policy_Status ,
                    q2.Product_Department_Name ,
                    q2.Assured_Legal_Name ,
                    ISNULL(q2.Detailed_Declaration_Currency_Code, 'Uncoded') Detailed_Declaration_Currency_Code ,
                    ISNULL(q2.Premium__Original_, 0) Premium__Original_ ,
                    ISNULL(q2.Commission__Original_, 0) Commission__Original_ ,
                    ISNULL(q2.Acquisition_Cost__Original_, 0) Acquisition_Cost__Original_ ,
                    ISNULL(q2.Brokerage__Original_, 0) Brokerage__Original_ ,
                    ISNULL(q2.Miscellaneous_Expense__Original_, 0) Miscellaneous_Expense__Original_ ,
                    ISNULL(q2.Net_Premium__Original_, 0) Net_Premium__Original_ ,
                    ISNULL(q2.Premium__USD_, 0) Premium__USD_ ,
                    ISNULL(q2.Commission__USD_, 0) Commission__USD_ ,
                    ISNULL(q2.Acquisition_Cost__USD_, 0) Acquisition_Cost__USD_ ,
                    ISNULL(q2.Brokerage__USD_, 0) Brokerage__USD_ ,
                    ISNULL(q2.Miscellaneous_Expense__USD_, 0) Miscellaneous_Expense__USD_ ,
                    ISNULL(q2.Net_Premium__USD_, 0) Net_Premium__USD_ ,
                    CONVERT(VARCHAR(100), q2.Policy_Number
                    + ISNULL(q2.Detailed_Declaration_Currency_Code, 'Uncoded')) EDW_Dec_Id
            INTO    SRC_SF.dbo.tmp_Rep21_Final
            FROM    SRC_SF.dbo.tmp_Rep01_AllMasterDetailsAndEPI q1
                    LEFT OUTER JOIN SRC_SF.dbo.tmp_Rep01_DecCurrencyCount q3 ON q3.Master_Policy_Number = q1.Master_Policy_Number
                    FULL OUTER JOIN SRC_SF.dbo.tmp_Rep21_AllDUAPremiumDetails q2 ON q1.Master_Policy_Number = q2.Master_Policy_Number
            ORDER BY 2


----------------- Code ends Here
            EXEC ETL.audit.log_isql_etl_end @ps_table_name = 'SSIS.usp_SF_Insert_DUA_Data_Stage1' 

        END TRY



        BEGIN CATCH
            EXEC ETL.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
        END CATCH

        SET NOCOUNT OFF

    END

