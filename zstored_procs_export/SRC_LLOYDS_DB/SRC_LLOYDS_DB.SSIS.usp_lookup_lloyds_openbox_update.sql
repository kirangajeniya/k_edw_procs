-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_lookup_lloyds_openbox_update


CREATE PROCEDURE [SSIS].[usp_lookup_lloyds_openbox_update]
AS 

 /*****************************************************************************
  **   Name:		SSIS.usp_lookup_lloyds_openbox_update
  **   Desc:		
  **   Tables:	
  **               
  **
  **    Date:		      Author:            Description:
  **    ----------    ------------       ----------------------------
  **    ?             ?                  Initial creation.
  **    06/03/2015    Robert Mc Gonigle  Moved code that effects EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
  **                                     from edw_preprod.dbo.usp_lloyds_post_build
  **                                     to this proc for easier maintenance.
  **                                     AccuRev 1454, INC0210119, CCB #5163.
  **	02/02/2016	  Kevin Broderick    Update DeductionPct logic and set masterEPI to NULL where section ccy != OriginalCcyCode
  **	04/07/2016	  Max Gluzman		 Update Genius ICP flag to Y when YOA is 2016
  **    04/08/2016    Robert Mc Gonigle  Added code to avoid divide by zero error in
  **                                     UPDATE deductionPct block.
  **                                     AccuRev 2081, INC0276723, CCB #6643.
  **	23/11/2016	  Kevin Broderick	 Updated DeductionPct to use correct Section CCY Key
  **	23/11/2016	  Kevin Broderick	 Added logic to evaluate documents attached/policy documents attached
  **	11/12/2017	  Kevin Broderick	 Zero dollar values for SDE records
  **	02/01/2018	  Kevin Broderick	 Zero dollar values for NTU records
  **	05/02/2019	  Kevin Broderick    FAC and Treaty percent do not calc when orig prem < 0.05
  **	02/14/2019	  Robert Mc Gonigle Added updates to populate ClientClassificationTypeDescription, TypeOfElectronicPlacementMethodDescription fields.
  **	2020-04-02	  Colin Daley		 EDW-4478: Added PrimaryExcess
  **	2021-11-29	  Sonal Pathak		 SD-173171: Product code/LOB mapping needs to be implemented in the Lloyd's ring fenced area (C2F)
  **	2022-02-08	  Tom Pickrell		 SD-180088: Additional LOB mapping for the Lloyd's ring fenced area (C2F)
  **	2022-07-05	  Sonal Pathak		 ECP-5: LOB mapping for the Lloyd's Europe Cyber (C2CY)
  **    2023-06-12        Subodh Kulkarni        SD-240789 Change C2F Dept Mapping for LOB 'C4M' -needs to map to COB50 - D&O.
  **    2023-08-10        Robert Mc Gonigle      Fixed flaw in 'UPDATE TIRS accounting period' block that was returning multiple dates for a single contract,
  **                                             meaning that one gets picked at random, so uat and production will differ as they might not pick the same one.
  **                                             Similar fix for Openbox SettlementROE_Signed and DeductionPct.
  
  **    2024-02-06        Brent Dej              SD-271416 Project Impact (ACT) Update Class Name and Class Code for new CB190, CB200 Class Codes based on Department and Line of Business
  **    2024-04-03        Snehal Gaikwad         SF-103 : Added changes to resolve issue of 'Lloyds London OB AT does not reconcile to EDW Report (L03-RCS0103)'.     
  **    2024-10-31    Robert Mc Gonigle  POD-17 Project AutoBot (McGill) - cob = 'Portfolio Solutions'
  **	2025-05-13	  Colin Daley		 DENG-79 add cyber cob class codes to COB40
  **    2025-08-20        Brent Dej              Project Gemini - CB200/McGill and CB170/Bespoke changes
  **    2025-11-25    Seva Posviatenko   DENG-298 Add cob code for C5A10
  **
  ******************************************************************************/
  
  
    SET NOCOUNT ON;
    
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
        @v_object_name VARCHAR(50) ,
        @vdt_accounting_date DATETIME ,
        @vdt_endaccounting_date DATETIME

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

        SELECT  @vdt_accounting_date = Closedate
        FROM    [dbo].[tvf_GetReportingPeriodDetails](GETDATE())
	
--we only need the following if we're going to automatically include policies written prior to the qtr early close but that incept/are active before the calendar month end close date
        SELECT  @vdt_endaccounting_date = DATEADD(MONTH,
                                                  ( ( YEAR(@vdt_accounting_date)
                                                      - 1900 ) * 12 )
                                                  + MONTH(@vdt_accounting_date),
                                                  -1)		 

        TRUNCATE TABLE src_lloyds_db.lkp.lookup_tirs_limits
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_LLOYDS_GENIUS_ICP

/**********************************
 UPDATE all Reporting measures
***********************************/

UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     Written_Premium_USD_Reporting = Written_Premium_USD ,
                Written_Premium_Original_Reporting = Written_Premium_Original ,
                Written_Premium_Net_USD_Reporting = Written_Premium_Net_USD ,
                Written_Premium_Net_Original_Reporting = Written_Premium_Net_Original ,
                Ceding_Commission_USD_Reporting = Ceding_Commission_USD ,
                Ceding_Commission_Original_Reporting = Ceding_Commission_Original ,
                Gross_Brokerage_USD_Reporting = Gross_Brokerage_USD ,
                Gross_Brokerage_Original_Reporting = Gross_Brokerage_Original ,
                Miscellaneous_Expenses_USD_Reporting = Miscellaneous_Expenses_USD ,
                Miscellaneous_Expenses_Original_Reporting = Miscellaneous_Expenses_Original ,
                Net_Brokerage_USD_Reporting = Net_Brokerage_USD ,
                Net_Brokerage_Original_Reporting = Net_Brokerage_Original ,
                Survey_Fees_USD_Reporting = Net_Brokerage_Original ,
                Survey_Fees_Original_Reporting = Survey_Fees_Original ,
                Tax_USD_Reporting = Tax_USD ,
                Tax_Original_Reporting = Tax_Original ,
                Engineering_Fees_USD_Reporting = Engineering_Fees_USD ,
                Engineering_Fees_Original_Reporting = Engineering_Fees_Original ,
                Commission_USD_Reporting = Commission_USD ,
                Commission_Original_Reporting = Commission_Original ,
                Brokerage_USD_Reporting = Brokerage_USD ,
                Brokerage_Original_Reporting = Brokerage_Original
        WHERE   SignedLinePercent = 0

-- *****************
-- active date AND order percent
-- *****************
        UPDATE  LKP
        SET     activeDate = mc.ActiveDate ,
                BrokerOrderPct = OrderPecent
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                INNER JOIN ( SELECT MAP_CONTRACT.CONTRACT_NBR AS ContractNumber ,
                                    MAP_CONTRACT.ACTIVE_DT AS ActiveDate ,
                                    ISNULL(MAP_CONTRACT.SLIP_ORDR_PCT, 0) AS OrderPecent
                             FROM   EDW_PREPROD.dbo.MAP_CONTRACT MAP_CONTRACT
                             WHERE  MAP_CONTRACT.END_DATE = '12/31/9999'
                                    AND MAP_CONTRACT.RPT_OFF_CD IN ( '10',
                                                              '15','16' ) 
                                    AND CONTRACT_NBR <> 'Not classified at this level'
                           ) mc ON lkp.PolicyNumber COLLATE DATABASE_DEFAULT = mc.ContractNumber
                                   AND lkp.Branch IN ( 'Lloyds',
                                                       'Miami Lloyds Coverholder','Lloyds China' )

/***********************
  OpenBox activedate
***********************/

        UPDATE  LKP
        SET     ActiveDate = PS.ActiveDate
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN ( SELECT   PS.ssectionreference ,
                                CAST(CONVERT(VARCHAR, MIN(ast.dtTransition), 101) AS DATE) AS ActiveDate
                       FROM     dbo.PolicySection PS
                                INNER JOIN dbo.AuditStateTransitions ast ON ast.lEntityKey = 614
                                                              AND ast.lInstanceKey = ps.lOriginalPolicySectionKey
                                INNER JOIN dbo.EntityStateMembers esm ON esm.lEntityStateMemberKey = ast.lEntityStatememberKey
                       WHERE    esm.sEntityStateMember = 'Written'
                       GROUP BY PS.ssectionreference
                     ) PS ON PS.sSectionReference = LKP.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS

/***********************
  OpenBox primaryexcess
***********************/

		IF OBJECT_ID('tempdb.dbo.#OBPrimaryExcess') IS NOT NULL
		BEGIN
			DROP TABLE #OBPrimaryExcess;
		END; 

        SELECT PS.sSectionReference
        , PE.sDescription
        , ROW_NUMBER() OVER ( PARTITION BY PS.sSectionReference ORDER BY PE.sDescription ) AS RowNum
        INTO #OBPrimaryExcess
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
        JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON PS.sSectionReference = LKP.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS
		JOIN dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
		JOIN dbo.TypeOfPrimaryExcess PE ON PA.lPrimaryExcessKey = PE.lTypeOfPrimaryExcessKey

    --SELECT * FROM #OBPrimaryExcess WHERE sSectionReference = 'P29924X22AA'

        UPDATE  LKP
        SET LKP.PrimaryExcess = sDescription
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
        JOIN #OBPrimaryExcess PS
        ON PS.sSectionReference = LKP.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE RowNum = 1


/***********************
UPDATE TIRS PolicyLimitROE for TIRS
************************/ 

        UPDATE  OB
        SET     PolicyLimitROE = ( SELECT TOP 1
                                            1 / EXCHANGE_RATE
                                   FROM     EDW_PREPROD.dbo.EDW_TIRS_ROE ROE
                                   WHERE    ROE.TIRS_CURRENCY_CODE = OB.OriginalCurrencyCode
                                            AND K1PERIOD_OF_TIME <= OB.ActiveDate
                                   ORDER BY K1PERIOD_OF_TIME DESC
                                 )
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX OB
        WHERE   Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 



        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     OriginalCurrencyCode = iso.CurrencyCode
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN edw_preprod.dbo.LOOKUP_LLOYDS_PMD_CURRENCY iso ON iso.TIRS_Code = lkp.OriginalCurrencyCode
        WHERE   Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 


/***********************
UPDATE ReportingROE
***********************/


        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     ReportingROE =   CASE isnull(Written_Premium_USD_Reporting,0) WHEN 0 then 0
                                 ELSE Written_Premium_Original_Reporting / Written_Premium_USD_Reporting END ,
                SignedLinePercentReporting = CASE ISNULL(SignedLinePercent, 0)
                                               WHEN 0
                                               THEN ISNULL(EstimatedLinePercent,
                                                           0)
                                               ELSE SignedLinePercent
                                             END ,
                ReturnPremiumCCY = CASE WHEN OriginalCurrencyCode = 'USD'
                                        THEN OriginalCurrencyCode
                                        ELSE 'GBP'
                                   END

/********************************
UPDATE TIRS Original Currency Code
********************************/

        UPDATE  LKP
        SET     ReturnPremiumROE = CASE WHEN OriginalCurrencyCode IN ( 'USD',
                                                              'GBP' )
                                        THEN 1.00
                                        ELSE CASE WHEN PMD_EXCHANGE_RATE IS NULL
                                                  THEN ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                         FROM SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE er
                                                         WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND er.yoa = lkp.YOA
                                                       ) * ReportingROE
                                                  ELSE CURR.PMD_EXCHANGE_RATE
                                             END
                                   END
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                LEFT JOIN SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE CURR ON LKP.OriginalCurrencyCode COLLATE SQL_Latin1_General_CP1_CI_AS = CURR.CURRENCY_CODE_FROM
                                                              AND lkp.YOA = CURR.YOA



/************************************
UPDATE Premiums
************************************/


        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     Written_Premium_Return_Reporting = Written_Premium_Original_Reporting
                / ReturnPremiumROE ,
                Written_Premium_Net_Return_Reporting = Written_Premium_Net_Original_Reporting
                / ReturnPremiumROE ,
                Written_Premium_AcquisitionCost_Return_Reporting = ( Written_Premium_Original_Reporting
                                                              - Written_Premium_Net_Original_Reporting )
                / ReturnPremiumROE ,
                Written_Premium_Return_Reporting_100Percent = ( Written_Premium_Original_100Percent
                                                              / ReturnPremiumROE ) ,
                Written_Premium_Net_Return_Reporting_100Percent = ( Written_Premium_Net_Original_100Percent
                                                              / ReturnPremiumROE )
        WHERE   Written_Premium_Original_Reporting <> 0 and ReturnPremiumROE <> 0


/**************************************
UPDATE Written_Premium_Net_CNV_Reporting
**************************************/

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     Written_Premium_Net_CNV_Reporting = CASE ReturnPremiumCCY
                                                      WHEN 'USD'
                                                      THEN Written_Premium_Net_Return_Reporting
                                                           / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                              FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE er
                                                              WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND er.yoa = LOOKUP_LLOYDS_OPENBOX.YOA
                                                             )
                                                      ELSE Written_Premium_Net_Return_Reporting
                                                    END ,
                Written_Premium_CNV_Reporting = CASE ReturnPremiumCCY
                                                  WHEN 'USD'
                                                  THEN Written_Premium_Return_Reporting
                                                       / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                           FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE er
                                                           WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND er.yoa = LOOKUP_LLOYDS_OPENBOX.YOA
                                                         )
                                                  ELSE Written_Premium_Return_Reporting
                                                END ,
                Written_Premium_CNV_Reporting_100Percent = CASE ReturnPremiumCCY
                                                             WHEN 'USD'
                                                             THEN Written_Premium_Return_Reporting_100Percent
                                                              / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                              FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE er
                                                              WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND er.yoa = LOOKUP_LLOYDS_OPENBOX.YOA
                                                              )
                                                             ELSE Written_Premium_Return_Reporting_100Percent
                                                           END






/*******************************************************************
SettlementExchangeDifference
for Lloyds distribute the amount based ON the premium proportion
********************************************************************/


/*****************************
TIRS
******************************/



        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     SettlementExchangeDifference = sc.DIFF_USD ,
                SettlementCurrency = sc.ISOCode ,
                SettlementROE_Signed = CASE sc.DIFF_USD
                                         WHEN 0 THEN 1 / ReportingROE
                                         ELSE sc.DIFF_USD / sc.DIFF
                                       END
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT cm.CONTRACT_NBR ,
                                    SUM(rs.EXCH_DIFF_USD) AS DIFF_USD ,
                                    SUM(rs.EXCH_DIFF) AS DIFF ,
                                    MAX(iso.CurrencyCode) AS ISOCode
                             FROM   EDW_PREPROD.dbo.MAP_CONTRACT cm ,
                                    EDW_PREPROD.dbo.ATT_CNTRCT_SEC sec ,
                                    EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR sett_curr ,
                                    EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR orig_curr ,
                                    EDW_PREPROD.WHSUSR.RS_RI_Acct rs ,
                                    edw_preprod.dbo.LOOKUP_LLOYDS_PMD_CURRENCY iso
                             WHERE  cm.END_DATE = '12/31/9999'
                                    AND sec.END_DATE = '12/31/9999'
                                    AND sec.BE_ID = cm.CNTRCT_SEC
                                    AND cm.RPT_OFF_CD IN ( '10', '15','16' ) 
                                    AND rs.CONTRACT_OID = cm.BE_ID
                                    AND sett_curr.BE_ID = rs.TIRS_SETT_TIRS_ORIG_CURR_
                                    AND sett_curr.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT = iso.tirs_code
                             GROUP BY --cm.RPT_OFF_NAME ,
                                    cm.CONTRACT_NBR --,
                                    --sett_curr.TIRS_ORIG_CURR_CD ,
                                    --sett_curr.TIRS_ORIG_CURR_NAME ,
                                    --iso.CurrencyCode
                           ) sc ON sc.CONTRACT_NBR = lkp.PolicyNumber COLLATE database_default
        WHERE   -- DIFF_USD != 0 AND commented out 12/13/2011. the diff appears to be always 0 which means settlementcurrency is not populating 
                ReportingROE != 0 --12/13/2011 i think this exists to avoid divide by 0 errors on cancelled treaties



/**********************************
Lloyds settlement currency
***********************************/

/********************************
Get settlement AND exchange rate FROM Cash
**********************************/


        UPDATE  LKP
        SET     SettlementCurrency = SettlementCurrencyCode ,
                SettlementROE_Signed = 1 / PS.SettlementExchangeRate
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
        JOIN (
				SELECT sSectionReference, OriginalCurrencyCode, SettlementCurrencyCode, SettlementExchangeRate, SettlementROE_Signed = 1 / PS.SettlementExchangeRate
  --      , PS.ReconCreatedDate
                --, ROW_NUMBER() OVER ( PARTITION BY PS.sSectionReference, PS.OriginalCurrencyCode ORDER BY ReconCreatedDate ASC ) AS RowNum
                , ROW_NUMBER() OVER ( PARTITION BY PS.sSectionReference, PS.SettlementCurrencyCode ORDER BY ReconCreatedDate DESC ) AS RowNum
				FROM SRC_LLOYDS_DB.dbo.PolicySigningRecon PS
		) PS
	    ON PS.sSectionReference = LKP.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS
        AND LKP.OriginalCurrencyCode = PS.OriginalCurrencyCode COLLATE SQL_Latin1_General_CP1_CI_AS
		WHERE 1 = 1
		AND PS.RowNum = 1
/*
      --3. AUD
  SELECT PolicyNumber, SettlementCurrency
  FROM [EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_OPENBOX]
  ----FROM SANDBOX.dbo.EDW_PREPROD_dbo_LOOKUP_LLOYDS_OPENBOX_AfterRestore
  WHERE PolicyNumber IN ('P06702A14A')
  ORDER BY PolicyNumber, SettlementCurrency
*/
/***********************************
FROM signings without Cash
***********************************/

        UPDATE  LKP
        SET     SettlementCurrency = PS.SettlementCurrencyCode ,
                SettlementROE_Signed = 1 / PS.dSettlementROE
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN (
                  SELECT DISTINCT PS.sSectionReference, PS.OriginalCurrencyCode, PS.SettlementCurrencyCode, PS.dSettlementROE--, SettlementROE_Signed = 1 / PS.dSettlementROE
                  , ROW_NUMBER() OVER ( PARTITION BY PS.sSectionReference, PS.OriginalCurrencyCode ORDER BY PS.sSectionReference, PS.OriginalCurrencyCode, PS.dSettlementROE DESC, PS.lPolicySigningKey ) AS RowNum
                  FROM SRC_LLOYDS_DB.dbo.PolicySigningLinked PS
                  WHERE 1 = 1
                  AND PS.dSettlementROE IS NOT NULL
                ) PS
                ON PS.sSectionReference = LKP.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS
                AND LKP.OriginalCurrencyCode = PS.OriginalCurrencyCode COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE 1 = 1
        --AND PS.dSettlementROE IS NOT NULL
        --AND LKP.SettlementCurrency IS NULL
        AND PS.RowNum = 1
        --AND PS.sSectionReference = 'P00461S11AA'
/*
  --4. AUD
  SELECT PolicyNumber, SettlementCurrency
  FROM [EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_OPENBOX]
  ----FROM SANDBOX.dbo.EDW_PREPROD_dbo_LOOKUP_LLOYDS_OPENBOX_AfterRestore
  WHERE PolicyNumber IN ('P06702A14A')
  ORDER BY PolicyNumber, SettlementCurrency
*/
  --SELECT PolicyNumber, SettlementROE_Signed
  --FROM [EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_OPENBOX]
  ----FROM SANDBOX.dbo.EDW_PREPROD_dbo_LOOKUP_LLOYDS_OPENBOX_AfterRestore
  --WHERE PolicyNumber = 'P00461S11A'

/********************************
ReturnSettlementROE
********************************/

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     ReturnSettlementCCY = CASE WHEN SettlementCurrency = 'USD'
                                           THEN 'USD'
                                           ELSE 'GBP'
                                      END

        UPDATE  LKP
        SET     ReturnSettlementROE = CASE WHEN SettlementCurrency IN ( 'USD',
                                                              'GBP' )
                                           THEN 1.00
                                           ELSE PMD_EXCHANGE_RATE
                                      END
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                LEFT JOIN SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE CURR ON LKP.SettlementCurrency COLLATE SQL_Latin1_General_CP1_CI_AS = CURR.CURRENCY_CODE_FROM
                                                              AND LKP.YOA = CURR.YOA


/**********************************************************************************************
This converts the rate of exchange FROM the SettlementCurrency to ReturnPremiumCurrency
AS we eventually want the settlement currency to be converted to ReturnPremiumCurrency
**********************************************************************************************/

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     ReturnSettlementROE = CASE ReturnSettlementCCY
                                        WHEN 'USD'
                                        THEN ReturnSettlementROE
                                             * ( SELECT PMD_EXCHANGE_RATE
                                                 FROM   SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE er
                                                 WHERE  CURRENCY_CODE_FROM = 'USD'
                                                        AND er.yoa = LOOKUP_LLOYDS_OPENBOX.YOA
                                               )
                                        ELSE ReturnSettlementROE
                                             / ( SELECT PMD_EXCHANGE_RATE
                                                 FROM   SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE er
                                                 WHERE  CURRENCY_CODE_FROM = 'USD'
                                                        AND er.yoa = LOOKUP_LLOYDS_OPENBOX.YOA
                                               )
                                      END
        WHERE   ReturnSettlementCCY <> ReturnPremiumCcy

/*************************
UPDATE Settlement Measures
*************************/
        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     SettlementExchangeDifference_Return_Reporting = SettlementExchangeDifference
                / ReturnSettlementROE
        WHERE   SettlementExchangeDifference <> 0

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX 
        SET     SettlementExchangeDifference_CNV_Reporting = CASE ReturnPremiumCCY
                                                              WHEN 'USD'
                                                              THEN SettlementExchangeDifference_Return_Reporting
                                                              / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                              FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE er
                                                              WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND er.yoa = LOOKUP_LLOYDS_OPENBOX.YOA
                                                              )
                                                              ELSE SettlementExchangeDifference_Return_Reporting
                                                             END
        WHERE   SettlementExchangeDifference <> 0


/*
        UPDATE  LKP
        SET     RiskLocationRegionCode = STG.PLCY_SD_RSK_LOC_CD ,
                RiskLocationRegionName = STG.PLCY_SD_RSK_LOC_NAME ,
                RiskLocationCountryCode = STG.PLCY_SD_AREA_2_CD ,
                RiskLocationCountryName = STG.PLCY_SD_AREA_2_NAME ,
                RiskLocationStateCode = STG.PLCY_SD_AREA_3_CD ,
                RiskLocationStateName = STG.PLCY_SD_AREA_3_NAME
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN EDW_STAGING.dbo.STG_CBE_SectionDetail_LLYDS STG ON STG.sSectionReference = LKP.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS
				
*/


--set UMR's

        UPDATE  LKP
        SET     UMR = PS.sUMR ,
                RiskCode = PL.RiskCode
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON PS.sSectionReference = LKP.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS
                JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
                JOIN SRC_LLOYDS_DB.dbo.Policy P ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
                LEFT JOIN ( SELECT  lPolicySectionKey ,
                                    RiskCode
                            FROM    ( SELECT    lPolicySectionKey ,
                                                trc.scode AS RiskCode ,
                                                ROW_NUMBER() OVER ( PARTITION BY lPolicySectionKey ORDER BY dSplitPC DESC, trc.scode ASC ) AS rownum
                                      FROM      SRC_LLOYDS_DB.dbo.PolicySectionRCCSplit PL
                                                JOIN SRC_LLOYDS_DB.dbo.TypeOfRiskCode TRC ON pl.lTypeOfRCCKey = trc.lTypeofRiskCodeKey
                                    ) PolicySectionRCC
                            WHERE   rownum = 1
                          ) PL ON PL.lPolicySectionKey = PS.lPolicySectionKey

--set generic UMR's for TIRS and GENIUS
		UPDATE ob
		SET ob.UMR = u.UMR
		FROM 
		EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX ob,
		src_lloyds_db.lkp.LLOYDS_UMR u
		WHERE   
		ob.yoa = u.YOA
		AND ob.branch = u.BRANCH_NAME collate database_default
		AND ob.UMR is null
		
--set tirs lloyds china umrs that come from the broker ref
		UPDATE ob
		SET ob.UMR = u.BRKR_REF
		FROM 
		EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX ob,
		(select distinct CONTRACT_NBR,BRKR_REF from edw_preprod.dbo.map_contract_edw where RPT_OFF_CD='16') u
		WHERE   
		ob.policynumber=u.contract_nbr		
				


 --Distribution Channel

        update a
		set a.distributionchannel=b.LLOYDS_AW_DISTRIBUTION_CHANNEL
		from 
		edw_preprod.dbo.lookup_lloyds_openbox a inner join SRC_LLOYDS_DB.lkp.branch b on a.branch=b.branch_name collate database_default

								
	
--class of business and t2/t9

        UPDATE  LKP
        SET     COB = CLASS.ClassName ,
                Class = CLASS.ClassCode ,
                t2code = CLASS.t2code ,
                t9Code = CLASS.t9code
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS CLASS ON LKP.ProductGroupCode COLLATE SQL_Latin1_General_CP1_CI_AS = CLASS.ProductGroupCode
                                                              AND LKP.DepartmentCode COLLATE SQL_Latin1_General_CP1_CI_AS = CLASS.ProductDepartmentCode
        WHERE   BusinessType = 'Direct'

        UPDATE  edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     class = 'COB60' ,
                cob = 'General Casualty'
        WHERE   department = 'ONSHORE CONSTRUCTION'
                AND yoa <= 2014
				
			
				
				UPDATE  edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     class = 'CB100' 
        WHERE   class='CB120'
                AND yoa >= 2017	
				
				UPDATE  edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     cob = 'Marine'
        WHERE   class='CB100'
                AND yoa >= 2017	
				
		
        UPDATE  edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     t2code = 'RET'
        WHERE   lineofbusinessname = 'Corporate Property'

        UPDATE  LKP
        SET     COB = CLASS.ClassName ,
                Class = CLASS.ClassCode ,
                t2code = CLASS.t2code ,
                t9Code = CLASS.t9code
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS CLASS ON LKP.ProductGroup COLLATE SQL_Latin1_General_CP1_CI_AS = CLASS.ProductGroupName
                                                              AND LKP.Department COLLATE SQL_Latin1_General_CP1_CI_AS = CLASS.ProductDepartmentName
                                                              AND LKP.LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS = CLASS.SectionName
        WHERE   BusinessType = 'Assumed'
                AND Branch NOT IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 
				


        UPDATE  LKP
        SET     t2code = LTRIM(RTRIM(CLASS.FINANCIAL_LOB)) ,
                t9Code = LTRIM(RTRIM(CLASS.t9_code))
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN EDW_PREPROD.dbo.map_contract_EDW CLASS ON class.CONTRACT_NBR = lkp.PolicyNumber
        WHERE   BusinessType = 'Assumed'
                AND Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 			
		
		--update to cob/class for C2F departmentcode
                --06/12/2023 SD-240789 Change C2F Dept Mapping for LOB 'C4M' (sukulkarni)
		UPDATE  edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
		SET 	cob =  CASE WHEN LineOfBusinessCode IN ('C4B', 'C4C',  'C2Z', 'C4B1', 'C4Q', 'C4R', 'C4U', 'C4V', 'C6F', 'C6I', 'C6N', 'C6R', 'C6S', 'C2CS', 'C2FC', 'C2FF') THEN 'E&O' 
							WHEN LineOfBusinessCode IN ('C48', 'C49', 'C4A', 'C4D', 'C4E', 'C4G', 'C4H', 'C4M','C44', 'C47', 'C4A1', 'C4N', 'C4T', 'C4Y', 'C4Z', 'C6J', 'C6Q') THEN 'D&O'
							ELSE cob END,
				class = CASE WHEN LineOfBusinessCode IN ('C4B', 'C4C',  'C2Z', 'C4B1', 'C4Q', 'C4R', 'C4U', 'C4V', 'C6F', 'C6I', 'C6N', 'C6R', 'C6S', 'C2CS', 'C2FC', 'C2FF') THEN 'COB40' 
							WHEN LineOfBusinessCode IN ('C48', 'C49', 'C4A', 'C4D', 'C4E', 'C4G', 'C4H','C4M', 'C44', 'C47', 'C4A1', 'C4N', 'C4T', 'C4Y', 'C4Z', 'C6J', 'C6Q') THEN 'COB50'
							ELSE class END
        WHERE   DepartmentCode='C2F';

		--update to cob/class for C2CY departmentcode
		UPDATE  edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
		SET 	cob =  'Cyber',
				class = 'CB180'
        WHERE   DepartmentCode='C2CY';

        -- Update Class Name and Class Code for new CB190, CB200 Class Codes based on Department and Line of Business
        -- 2024-02-06 SD-271416 Project Impact (ACT)

        UPDATE  edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
           SET cob    =  'ICX',  -- Class Name
               class  = 'CB190', -- Class Code
               t2code = 'C2E',
               t9Code = 'C'
           WHERE  DepartmentCode='C2E' AND LineOfBusinessCode = 'C4IX' AND BusinessType = 'Direct'

        UPDATE  edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
           SET cob    =  'Portfolio Solutions',  -- Class Name
               class  = 'CB200', -- Class Code
               t2code = 'C5',
               t9Code = 'C'
           WHERE  DepartmentCode='C5' 
              AND LineOfBusinessCode IN ('C5A1','C5A2','C5A3','C5A4','C5A5','C5A6','C5A7','C5A8','C5A9','C5AC','C5AM','C5A10')
              AND BusinessType = 'Direct'

        -- 2025-08-20 Project Gemini - move McGill to CB210
        UPDATE  edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
           SET cob    =  'McGill',  -- Class Name
               class  = 'CB210', -- Class Code
               t2code = 'C5MG',
               t9Code = 'C'
           WHERE  DepartmentCode='C5MG' 
              AND BusinessType = 'Direct'

        -- 2025-08-20 Project Gemini - move Bespoke from CB170 to CB210 for YOA 2026 onwards
        UPDATE  edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
           SET cob = 'McGill', class = 'CB210'
           WHERE   class='CB170'
                AND yoa >= 2026
				

/***************************
Lloyds Leader
***************************/

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     LloydsLeader = CASE WHEN LloydsLeader1Description = 'LLOYD''S SYNDICATE 2232 AWH'
                                         OR LloydsLeader2Description = 'LLOYD''S SYNDICATE 2232 AWH'
                                    THEN 'Y'
                                    ELSE 'N'
                               END
        WHERE   Branch in('AWAC London Lloyds','AWAC Brussels Lloyds')
                

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     LloydsLeader = 'N'
        WHERE   Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder','Lloyds China' ) 

-- However, WHERE we write 100% of a risk AND consider ourselves the lead (i.e. Treaty 13089 2010 for NTI) set us to lloyds leader
        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     LloydsLeader = 'Y' ,
                LloydsLeader1Description = 'LLOYD''S SYNDICATE 2232 AWH'
        WHERE   Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder','Lloyds China' ) 
                AND PolicyNumber COLLATE database_default IN (
                SELECT  LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr
                FROM    SRC_TIRS_DB.dbo.trty_master tm
                WHERE   rpt_ofc_cd IN ( '10', '15','16' )
                        AND trc_lead_flg = 'Y'
                        AND actual_sign_pct = 100 )




/***************************
Get Filcodes
****************************/
        UPDATE  LKP
        SET     FILCode2 = F2.sCode ,
                FILCode4 = F4.sFILCode4
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON LKP.sectionreference COLLATE SQL_Latin1_General_CP1_CI_AS = PS.sSectionReference
                JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
                JOIN SRC_LLOYDS_DB.dbo.Policy P ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfFILCode2 F2 ON PS.lTypeOfFILCode2Key = F2.lTypeOfFILCode2Key
                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfFILCode4 F4 ON PS.lTypeOfFILCode4Key = F4.lTypeOfFILCode4Key




        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     lloydscountrycode = scountrycode
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON LKP.sectionreference COLLATE SQL_Latin1_General_CP1_CI_AS = PS.sSectionReference
                JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
                JOIN SRC_LLOYDS_DB.dbo.Policy P ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
                LEFT JOIN SRC_LLOYDS_DB.dbo.PMDRel RL ON PS.lRiskExposureLocationKey = RL.lPMDRelKey


        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     --RiskCode = 'TR' ,
                COB = 'Treaty Property' ,
                Class = 'COB20' ,
                FILCode = 'SND4' ,
                PolicyTypeCode = 'RTY' ,
                PolicyTypeName = 'PROPORTIONAL TREATY' ,
                SingleRiskFlag = 'N'
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                                    tm.pro_xol_flg
                             FROM   SRC_TIRS_DB.dbo.trty_master tm
                             WHERE  rpt_ofc_cd IN ( '10', '15','16' )
                                    AND tm.pro_xol_flg = 'P'
                           ) p ON p.contract_nbr = lkp.PolicyNumber COLLATE database_default
        WHERE   lkp.Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 
                AND lkp.ProductGroup = 'Property'

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     --RiskCode = 'XR' ,
                COB = 'Treaty Property' ,
                Class = 'COB20' ,
                FILCode = 'SND3' ,
                PolicyTypeCode = 'RXL' ,
                PolicyTypeName = 'NON-PROPORTIONAL TREATY' ,
                SingleRiskFlag = 'Y'
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                                    tm.pro_xol_flg
                             FROM   SRC_TIRS_DB.dbo.trty_master tm
                             WHERE  rpt_ofc_cd IN ( '10', '15','16' )
                                    AND tm.pro_xol_flg = 'X'
                           ) p ON p.contract_nbr = lkp.PolicyNumber COLLATE database_default
        WHERE   lkp.Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 
                AND lkp.ProductGroup = 'Property'

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     --RiskCode = 'XM' ,
                COB = 'Treaty Casualty' ,
                Class = 'COB30' ,
                FILCode = 'SND3' ,
                PolicyTypeCode = 'RXL' ,
                PolicyTypeName = 'NON-PROPORTIONAL TREATY' ,
                SingleRiskFlag = 'Y'
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                                    tm.pro_xol_flg
                             FROM   SRC_TIRS_DB.dbo.trty_master tm
                             WHERE  rpt_ofc_cd IN ( '10', '15','16' )
                                    AND tm.pro_xol_flg = 'X'
                           ) p ON p.contract_nbr = lkp.PolicyNumber COLLATE database_default
        WHERE   lkp.Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 
                AND lkp.Department LIKE '%Motor%'


        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     --RiskCode = 'XG' ,
                COB = 'Treaty Casualty' ,
                Class = 'COB30' ,
                FILCode = 'SND3' ,
                PolicyTypeCode = 'RXL' ,
                PolicyTypeName = 'NON-PROPORTIONAL TREATY' ,
                SingleRiskFlag = 'Y'
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                                    tm.pro_xol_flg
                             FROM   SRC_TIRS_DB.dbo.trty_master tm
                             WHERE  rpt_ofc_cd IN ( '10', '15','16' )
                                    AND tm.pro_xol_flg = 'X'
                           ) p ON p.contract_nbr = lkp.PolicyNumber COLLATE database_default
        WHERE   lkp.Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder','Lloyds China' ) 
                AND lkp.ProductGroup IN ( 'Traditional Casualty',
                                          'Specialty Casualty', 'Specialty' )
                AND lkp.Department NOT LIKE '%Motor%'

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     --RiskCode = 'XG' ,
                COB = 'Treaty Casualty' ,
                Class = 'COB30' ,
                FILCode = 'SND3' ,
                PolicyTypeCode = 'RXL' ,
                PolicyTypeName = 'NON-PROPORTIONAL TREATY' ,
                SingleRiskFlag = 'Y'
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                                    tm.pro_xol_flg
                             FROM   SRC_TIRS_DB.dbo.trty_master tm
                             WHERE  rpt_ofc_cd IN ( '10', '15','16' )
                                    AND tm.pro_xol_flg = 'X'
                           ) p ON p.contract_nbr = lkp.PolicyNumber COLLATE database_default
        WHERE   lkp.Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder','Lloyds China' ) 
                AND lkp.ProductGroup IN ( 'Marine & Aviation',
                                          'Accident & Health' )
                AND lkp.Department NOT LIKE '%Motor%'

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     --RiskCode = 'NC' ,
                COB = 'Treaty Casualty' ,
                Class = 'COB30' ,
                FILCode = 'SND4' ,
                PolicyTypeCode = 'RTY' ,
                PolicyTypeName = 'PROPORTIONAL TREATY' ,
                SingleRiskFlag = 'N'
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                                    tm.pro_xol_flg
                             FROM   SRC_TIRS_DB.dbo.trty_master tm
                             WHERE  rpt_ofc_cd IN ( '10', '15','16' )
                                    AND tm.pro_xol_flg = 'P'
                           ) p ON p.contract_nbr = lkp.PolicyNumber COLLATE database_default
        WHERE   lkp.Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 
                AND lkp.ProductGroup IN ( 'Traditional Casualty',
                                          'Specialty Casualty' )
                AND lkp.Department NOT LIKE '%Motor%'

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     --RiskCode = 'MF' ,
                COB = 'Treaty Casualty' ,
                Class = 'COB30' ,
                FILCode = 'tba' ,
                PolicyTypeCode = 'RTY' ,
                PolicyTypeName = 'PROPORTIONAL TREATY' ,
                SingleRiskFlag = 'N'
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                                    tm.pro_xol_flg
                             FROM   SRC_TIRS_DB.dbo.trty_master tm
                             WHERE  rpt_ofc_cd IN ( '10', '15','16' )
                                    AND tm.pro_xol_flg = 'P'
                           ) p ON p.contract_nbr = lkp.PolicyNumber COLLATE database_default
        WHERE   lkp.Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 
                AND lkp.Department LIKE '%Motor%'


	
	
        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     --RiskCode = 'V' ,
                COB = 'Treaty Casualty' ,
                Class = 'COB30' ,
                --DistributionChannel = 'LNDN',
                FILCode = 'CHA4' ,
                PolicyTypeCode = 'RTY' ,
                PolicyTypeName = 'PROPORTIONAL TREATY' ,
                SingleRiskFlag = 'N'
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                                    tm.pro_xol_flg
                             FROM   SRC_TIRS_DB.dbo.trty_master tm
                             WHERE  rpt_ofc_cd IN ( '10', '15','16' )
                                    AND tm.pro_xol_flg = 'P'
                           ) p ON p.contract_nbr = lkp.PolicyNumber COLLATE database_default
        WHERE   lkp.Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 
                AND lkp.ProductGroup IN ( 'Marine & Aviation',
                                          'Accident & Health' )
                AND lkp.Department NOT LIKE '%Motor%'
				
        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     --RiskCode = 'XN' ,
                COB = 'Treaty Casualty' ,
                Class = 'COB30' ,
                FILCode = 'BRA3' ,
                PolicyTypeCode = 'RXL' ,
                PolicyTypeName = 'NON-PROPORTIONAL TREATY' ,
                SingleRiskFlag = 'Y'
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                                    tm.pro_xol_flg
                             FROM   SRC_TIRS_DB.dbo.trty_master tm
                             WHERE  rpt_ofc_cd IN ( '10', '15','16' )
                                    AND tm.pro_xol_flg = 'X'
                           ) p ON p.contract_nbr = lkp.PolicyNumber COLLATE database_default
        WHERE   lkp.Branch IN ( 'Miami Lloyds Coverholder' ,'Lloyds China') 
                AND lkp.ProductGroup IN ( 'Specialty' )		


        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     --RiskCode = 'AG' ,
                COB = 'Treaty Property' ,
                Class = 'COB20' ,
                FILCode = 'SND3' ,
                PolicyTypeCode = 'RXL' ,
                PolicyTypeName = 'NON-PROPORTIONAL TREATY' ,
                SingleRiskFlag = 'Y'
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                                    tm.pro_xol_flg
                             FROM   SRC_TIRS_DB.dbo.trty_master tm
                             WHERE  rpt_ofc_cd IN ( '10', '15','16' )
                                    AND tm.pro_xol_flg = 'X'
                           ) p ON p.contract_nbr = lkp.PolicyNumber COLLATE database_default
        WHERE   lkp.Branch IN ( 'Lloyds','Lloyds China' )
                AND lkp.ProductGroup = 'Marine & Aviation'
                AND lkp.department = 'Agriculture'	

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     --RiskCode = 'HA' ,
                COB = 'Treaty Property' ,
                Class = 'COB20' ,
                FILCode = 'SND4' ,
                PolicyTypeCode = 'RTY' ,
                PolicyTypeName = 'PROPORTIONAL TREATY' ,
                SingleRiskFlag = 'N'
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                                    tm.pro_xol_flg
                             FROM   SRC_TIRS_DB.dbo.trty_master tm
                             WHERE  rpt_ofc_cd IN ( '10', '15','16' )
                                    AND tm.pro_xol_flg = 'P'
                           ) p ON p.contract_nbr = lkp.PolicyNumber COLLATE database_default
        WHERE   lkp.Branch IN ( 'Lloyds' ,'Lloyds China')
                AND lkp.ProductGroup = 'Marine & Aviation'
                AND lkp.department = 'Agriculture'
	

        UPDATE  edw_preprod.dbo.lookup_lloyds_openbox
        SET     class = 'COB80' ,
                cob = 'Treaty Property - CAT'
        WHERE   businesstype = 'Assumed'
                AND policynumber NOT LIKE 'P%'
                AND department = 'Property Cat'
                AND yoa >= 2014

        UPDATE  edw_preprod.dbo.lookup_lloyds_openbox
        SET     class = 'COB90' ,
                cob = 'Treaty Property - Non CAT'
        WHERE   businesstype = 'Assumed'
                AND policynumber NOT LIKE 'P%'
                AND department <> 'Property Cat'
                AND productgroup = 'Property'
                AND yoa >= 2014

        UPDATE  edw_preprod.dbo.lookup_lloyds_openbox
        SET     class = 'COB90' ,
                cob = 'Treaty Property - Non CAT'
        WHERE   businesstype = 'Assumed'
                AND policynumber NOT LIKE 'P%'
                AND department = 'Agriculture'
                AND productgroup = 'Marine & Aviation'
                AND yoa >= 2014

--set risk codes for TIRS business only
update 
ob
set ob.RiskCode=risksplits.riskcode
from 
edw_preprod.dbo.lookup_lloyds_openbox ob inner join
(select * from
(select 
policynumber, 
riskcode,
ROW_NUMBER() OVER ( PARTITION BY policynumber ORDER BY riskcodesplitpc DESC, riskcode ASC ) AS rank
from 
EDW_PREPROD.lloyds.TBL_LLYDS_RISKSPLITS) as rs
where 
rank=1) risksplits
on ob.policynumber=risksplits.policynumber
where
ob.PolicyNumber not like 'P%' and ob.PolicyNumber not like 'C%' 				
				

                           					


        UPDATE  LKP
        SET     AccountingPeriod = PS.AccountingPeriod
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN ( SELECT   sSectionReference ,
                                REPLACE(( LEFT(CONVERT(VARCHAR, PS.dtDateSigned, 120),
                                               7) ), '-', '/') AS AccountingPeriod ,
                                ROW_NUMBER() OVER ( PARTITION BY lOriginalPolicySectionKey ORDER BY lPolicySectionKey ) AS RowNum
                       FROM     SRC_LLOYDS_DB.dbo.PolicySection PS
                       WHERE    dtDateSigned IS NOT NULL
                     ) PS ON PS.sSectionReference = LKP.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS
                             AND PS.RowNum = 1

/***************************************************
UPDATE Policy level premium fields for TIRS Treaty
*****************************************************/
        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     PolicyPremiumCurrency = OriginalCurrencyCode ,
                PolicyPremiumROE = ReportingROE ,
--PolicyLimitROE =ReportingROE,---added BY TQ 03/15/2011
                Written_Premium_Policy_100Percent = Written_Premium_Original_100Percent ,
                Written_Premium_Net_Policy_100Percent = Written_Premium_Net_Original_100Percent ,
                Written_Premium_Policy = Written_Premium_Original ,
                Written_Premium_Net_Policy = Written_Premium_Net_Original
        WHERE   Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 
		
/********************************************
UPDATE Policy Signed AND reporting premiums
********************************************/

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     Written_Premium_Policy_Signed = SignedLinePercent
                * Written_Premium_Policy_100Percent / 100 ,
                Written_Premium_Net_Policy_Signed = SignedLinePercent
                * Written_Premium_Net_Policy_100Percent / 100 ,
                Written_Premium_Policy_Reporting = SignedLinePercentReporting
                * Written_Premium_Policy_100Percent / 100 ,
                Written_Premium_Net_Policy_Reporting = SignedLinePercentReporting
                * Written_Premium_Net_Policy_100Percent / 100


/******************************************
UPDATE written AND signed exposure for OB
*******************************************/

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     PolicyExposureOrig_Signed = dExposureS ,
                PolicyExposureUSD_Signed = case when isnull(dlimitROE,0) = 0 then 0 else CONVERT(DECIMAL(20, 2), dExposureS / dlimitROE) end,
                PolicyExposureOrig = dExposureW ,
                PolicyExposureUSD = case when isnull(dlimitROE,0) = 0 then 0 else CONVERT(DECIMAL(20, 2), dExposureW / dlimitROE) end,
                PolicyExposureOrig_Reporting = dExposureT ,
                PolicyExposureUSD_Reporting = case when isnull(dlimitROE,0) = 0 then 0 else CONVERT(DECIMAL(20, 2), dExposureT / dlimitROE) end
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX OB
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_OPENBOX_LIMITS LKPLIM ON LKPLIM.sectionreference = OB.sectionreference COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   LKPLIM.TypeOfLimitBasisCode = 'RPL'--only the reporting policy level limits


/********************************************
UPDATE Policy USD limits for Assumed lloyds
********************************************/

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     PolicyLimitUSD = ( PolicyLimitOrig / PolicyLimitROE ) ,
                PolicyExcessUSD = ( PolicyExcessOrig / dSLExcessROE )
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX OB
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_OPENBOX_LIMITS LKPLIM ON LKPLIM.sectionreference = OB.sectionreference COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   LKPLIM.TypeOfLimitBasisCode = 'RPL'--only the reporting policy level limits
                AND branch NOT IN ( 'Lloyds', 'Miami Lloyds Coverholder','Lloyds China' )  
                AND businesstype = 'Assumed'

/*********************************
UPDATE PolicySigningStatus
*********************************/

        UPDATE  LKP
        SET     PolicySigningStatus = CASE WHEN PS.lPolicyKey IS NOT NULL
                                           THEN 'Cash'
                                           WHEN PS.lPolicyKey IS NULL
                                                AND lkp.signedlinepercent <> 0
                                           THEN 'Signed'
                                           ELSE 'Written'
                                      END
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN SRC_LLOYDS_DB.dbo.Policy PO ON PO.sPolicyReference = LKP.PolicyNumber COLLATE SQL_Latin1_General_CP1_CI_AS
                LEFT JOIN PolicySigningCash PS ON PO.lPolicyKey = PS.lPolicyKey


/********************************************
UPDATE Policy USD limits for TIRS
********************************************/

   INSERT  src_lloyds_db.lkp.lookup_tirs_limits
                ( contract_nbr ,
                  lmt_amt ,
                  lmt_amt_usd ,
                  retention_amt ,
                  retention_amt_usd ,
                  aw_trty_lmt ,
                  aw_trty_lmt_usd ,
                  curr_cd ,
                  isocode ,
                  fxrate
                )
                SELECT  LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                        SUM(tl.lmt_amt) AS lmt_amt ,
                        SUM(tl.lmt_amt) * fx.EXCHANGE_RATE AS lmt_amt_usd ,
                        MAX(ISNULL(retention_amt, 0)) AS retention_amt ,
                        MAX(ISNULL(retention_amt, 0)) * fx.EXCHANGE_RATE AS retention_amt_usd ,
                        SUM(tl.trc_trty_lmt) AS aw_trty_lmt ,
                        SUM(tl.trc_trty_lmt) * fx.EXCHANGE_RATE AS aw_trty_lmt_usd ,
                        tl.curr_cd ,
                        fx.K1CURRENCY_CODE AS isocode ,
                        fx.EXCHANGE_RATE AS fxrate
                FROM    SRC_TIRS_DB.dbo.trty_limit tl
                        INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = tl.trty_key
                        INNER JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE fx ON fx.tirs_currency_code = tl.curr_cd COLLATE database_default
                                                              AND fx.latest_rates_flg = 'Y'
                                                              AND tm.rpt_ofc_cd IN (
                                                              '10', '15','16' )
                                                              AND accum_lmt_flg = 'y'

GROUP BY                trty_no ,
                        und_yr ,
                        curr_cd ,
                        accum_lmt_flg ,
                        fx.EXCHANGE_RATE ,
                        fx.K1CURRENCY_CODE


/****************************
04/26/2011: rmotiani updated code FROM tl.lmt_amt * policylimitROE to tl.lmt_amt / policylimitROE 
****************************/
        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     policylimitROE = CAST(1 / tl.fxrate AS DECIMAL(18, 7)) ,
                policylimitorig = tl.lmt_amt ,
                policylimitusd = tl.lmt_amt_usd ,
                policylimitcurrency = tl.isocode ,
                PolicyExcessOrig = tl.retention_amt ,
                PolicyExcessUSD = tl.retention_amt_usd ,
                PolicyExposureOrig_Reporting = tl.aw_trty_lmt ,
                PolicyExposureUSD_Reporting = tl.aw_trty_lmt_usd ,
                PolicyExposureOrig_Signed = tl.aw_trty_lmt ,
                PolicyExposureUSD_Signed = tl.aw_trty_lmt_usd ,
                PolicyExposureOrig = tl.aw_trty_lmt ,
                PolicyExposureUSD = tl.aw_trty_lmt_usd
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX ll
                INNER JOIN ( SELECT * ,
                                    ROW_NUMBER() OVER ( PARTITION BY CONTRACT_NBR ORDER BY lmt_amt_usd DESC ) AS Row_num
                             FROM   src_lloyds_db.lkp.lookup_tirs_limits
                           ) tl ON tl.CONTRACT_NBR = ll.policynumber COLLATE database_default
        WHERE   tl.Row_num = 1



/********************************
UPDATE TIRS policy premium Currency Code
********************************/

   -- UPDATE tirs currency codes
        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     PolicyPremiumCurrency = iso.CurrencyCode
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN edw_preprod.dbo.LOOKUP_LLOYDS_PMD_CURRENCY iso ON iso.TIRS_Code = lkp.PolicyPremiumCurrency
        WHERE   Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 


/********************************
UPDATE TIRS accounting period
********************************/
        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     AccountingPeriod = ap.reg_date_period
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT DISTINCT
                                    mc.CONTRACT_NBR ,
                                    REPLACE(reg_dt.MONTH_CODE, 'M', '/') AS reg_date_period
									, ROW_NUMBER() OVER ( PARTITION BY mc.CONTRACT_NBR ORDER BY reg_dt.K2PERIOD_OF_TIME ASC ) AS RowNum
                             FROM   EDW_PREPROD.dbo.MAP_CONTRACT mc ,
                                    EDW_PREPROD.dbo.MAP_TIME reg_dt ,
                                    EDW_PREPROD.WHSUSR.RS_RI_Acct rs
                             WHERE  mc.END_DATE = '12/31/9999'
                                    AND mc.RPT_OFF_CD IN ( '10', '15','16' ) 
                                    AND rs.CONTRACT_OID = mc.BE_ID
                                    AND reg_dt.BE_ID = rs.TIRS_ACCT_RGTN_DAY__OID
                             GROUP BY mc.CONTRACT_NBR ,
                                    reg_dt.K2PERIOD_OF_TIME ,
                                    reg_dt.MONTH_CODE
                             HAVING SUM(rs.WRTN_PREM_USD) <> 0
                           ) ap ON ap.CONTRACT_NBR = lkp.PolicyNumber COLLATE database_default
						                                AND ap.RowNum = 1

 /****************************
 UPDATE PolicyPremiumROE for void policies
 *****************************/

        UPDATE  LKP
        SET     PolicyPremiumROE = PLKP.Max_PolicyPremiumROE
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN ( SELECT   PolicyNumber ,
                                MAX(PolicyPremiumROE) AS Max_PolicyPremiumROE
                       FROM     EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
                       GROUP BY PolicyNumber
                     ) PLKP ON PLKP.PolicyNumber = LKP.PolicyNumber
        WHERE   PolicyPremiumROE = 0

 
/**********************************
UPDATE TIV
*********************************/


        UPDATE  LKP
        SET     TIVCCY = C.SCCY ,
                TIVROE = dTreatyProRataAccountROE ,
                TIVOrig = NTSITIV ,
                TIVUSD = NTSITIV / dTreatyProRataAccountROE
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON LKP.sectionreference COLLATE SQL_Latin1_General_CP1_CI_AS = PS.sSectionReference
                JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
                JOIN SRC_LLOYDS_DB.dbo.Policy P ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
                LEFT JOIN SRC_LLOYDS_DB.dbo.Currency C ON C.LCURRENCYKEY = PS.lTreatyProRataAccountCurrencyKey



/*********************************
Predicted exchange rate
**********************************/

        UPDATE  LKP
        SET     PredictedSettlementCCY = PSC.SettlementCurrencyCode ,
                PredictedSettlementROE = PSC.ExchangeRate
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_PREDICTED_SETTLEMENT_CURRENCY PSC ON LKP.OriginalCurrencyCode COLLATE SQL_Latin1_General_CP1_CI_AS = PSC.OriginalCurrencyCode




--segmental Class

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     SegmentalClassFlagKey = CASE WHEN PolicyTypeCode IN ( 'CAS',
                                                              'PRO' ) THEN 1
                                             ELSE 2
                                        END ,
                SegmentalClassFlag = CASE WHEN PolicyTypeCode IN ( 'CAS',
                                                              'PRO' )
                                          THEN 'Direct'
                                          ELSE 'Reinsurance'
                                     END
	
--update for ob
update ob
set
SegmentalClassFlagKey = 2,
SegmentalClassFlag = 'Reinsurance' 
from
EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX ob
inner join
SRC_LLOYDS_DB.dbo.policysection b 
on b.sSectionReference = ob.sectionreference collate database_default
inner join src_lloyds_db.dbo.ClientMOP c 
on b.lTypeofClientMOPKey=c.lClientMOPKey  
where
c.scode not in ('PRO','CAS')

--update for assumed genius
UPDATE ob
SET
SegmentalClassFlagKey = 2,
SegmentalClassFlag = 'Reinsurance' 
FROM
EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX ob WHERE policynumber IN
(SELECT  
coguda00.PLCY_NBR
FROM 
EDW_PREPROD.dbo.vw_MAP_POLICY_DIRECT_EDW coguda00, 
EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW coguda01, 
EDW_PREPROD.dbo.ATT_COV_EDW coguda02, 
EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY
WHERE 
coguda01.START_DATE <= GETDATE() AND coguda01.END_DATE > GETDATE() AND 
coguda02.START_DATE <= GETDATE() AND coguda02.END_DATE > GETDATE() AND 
coguda00.PLCY_SECT_DET = coguda01.BE_ID AND 
coguda00.COV = coguda02.BE_ID AND  
NOT ATT_PLCY.ICP IS NULL AND 
coguda00.BRANCH_NAME LIKE '%Lloyds%' AND 
ATT_PLCY.POLICY_SOURCE = 'GENIUS' AND 
ATT_PLCY.MSTR_PLCY_CD = coguda00.MSTR_PLCY_CD AND 
ASSMD_DIRECT_NAME='Assumed')								 
									 

		IF OBJECT_ID('tempdb.dbo.#OBSegmentalClass') IS NOT NULL
		BEGIN
			DROP TABLE #OBSegmentalClass;
		END; 

        SELECT DISTINCT
        LKPSC.SegmentalClassFlagKey
        , LKPSC.RiskCode
        , LKPSC.SegmentalClass
        --, ROW_NUMBER() OVER ( PARTITION BY LKPSC.SegmentalClassFlagKey ORDER BY LKPSC.SegmentalClass, LKPSC.RiskCode ) AS RowNum
        INTO #OBSegmentalClass
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX OB
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_SEGMENTAL_CLASS LKPSC ON LKPSC.RiskCode = OB.RiskCode COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              AND LKPSC.SegmentalClassFlagKey = OB.SegmentalClassFlagKey

        --SELECT DISTINCT * FROM #OBSegmentalClass ORDER BY SegmentalClassFlagKey, RiskCode

        UPDATE  OB
        SET     SegmentalClass = LKPSC.SegmentalClass
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX OB
                JOIN #OBSegmentalClass LKPSC ON LKPSC.RiskCode = OB.RiskCode COLLATE SQL_Latin1_General_CP1_CI_AS
                                             AND LKPSC.SegmentalClassFlagKey = OB.SegmentalClassFlagKey



/***************************
Premium Warranty
****************************/



        UPDATE  LKP
        SET     
                PremiumWarrantyFlag = CASE PS.bPremWarranty
                                        WHEN 0 THEN 'N'
                                        ELSE 'Y'
                                      END ,
                PremiumWarrantyCode = TOPWC.scode ,
                PremiumWarrantyDesc = TOPWC.sPremwarrantyClause
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON LKP.sectionreference COLLATE SQL_Latin1_General_CP1_CI_AS = PS.sSectionReference
                JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
                JOIN SRC_LLOYDS_DB.dbo.Policy P ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfPremWarrantyClause TOPWC ON PS.lPremWarrantyClauseKey = TOPWC.lTypeOfPremWarrantyClauseKey


/*********************************
COB Loss ratio
********************************/
        UPDATE  OB
        SET     COBBusinessPlanLossRatioPercent = LCD.BusinessPlanLossRatioPercent,
		COBBusinessPlanGrossLossRatioPercent = LCD.BusinessPlanGrossLossRatioPercent
    FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX OB
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS_DETAILS LCD ON CASE
                                                              WHEN Department IN (
                                                              'AEROSPACE',
                                                              'AIRLINES',
                                                              'GENERAL AVIATION' )
                                                              THEN OB.Class
                                                              + ob.t2code
                                                              ELSE ob.class
                                                              END COLLATE SQL_Latin1_General_CP1_CI_AS = LCD.ClassCode
                                                              AND OB.YOA = LCD.YearofAccount

--coverholderpin..via mds
UPDATE  OB
SET ob.coverholderpin = Substring((REPLACE(ch.pin, ' ', '')), 1, 9)
from
EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX OB
join
mds.mdm.Lloyds_Master_Policy mp on ob.policynumber=mp.code collate database_default
join
mds.mdm.coverholder ch on mp.coverholder_code = ch.code
where
mp.validationstatus='Validation Succeeded' and 
ch.validationstatus='Validation Succeeded' and
ch.pin is not null

															  
--ActualBenchmarkLossRatioPercent

update m
set
ActualBenchmarkLossRatioPercent=p.Expected_Loss_Ratio_Perc
from 
edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX m,
edw_staging.dbo.TBL_PRICING_PMD p
where 
m.PolicyNumber=p.policynumber collate database_default
        
        
        
        


/**************************************
Fudge factor
**************************************/
/*************************************
Get Cash
**************************************/

        UPDATE  LKP
        SET     CashNetSettlement = ( PS.CashNetSettlement
                                      * Written_Premium_Net_Original_Reporting )
                / LKPTOT.Total_Written_Premium_Net_Original_Reporting
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN ( SELECT   SUM(dAmountShare) AS CashNetSettlement ,
                                sSectionReference ,
                                OriginalCurrencyCode
                       FROM     PolicySigningCash
                       GROUP BY sSectionReference ,
                                OriginalCurrencyCode
                     ) PS ON PS.sSectionReference = LKP.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS
                             AND PS.OriginalCurrencyCode = LKP.OriginalCurrencyCode COLLATE SQL_Latin1_General_CP1_CI_AS
                JOIN ( SELECT   SectionReference ,
                                SUM(Written_Premium_Net_Original_Reporting) AS Total_Written_Premium_Net_Original_Reporting ,
                                OriginalCurrencyCode
                       FROM     EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                       GROUP BY SectionReference ,
                                OriginalCurrencyCode
                     ) LKPTOT ON LKP.SectionReference = LKPTOT.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS
                                 AND LKP.OriginalCurrencyCode = LKPTOT.OriginalCurrencyCode COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   LKPTOT.Total_Written_Premium_Net_Original_Reporting <> 0



        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     Written_Premium_CNV_Reporting = CASE ReturnPremiumCCY
                                                  WHEN 'USD'
                                                  THEN Written_Premium_Return_Reporting
                                                       / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                           FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE er
                                                           WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND er.yoa = LOOKUP_LLOYDS_OPENBOX.YOA
                                                         )
                                                  ELSE Written_Premium_Return_Reporting
                                                END ,
                SettlementExchangeDifference_CNV_Reporting = CASE ReturnPremiumCCY
                                                              WHEN 'USD'
                                                              THEN SettlementExchangeDifference_Return_Reporting
                                                              / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                              FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE er
                                                              WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND er.yoa = LOOKUP_LLOYDS_OPENBOX.YOA
                                                              )
                                                              ELSE SettlementExchangeDifference_Return_Reporting
                                                             END ,
                Written_Premium_AcquisitionCost_Return_CNV_Reporting = CASE ReturnPremiumCCY
                                                              WHEN 'USD'
                                                              THEN Written_Premium_AcquisitionCost_Return_Reporting
                                                              / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                              FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE er
                                                              WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND er.yoa = LOOKUP_LLOYDS_OPENBOX.YOA
                                                              )
                                                              ELSE Written_Premium_AcquisitionCost_Return_Reporting
                                                              END
        WHERE   CashNetSettlement <> 0








--icp
        UPDATE  LKP
        SET     
                ICPFlag = p.icp_ceded_flg
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN ( SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
                                    icp_ceded_flg 
                             FROM   SRC_TIRS_DB.dbo.trty_master
                             WHERE  rpt_ofc_cd IN ( '10', '15','16' )
                           ) p ON p.contract_nbr = lkp.PolicyNumber COLLATE database_default
        WHERE   lkp.Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 

      
        UPDATE  LKP
        SET     ICPFlag = ps.lICPCededKey
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN ( SELECT DISTINCT
                                PS.ssectionreference ,
                                CASE WHEN ps.lICPCededKey = 2 THEN 'Y'
                                     ELSE 'N'
                                END AS lICPCededKey
                       FROM     SRC_LLOYDS_DB.dbo.PolicySection PS
                                JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
                                JOIN SRC_LLOYDS_DB.dbo.Policy P ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
                     ) PS ON PS.sSectionReference = LKP.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   lkp.Branch NOT IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China'); 

  INSERT  EDW_PREPROD.dbo.LOOKUP_LLOYDS_GENIUS_ICP
                ( PolicyNumber ,
                  ICP
                )
                SELECT  DISTINCT
                        LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                        CASE WHEN MYCO07 = '' THEN 'N'
                             ELSE MYCO07
                        END AS ICP
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                WHERE   ( zuma.MACNCD IN ( 'AWLL' , 'AWAL') )
                        AND ( ( zuco.COCTCO = 'OCC'
                                AND MAMAPC LIKE 'casp%'
                                AND MYEDDC = 'GBED1P'
                              )
                              OR ( MAMAPC IN ( 'CASG', 'CASH' )
                                   AND COCTCO = 'DATA'
                                   AND MYEDDC = 'GBED1P'
                                 )
                            )
				


			-- baseline N	
        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     ICPFlag = 'N'
        WHERE   Branch IN ( 'AWAC Singapore Lloyds',
                            'AWAC Singapore Lloyds Delta', 'AWAC Miami Lloyds' )

			-- Y where applicable
        UPDATE  lkp
        SET     ICPFlag = 'Y'
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_LLOYDS_GENIUS_ICP kk ON kk.PolicyNumber = lkp.PolicyNumber
                                                               AND (  kk.ICP = 'Y' OR lkp.YOA='2016')    
								  


--sol II class
update lkp
set lkp.solvency_II_class_desc=mds.[Solvency Class_Name]
from 
edw_preprod.dbo.lookup_lloyds_openbox lkp
inner join mds.mdm.Method_Of_Placement mop on lkp.policytypecode=mop.code collate database_default
inner join  mds.mdm.Lloyds_Solvency_Class_Mapping mds
on
case 
when mop.[Lloyds Method of Placement_Code] = 'Direct' and lkp.reassuredname is not null then 'Non-Proportional RI' else mop.[Lloyds Method of Placement_Code] end
=mds.[Lloyds Method of Placement_Code] and lkp.riskcode=mds.[Lloyds Risk Code_Code];

/********************************************
set dominant ccy information
*********************************************/

        WITH    results
                  AS ( SELECT   a.policynumber ,
                                a.OriginalCurrencyCode ,
                                a.Written_Premium_Original_Reporting ,
                                a.Written_Premium_USD_Reporting ,
                                ROW_NUMBER() OVER ( PARTITION BY a.PolicyNumber ORDER BY a.Written_Premium_USD_Reporting DESC ) premrank ,
                                COUNT(a.OriginalCurrencyCode) OVER ( PARTITION BY a.PolicyNumber ) noofccys
                       FROM     edw_preprod.dbo.lookup_lloyds_openbox a
                       GROUP BY a.policynumber ,
                                a.OriginalCurrencyCode ,
                                a.Written_Premium_Original_Reporting ,
                                a.Written_Premium_USD_Reporting
                     )
            UPDATE  l
            SET     PolicyPremiumCurrency = d.originalcurrencycode ,
                    PolicyPremiumROE = d.reportingroe ,
                    Written_Premium_Policy = l.Written_Premium_USD
                    * d.reportingroe ,
                    Written_Premium_Policy_100Percent = l.Written_Premium_USD_100Percent
                    * d.reportingroe ,
                    Written_Premium_Net_Policy_100Percent = l.Written_Premium_Net_USD_100Percent
                    * d.reportingroe ,
                    Written_Premium_Net_Policy = l.Written_Premium_Net_USD
                    * d.reportingroe ,
                    Written_Premium_Policy_Signed = l.Written_Premium_USD_Signed
                    * d.reportingroe ,
                    Written_Premium_Net_Policy_Signed = l.Written_Premium_Net_USD_Signed
                    * d.reportingroe ,
                    Written_Premium_Policy_Reporting = l.Written_Premium_USD_Reporting
                    * d.reportingroe ,
                    Written_Premium_Net_Policy_Reporting = l.Written_Premium_Net_USD_Reporting
                    * d.reportingroe
            FROM    edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX l
                    INNER JOIN results c ON l.PolicyNumber = c.PolicyNumber
                                            AND l.OriginalCurrencyCode = c.OriginalCurrencyCode
                    INNER JOIN ( SELECT policynumber ,
                                        originalcurrencycode ,
							   -- CAST(Written_Premium_Original_Reporting AS DECIMAL(22,12)) / CAST(Written_Premium_USD_Reporting AS DECIMAL(22,12)) AS reportingroe
                                        CASE WHEN isnull(Written_Premium_USD_Reporting,0) = 0
                                             THEN CAST (written_Premium_USD_Reporting AS DECIMAL(38, 12))
                                             ELSE CAST(Written_Premium_Original_Reporting AS DECIMAL(38, 12))
                                                  / CAST(Written_Premium_USD_Reporting AS DECIMAL(38, 12))
                                        END AS reportingroe
                                 FROM   results
                                 WHERE  premrank = 1
                               ) d ON c.PolicyNumber = d.policynumber
            WHERE   c.noofccys > 1;



			--/***************************************
            --UPDATE FAC and Treaty PC's --pc march 13
            --***************************************/                    

            SELECT   CASE WHEN MAP_POLICY_DIRECT.BRANCH_NAME IN ('AWAC Singapore Lloyds Delta','AWAC Miami Lloyds' )
                            THEN ATT_PLCY_SECT_DET_EDW.PLCY_SECT_DET_CD ELSE MAP_POLICY_DIRECT.PLCY_NBR END AS Policy_Number_Sec_Ref ,
                    MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD AS Original_Currency_Code ,
                    SUM(RS_Direct_Underwriting.PREMIUM) AS Premium_Original ,
                    SUM(CASE WHEN MAP_POLICY_RI.PLCY_TYPE_NAME = 'Treaty RI'
                                THEN RS_Direct_Underwriting.CEDEDPREMIUM
                                ELSE 0 END) AS Ceded_Premium_Original_Treaty ,
                    SUM(CASE WHEN MAP_POLICY_RI.PLCY_TYPE_NAME = 'Treaty RI'
                                THEN RS_Direct_Underwriting.CEDED_ACQUISITION_COST
                                ELSE 0 END) AS Ceded_Acq_Costs_Original_Treaty ,
                    SUM(CASE WHEN MAP_POLICY_RI.PLCY_TYPE_NAME <> 'Treaty RI'
                                THEN RS_Direct_Underwriting.CEDEDPREMIUM
                                ELSE 0 END) AS Ceded_Premium_Original_Fac ,
                    SUM(CASE WHEN MAP_POLICY_RI.PLCY_TYPE_NAME <> 'Treaty RI'
                                THEN RS_Direct_Underwriting.CEDED_ACQUISITION_COST
                                ELSE 0 END) AS Ceded_Acq_Costs_Original_Fac
			INTO     #RI
            FROM     EDW_PREPROD.WHSUSR.RS_Direct_Underwriting RS_Direct_Underwriting
                    INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY_DIRECT on RS_Direct_Underwriting.DIRECT_MSTR_PLCY_OID = MAP_POLICY_DIRECT.BE_ID
                    INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI MAP_POLICY_RI ON RS_Direct_Underwriting.CEDED_MSTR_PLCY_OID = MAP_POLICY_RI.BE_ID
                    INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW ATT_PLCY_SECT_DET_EDW 
						on MAP_POLICY_DIRECT.PLCY_SECT_DET  = ATT_PLCY_SECT_DET_EDW.BE_ID and ATT_PLCY_SECT_DET_EDW.END_DATE = '12/31/9999'
                    INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIGINAL_CURRENCY
						on RS_Direct_Underwriting.ORIG_ORIG_CURR_OID = MAP_ORIGINAL_CURRENCY.BE_ID and MAP_ORIGINAL_CURRENCY.END_DATE = '12/31/9999'
            WHERE    MAP_POLICY_DIRECT.source_key in (1,2,3)
					AND MAP_POLICY_DIRECT.BRANCH_NAME IN ('AWAC Singapore Lloyds','AWAC Singapore Lloyds Delta','AWAC London Lloyds', 'AWAC Miami Lloyds')
            GROUP BY CASE WHEN MAP_POLICY_DIRECT.BRANCH_NAME IN ('AWAC Singapore Lloyds Delta','AWAC Miami Lloyds' )
                            THEN ATT_PLCY_SECT_DET_EDW.PLCY_SECT_DET_CD ELSE MAP_POLICY_DIRECT.PLCY_NBR END ,
                    MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD
            HAVING   SUM(RS_Direct_Underwriting.PREMIUM) <> 0
                     
            UPDATE  llp
            SET     fac_percent = ISNULL(CASE WHEN Ceded_Premium_Original_Fac <> 0 and Premium_Original<>0 and ABS(Premium_Original) > .05
                                              THEN ( ABS(Ceded_Premium_Original_Fac)
                                                     / ABS(Premium_Original) )
                                                   * 100
                                              ELSE 0
                                         END, 0) ,
                    fac_commission_percent = ISNULL(CASE WHEN Ceded_Acq_Costs_Original_Fac <> 0 and Ceded_Premium_Original_Fac<>0
                                                         THEN ( ABS(Ceded_Acq_Costs_Original_Fac)
                                                              / ABS(Ceded_Premium_Original_Fac) )
                                                              * 100
                                                         ELSE 0
                                                    END, 0) ,
                    treaty_percent = ISNULL(CASE WHEN Ceded_Premium_Original_Treaty <> 0 and ABS(Premium_Original) > .05 AND ABS(Premium_Original) <> ABS(Ceded_Premium_Original_Fac)
                                                 THEN ( ABS(Ceded_Premium_Original_Treaty)
                                                        / ( ABS(Premium_Original)
                                                            - ABS(Ceded_Premium_Original_Fac) ) )
                                                      * 100
                                                 ELSE 0
                                            END, 0) ,
                    brokerage_percent = ISNULL(CASE WHEN Ceded_Acq_Costs_Original_Treaty <> 0 and Ceded_Premium_Original_Treaty<>0
                                                    THEN ( ABS(Ceded_Acq_Costs_Original_Treaty)
                                                           / ABS(Ceded_Premium_Original_Treaty) )
                                                         * 100
                                                    ELSE 0
                                               END, 0)
            FROM    edw_preprod.dbo.lookup_lloyds_openbox llp
                    LEFT OUTER JOIN #RI ri ON ri.Policy_Number_Sec_Ref = CASE
                                                              WHEN llp.Branch IN (
                                                              'AWAC Singapore Lloyds Delta',
                                                              'AWAC Miami Lloyds' )
                                                              THEN llp.policysectiondetailcode
                                                              ELSE llp.policynumber
                                                              END
                                          AND ri.Original_Currency_Code = llp.originalcurrencycode


            --end of update treaty and fac

			--//***************
			--Updating null Brokerage_original_Reporting
			--//***************

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     Brokerage_Original_Reporting = 0
        WHERE   Brokerage_Original_Reporting IS NULL 


			-- temp fix NR 2013-01-02 
        DELETE  FROM EDW_PREPROD..LOOKUP_LLOYDS_OPENBOX
        WHERE   SectionReference = '62738900101001'
                AND Brokerage_USD_Signed = 0

			
						
		--pc add agreement type (i.e binder etc) info
		

				--genius

		IF OBJECT_ID('tempdb.dbo.#GeniusMaster') IS NOT NULL
		BEGIN
			DROP TABLE #GeniusMaster;
		END; 
                 --UPDATE  a
        --SET
        SELECT a.policynumber
        , agreement_type = CONVERT(VARCHAR(50), ISNULL(poltype.CVV235,
                                                             '')) ,
                master_policy = CONVERT(VARCHAR(50), ISNULL(MYEDR1, '')) ,
                bordereau_frequency = CONVERT(VARCHAR(50), ISNULL(bordfreq.AVAVDS, '')) ,
                master_epi_orig_100 = ISNULL(CONVERT(DECIMAL(12, 2), MYENU1),
                                             0)
             , ROW_NUMBER() OVER ( PARTITION BY LTRIM(RTRIM(zuma.MAPORF)) ORDER BY CONVERT(VARCHAR(50), ISNULL(MYEDR1, '')) DESC, CONVERT(VARCHAR(50), ISNULL(bordfreq.AVAVDS, '')) DESC ) AS RowNum
        INTO #GeniusMaster
        FROM    edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX a
                inner join    SRC_GENIUS_DB.dbo.zumaDF00_Master zuma ON LTRIM(RTRIM(zuma.MAPORF)) = a.policynumber COLLATE Latin1_General_CI_AI
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
                                                              AND MAMASE = SKMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SKMANU = SFMANU
                                                              AND SKMASE = SFMASE
                                                              AND SKRKRS = SFRKRS
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON SFMANU = zuco.COMANU
                                                              AND SFMASE = zuco.COMASE
                                                              AND SFRKRS = CORKRS
                                                              AND SFSDSQ = COSDSQ
                                                              AND zuco.COCTCO = 'BNDR'
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                                                              AND zuco.corkrs = zum0.M0RKRS
                                                              AND zuco.COSDSQ = zum0.M0SDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 poltype ON poltype.CVVG01 = 'BD'
                                                              AND poltype.CVV243 = MYCO01
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value bordfreq ON bordfreq.AVVLCD = 'BX'
                                                              AND bordfreq.AVAVCD = MYCO02
                WHERE   1 = 1
                        AND MYCO01 <> '1'

        UPDATE  a
        SET     a.agreement_type = tmp.agreement_type ,
                a.master_policy = tmp.master_policy ,
                a.bordereau_frequency = tmp.bordereau_frequency ,
                a.master_epi_orig_100 = tmp.master_epi_orig_100
        FROM    edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX a
        JOIN #GeniusMaster tmp
        ON tmp.policynumber = a.policynumber
        WHERE 1 = 1
		AND RowNum = 1
				
				--ob
        UPDATE  a
        SET     agreement_type = tmpol.sTypeOfMasterPolicy ,
                master_policy = CASE 
                                  WHEN tmpol.sTypeOfMasterPolicy LIKE 'MASTER%' THEN NULL
                                  ELSE masterpol.sPolicyReference
                                END ,
                bordereau_frequency = bf.sBordereauFrequency ,
                master_epi_orig_100 = CASE c.LCURRENCYKEY
										WHEN ps.lPolicySectionCurrencyKey THEN ps.dMasterEPI
										ELSE NULL
										END ,
                premium_income_limit = ps.dPremiumIncomeLimit ,
                binder_master_policy_currency_ROE = ps.dSectionPremiumROE 
        FROM    edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX a
                INNER JOIN SRC_LLOYDS_DB.dbo.Policy pol ON a.policynumber = pol.sPolicyReference COLLATE Latin1_General_CI_AI
                INNER JOIN SRC_LLOYDS_DB.dbo.PolicyFolder pf ON pf.lPolicyFolderKey = pol.lPolicyFolderKey
                INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfMasterPolicy tmpol ON tmpol.lTypeOfMasterPolicyKey = pf.lTypeOfMasterPolicyKey
                LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.Policy masterpol ON pol.lMasterPolicyKey = masterpol.lPolicyKey
                LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.BordereauFrequency bf ON bf.lBordereauFrequencyKey = pf.lBordereauFrequencyKey
                LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps ON ps.lPolicyKey = pol.lPolicyKey and pol.lActivePolicyActivityKey = PS.lPolicyActivitykey
				INNER JOIN SRC_LLOYDS_DB.dbo.Currency c	ON a.OriginalCurrencyCode = c.SCCY COLLATE DATABASE_DEFAULT
        WHERE   pf.lTypeOfMasterPolicyKey <> 1 -- not open market
		
--LloydsPolicyTypeCode

        UPDATE  LKP
        SET     LloydsPolicyTypeCode = MOP.LloydsPolicyTypeCode
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_PMD_MOP MOP ON MOP.sCode = LKP.PolicyTypeCode COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   Branch NOT IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 

        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     LloydsPolicyTypeCode = 'OPRI'
        WHERE   Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder' ,'Lloyds China') 
		
		--logic for binders/lineslips
		
		UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     LloydsPolicyTypeCode = 'BNDR'
        WHERE   agreement_type like 'MASTER%' and agreement_type not like '%lineslip%'
		
		UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     LloydsPolicyTypeCode = 'LNSL'
        WHERE   agreement_type like '%lineslip%'
		
		UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     LloydsPolicyTypeCode = 'OPDR'
        WHERE   agreement_type = 'MASTER - CONSORTIUM'
		
		UPDATE a
		set 
		LloydsPolicyTypeCode = b.LloydsPolicyTypeCode
		--,umr=b.umr
		from 
		EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX a
		inner join EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX b
		on a.master_policy=b.policynumber
		WHERE   
		a.agreement_type like '%DECLARATION%'      
											
		--pmd single risk flag for binders
		update edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX set singleriskflag='N' where LloydsPolicyTypeCode in ('BNDR','LNSL')	
		update edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX set singleriskflag='Y' where agreement_type like '%DECLARATION%'	

		/*********************
		UPDATE deductionPct
		**********************/
		IF OBJECT_ID('tempdb.dbo.#vepi') IS NOT NULL
		BEGIN
			DROP TABLE #vepi;
		END; 
		
		SELECT DISTINCT ps.sSectionReference ,
			ps.dMasterEPI,
			c.SCCY ,
			vmen.dMasterEPINet
		INTO #vepi
		FROM SRC_LLOYDS_DB.dbo.PolicySection ps
			INNER JOIN SRC_LLOYDS_DB.dbo.vMasterEPINet vmen
				ON vmen.lKey = ps.lPolicySectionKey 
			INNER JOIN SRC_LLOYDS_DB.dbo.Currency c
				ON ps.lPolicySectionCurrencyKey = c.LCURRENCYKEY
		WHERE ps.dMasterEPI IS NOT NULL
		
		UPDATE llo
			SET 
      --SELECT
      DeductionPct = CASE 		
								WHEN (llo.agreement_type NOT LIKE 'MASTER%' OR llo.agreement_type IS NULL) AND llo.Written_Premium_Original <> 0
									THEN (llo.Written_Premium_Original - llo.Written_Premium_Net_Original) / llo.Written_Premium_Original	
								WHEN (llo.master_epi_orig_100 IS NOT NULL OR llo.master_epi_orig_100 <> 0) AND llo.agreement_type LIKE 'MASTER%'
									--THEN (((( COALESCE(pc.DeductionPC,0)/100) * llo.master_epi_orig_100) + COALESCE(pc.FixedDeduction,0)) / llo.master_epi_orig_100) * 100
									--THEN ((llo.master_epi_orig_100 - vepi.dMasterEPINet)/llo.master_epi_orig_100) * 100
									THEN (COALESCE((llo.master_epi_orig_100 - vepi.dMasterEPINet) / NULLIF(llo.master_epi_orig_100,0), 0) * 100)
								ELSE 0
							END
		FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX llo
			INNER JOIN AW_SRC.openbox_insight.Policy p
				ON llo.PolicyNumber = p.sPolicyReference COLLATE DATABASE_DEFAULT
			LEFT JOIN
			(
        SELECT sSectionReference , dMasterEPI, SCCY , dMasterEPINet
        , ROW_NUMBER() OVER ( PARTITION BY sSectionReference, SCCY, dMasterEPI ORDER BY dMasterEPINet ASC ) AS RowNum
        FROM #vepi
			)vepi
				ON llo.SectionReference = vepi.sSectionReference COLLATE DATABASE_DEFAULT
				AND llo.OriginalCurrencyCode = vepi.SCCY COLLATE DATABASE_DEFAULT
				AND llo.master_epi_orig_100 = vepi.dMasterEPI 
		WHERE 1 = 1
		--AND llo.SectionReference = 'P00025N10AA'
    AND (vepi.RowNum IS NULL OR vepi.RowNum = 1)
		

		--pc add broker group
        UPDATE  a
        SET     BROKERGROUP = b.masterbrokergroup
        FROM    edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX a ,
                EDW_STAGING.dbo.MAP_BROKER_GROUPS b
        WHERE   a.BrokerCode = b.brokercode;
		
		--remove records from the lookup that dont match the monthend date logic
		--use for qtr end 
        DELETE  FROM edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
        WHERE   activedate > @vdt_accounting_date
                OR inceptiondate > @vdt_endaccounting_date
		--use for reg monthend
		--delete from edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX where activedate >@vdt_accounting_date or inceptiondate >@vdt_accounting_date
		
		--pc moved this code down to ensure lcc isnt getting wiped out
        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        SET     lloydscountrycode = SIC.lloyds_country_code
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp 
                INNER JOIN src_lloyds_db.lkp.source_to_iso_country SIC ON SIC.SOURCE_COUNTRY = lkp.RiskLocationCountryName COLLATE database_default
        WHERE   branch IN ( 'Lloyds', 'Miami Lloyds Coverholder','Lloyds China' ) 
                AND businessType = 'Assumed'
				
/******************************************
 UPDATE PolicyRiskLocationCountry. For multiple sections or premiums this would
 be the RiskLocationCountry associated with the maximum premium exposure
 *******************************************/

        UPDATE  LKP
        SET     PolicyRiskLocationCountryName = PLKP.RiskLocationCountryName ,
                PolicyLloydsCountryCode = PLKP.LloydsCountryCode
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN ( SELECT   PolicyNumber ,
                                RiskLocationCountryName ,
                                LloydsCountryCode
                       FROM     ( SELECT    PolicyNumber ,
                                            RiskLocationCountryName ,
                                            LloydsCountryCode ,
                                            ROW_NUMBER() OVER ( PARTITION BY PolicyNumber ORDER BY Written_Premium_Net_USD DESC ) AS Rownum
                                  FROM      EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
                                ) v
                       WHERE    Rownum = 1
                     ) PLKP ON PLKP.PolicyNumber = LKP.PolicyNumber				
				
	--update direct OB assured domicile
		select P.sPolicyReference collate Latin1_General_CI_AI as policynumber,C.sCountryCode,c.sCountry
		into #country
		from SRC_LLOYDS_DB.dbo.Policy P 
		inner join SRC_LLOYDS_DB.dbo.Policyactivity pa on p.lPolicyKey = pa.lPolicyKey AND p.lActivePolicyActivityKey = PA.lPolicyActivitykey
		inner join SRC_lloyds_db.dbo.ZoneCountry c ON pa.lDomicileOfAssuredKey = c.lCountryKey

		update lkp
		set assuredcountrycode=country.sCountryCode,
		    assuredcountryname=country.sCountry
		from EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX lkp 
		inner join #country country on lkp.policynumber = country.policynumber
		where lkp.BusinessType='Direct'


--Start AR#1258
               
		IF OBJECT_ID('tempdb.dbo.#TypeOfTerrorismArrangement') IS NOT NULL
		BEGIN
			DROP TABLE #TypeOfTerrorismArrangement;
		END; 

        SELECT DISTINCT 
                PS.sSectionReference ,
                ta.lTypeOfTerrorismArrangementKey ,
                eq.lTypeOfExclusionQualifierKey ,
                eq.sTypeOfExclusionQualifier ,
                ta.sTypeOfTerrorismArrangement ,
                ps.BTRIAEXCLUDED
              , ROW_NUMBER() OVER ( PARTITION BY PS.sSectionReference ORDER BY ta.lTypeOfTerrorismArrangementKey ) AS RowNum
        INTO #TypeOfTerrorismArrangement
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON PS.sSectionReference = LKP.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS
                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfTerrorismArrangement ta ON ta.lTypeOfTerrorismArrangementKey = ps.lTerrorismArrangementKey
                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfExclusionQualifier eq ON eq.lTypeOfExclusionQualifierKey = ps.lExclusionQualifierKey

--SELECT  * FROM                 #TypeOfTerrorismArrangement ORDER BY sSectionReference, RowNum

        UPDATE  LKP
        SET     LKP.TypeOfExclusionQualifier = PS.sTypeOfExclusionQualifier ,
                LKP.TypeOfTerrorismArrangement = PS.sTypeOfTerrorismArrangement ,
                LKP.BTRIAEXCLUDED = PS.BTRIAEXCLUDED
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
                JOIN #TypeOfTerrorismArrangement PS ON PS.sSectionReference = LKP.SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS              
        WHERE 1 = 1
        AND PS.RowNum = 1


--End AR#1258
                                                              

/*
(start) code moved from EDW_PREPROD.dbo.usp_lloyds_post_build
*/				
			

		--hardcode the ICP flag for 4 OB policies. These policies were altered to a different YOA and thus had their history moved.
		--this means the ICP flag gets populated with nothing.
		
                UPDATE  edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
                SET     icpflag = 'N'
                WHERE   policynumber IN ( 'P01474E11A', 'P01500D11A',
                                          'P01501L11A', 'P01502A11A' );
                UPDATE  edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
                SET     icpflag = 'N'
                WHERE   policynumber IN ( 'P01474E11A', 'P01500D11A',
                                          'P01501L11A', 'P01502A11A' );

/*
(end) code moved from EDW_PREPROD.dbo.usp_lloyds_post_build
*/				

-- START AR#3041
    WITH    poldocs
              AS ( SELECT   ps.sSectionReference
                   FROM     SRC_LLOYDS_DB.dbo.Policy p
                            INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON p.lPolicyKey = pa.lPolicyKey
                                                              AND p.lActivePolicyActivityKey = pa.lPolicyActivityKey
                            INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps ON pa.lPolicyActivityKey = ps.lPolicyActivityKey
                            INNER JOIN SRC_LLOYDS_DB.dbo.PolicyLiability pl ON ps.lPolicySectionKey = pl.lPolicySectionKey
                            INNER JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates eis ON eis.lEntityKey = 614
                                                              AND ps.lPolicySectionKey = eis.lInstanceKey
                            INNER JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers esm ON eis.lEntityStateMemberKey = esm.lEntityStateMemberKey
                                                              AND ( ps.lPolicyKey IN (
                                                              SELECT
                                                              LINSTANCEKEY      -- policy p1 document exists
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ENTITYINSTANCEDOCUMENTS a
                                                              INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfDocument b ON a.lTypeOfDocumentKey = b.lTypeOfDocumentKey
                                                              AND b.sCode = 'P1'
                                                              AND a.LENTITYKEY = 608 )
                                                              OR ps.lPolicyFolderKey IN (
                                                              SELECT
                                                              LINSTANCEKEY -- policy folder p1 document exists
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ENTITYINSTANCEDOCUMENTS a
                                                              INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfDocument b ON a.lTypeOfDocumentKey = b.lTypeOfDocumentKey
                                                              AND b.sCode = 'P1'
                                                              AND a.LENTITYKEY = 607 )
                                                              OR ps.lPolicySectionKey IN (
                                                              SELECT
                                                              LINSTANCEKEY       -- policy section p1 document exists
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ENTITYINSTANCEDOCUMENTS a
                                                              INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfDocument b ON a.lTypeOfDocumentKey = b.lTypeOfDocumentKey
                                                              AND b.sCode = 'P1'
                                                              AND a.LENTITYKEY = 614 )
                                                              )
                 ),
            alldocs
              AS ( SELECT   ps.sSectionReference
                   FROM     SRC_LLOYDS_DB.dbo.Policy p
                            INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON p.lPolicyKey = pa.lPolicyKey
                                                              AND p.lActivePolicyActivityKey = pa.lPolicyActivityKey
                            INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps ON pa.lPolicyActivityKey = ps.lPolicyActivityKey
                            INNER JOIN SRC_LLOYDS_DB.dbo.PolicyLiability pl ON ps.lPolicySectionKey = pl.lPolicySectionKey
                            INNER JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates eis ON eis.lEntityKey = 614
                                                              AND ps.lPolicySectionKey = eis.lInstanceKey
                            INNER JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers esm ON eis.lEntityStateMemberKey = esm.lEntityStateMemberKey
                                                              AND ( ps.lPolicyKey IN (
                                                              SELECT
                                                              LINSTANCEKEY      -- policy document exists
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ENTITYINSTANCEDOCUMENTS a
                                                              WHERE
                                                              a.LENTITYKEY = 608 )
                                                              OR ps.lPolicyFolderKey IN (
                                                              SELECT
                                                              LINSTANCEKEY -- policy folder document exists
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ENTITYINSTANCEDOCUMENTS a
                                                              WHERE
                                                              a.LENTITYKEY = 607 )
                                                              OR ps.lPolicySectionKey IN (
                                                              SELECT
                                                              LINSTANCEKEY       -- policy section document exists
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ENTITYINSTANCEDOCUMENTS a
                                                              WHERE
                                                              a.LENTITYKEY = 614 )
                                                              )
                 )
        UPDATE  ob
        SET     PolicyDocumentsAttached = CASE WHEN pd.sSectionReference IS NULL
                                               THEN 'N'
                                               ELSE 'Y'
                                          END ,
                DocumentsAttached = CASE WHEN ad.sSectionReference IS NULL
                                         THEN 'N'
                                         ELSE 'Y'
                                    END
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX ob
                LEFT OUTER JOIN poldocs pd ON pd.sSectionReference = ob.SectionReference COLLATE DATABASE_DEFAULT
                LEFT OUTER JOIN alldocs ad ON ad.sSectionReference = ob.SectionReference COLLATE DATABASE_DEFAULT;

-- END AR#3041
                                                              
		-- SD-51
		
		select P.sPolicyReference collate Latin1_General_CI_AI as policynumber,
			   ps.sSectionReference collate Latin1_General_CI_AI as SectionReference,
			   pa.nVersion as endorsement_version,
			   u1.sName as checkedby,
			   u3.sName as completedby,
			   pa.dtChecked as datechecked,
			   u2.sContactReference as referredto,
			   ps.dtReferred as datereferred
		into #polinfo
		from SRC_LLOYDS_DB.dbo.Policy p 
		inner join SRC_LLOYDS_DB.dbo.policyactivity pa on p.lpolicykey =pa.lPolicyKey and pa.lPolicyActivityKey =p.lActivePolicyActivityKey 
		inner join SRC_LLOYDS_DB.dbo.policysection ps on ps.lPolicyActivityKey = pa.lPolicyActivityKey
		left join SRC_LLOYDS_DB.dbo.vSECURITYUSERS u1 on ps.lCheckedByUserKey =u1.lSecurityUserKey
		left join SRC_LLOYDS_DB.dbo.vSECURITYUSERS u3 on ps.lCompletedByUserKey =u3.lSecurityUserKey
		left join SRC_LLOYDS_DB.dbo.contact u2 on ps.lReferredToKey =u2.lContactKey

		UPDATE llo
		SET endorsement_version = polinfo.endorsement_version,
		checkedby = polinfo.checkedby,
		completedby = polinfo.completedby,
		datechecked = polinfo.datechecked,
		referredto = polinfo.referredto,
		datereferred = polinfo.datereferred
		from EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX llo
		INNER JOIN #polinfo polinfo ON llo.PolicyNumber = polinfo.PolicyNumber
		AND llo.SectionReference = polinfo.SectionReference

		-- SD-48
			UPDATE EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
			SET Brokerage_Original = 0
				, Brokerage_Original_100Percent = 0
				, Brokerage_Original_Reporting = 0
				, Brokerage_Original_Signed = 0
				, Brokerage_USD = 0
				, Brokerage_USD_100Percent = 0
				, Brokerage_USD_Reporting = 0
				, Brokerage_USD_Signed = 0
				, Ceding_Commission_Original = 0
				, Ceding_Commission_Original_100Percent = 0
				, Ceding_Commission_Original_Reporting = 0
				, Ceding_Commission_Original_Signed = 0
				, Ceding_Commission_USD = 0
				, Ceding_Commission_USD_100Percent = 0
				, Ceding_Commission_USD_Reporting = 0
				, Ceding_Commission_USD_Signed = 0
				, Commission_Original = 0
				, Commission_Original_100Percent = 0
				, Commission_Original_Reporting = 0
				, Commission_Original_Signed = 0
				, Commission_USD = 0
				, Commission_USD_100Percent = 0
				, Commission_USD_Reporting = 0
				, Commission_USD_Signed = 0
				, Engineering_Fees_Original = 0
				, Engineering_Fees_Original_100Percent = 0
				, Engineering_Fees_Original_Reporting = 0
				, Engineering_Fees_Original_Signed = 0
				, Engineering_Fees_USD = 0
				, Engineering_Fees_USD_100Percent = 0
				, Engineering_Fees_USD_Reporting = 0
				, Engineering_Fees_USD_Signed = 0
				, Gross_Brokerage_Original = 0
				, Gross_Brokerage_Original_100Percent = 0
				, Gross_Brokerage_Original_Reporting = 0
				, Gross_Brokerage_Original_Signed = 0
				, Gross_Brokerage_USD = 0
				, Gross_Brokerage_USD_100Percent = 0
				, Gross_Brokerage_USD_Reporting = 0
				, Gross_Brokerage_USD_Signed = 0
				, master_epi_orig_100 = 0
				, Miscellaneous_Expenses_Original = 0
				, Miscellaneous_Expenses_Original_100Percent = 0
				, Miscellaneous_Expenses_Original_Reporting = 0
				, Miscellaneous_Expenses_Original_Signed = 0
				, Miscellaneous_Expenses_USD = 0
				, Miscellaneous_Expenses_USD_100Percent = 0
				, Miscellaneous_Expenses_USD_Reporting = 0
				, Miscellaneous_Expenses_USD_Signed = 0
				, Net_Brokerage_Original = 0
				, Net_Brokerage_Original_100Percent = 0
				, Net_Brokerage_Original_Reporting = 0
				, Net_Brokerage_Original_Signed = 0
				, Net_Brokerage_USD = 0
				, Net_Brokerage_USD_100Percent = 0
				, Net_Brokerage_USD_Reporting = 0
				, Net_Brokerage_USD_Signed = 0				
				, PolicyExcessOrig = 0
				, PolicyExcessUSD = 0
				, PolicyExposureOrig = 0
				, PolicyExposureOrig_Reporting = 0
				, PolicyExposureOrig_Signed = 0
				, PolicyExposureUSD = 0
				, PolicyExposureUSD_Reporting = 0
				, PolicyExposureUSD_Signed = 0
				, PolicyLimitOrig = 0
				, PolicyLimitUSD = 0
				, Survey_Fees_Original = 0
				, Survey_Fees_Original_100Percent = 0
				, Survey_Fees_Original_Reporting = 0
				, Survey_Fees_Original_Signed = 0
				, Survey_Fees_USD = 0
				, Survey_Fees_USD_100Percent = 0
				, Survey_Fees_USD_Reporting = 0
				, Survey_Fees_USD_Signed = 0
				, Tax_Original = 0
				, Tax_Original_100Percent = 0
				, Tax_Original_Reporting = 0
				, Tax_Original_Signed = 0
				, Tax_USD = 0
				, Tax_USD_100Percent = 0
				, Tax_USD_Reporting = 0
				, Tax_USD_Signed = 0
				, TIVOrig = 0
				, TIVUSD = 0
				, Written_Premium_Net_Original = 0
				, Written_Premium_Net_Original_100Percent = 0
				, Written_Premium_Net_Original_Reporting = 0
				, Written_Premium_Net_Original_Signed = 0
				, Written_Premium_Net_USD = 0
				, Written_Premium_Net_USD_100Percent = 0
				, Written_Premium_Net_USD_Reporting = 0
				, Written_Premium_Net_USD_Signed = 0
				, Written_Premium_Original = 0
				, Written_Premium_Original_100Percent = 0
				, Written_Premium_Original_Reporting = 0
				, Written_Premium_Original_Signed = 0
				, Written_Premium_USD = 0
				, Written_Premium_USD_100Percent = 0
				, Written_Premium_USD_Reporting = 0
				, Written_Premium_USD_Signed = 0
			FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
			WHERE PolicyStatus IN ('Submission Data Entry', 'NTU')
		
			
-- *****************
-- ClientClassificationTypeDescription
-- *****************
        UPDATE  LKP
        SET     ClientClassificationTypeDescription = CCT.ClientClassificationTypeDescription
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
        JOIN EDW_PREPROD.[dbo].[LOOKUP_CLIENT_CLASSIFICATION_TYPE] CCT
        ON LKP.PolicyNumber = CCT.PolicyNumber

-- *****************
-- TypeOfElectronicPlacementMethodDescription
-- *****************
        UPDATE  LKP
        SET     TypeOfElectronicPlacementMethodDescription = TEPM.TypeOfElectronicPlacementMethodDescription
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX LKP
        JOIN EDW_PREPROD.[dbo].[LOOKUP_TYPE_OF_ELECTRONIC_PLACEMENT_METHOD] TEPM
        ON LKP.PolicyNumber = TEPM.PolicyNumber

-- SnGaikwad Start
-- **********************************************************************
-- Below block is used to update table [Insight].[edw].[tbl_ep_gp_llyds]
-- **********************************************************************
        UPDATE          i
        SET             ProductGroup = ISNULL(llo.ProductGroup, i.ProductGroup)
	                , DistributionChannel = ISNULL(llo.DistributionChannel, i.DistributionChannel)
	                , Department = ISNULL(llo.Department, i.Department)
	                , T2Code = ISNULL(llo.T2Code, i.T2Code)
	                , T9Code = ISNULL(llo.T9Code, i.T9Code)
	                , RiskLocationCountry = ISNULL(llo.RiskLocationCountryName, i.RiskLocationCountry)
	                , AssuredCompany = ISNULL(llo.AssuredCompany, i.AssuredCompany ) 
	                , Branch = ISNULL(llo.Branch, i.Branch )
                        , ActiveDate = ISNULL(i.ActiveDate, llo.ActiveDate)
        FROM            [Insight].[edw].[tbl_ep_gp_llyds] i
        INNER JOIN      EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX llo
        ON              i.PolicyNumber = llo.PolicyNumber COLLATE DATABASE_DEFAULT    
        AND             i.OriginalCurrencyCode = llo.OriginalCurrencyCode COLLATE DATABASE_DEFAULT
        WHERE           i.accountingperiod = (SELECT MAX(accountingperiod) FROM [Insight].[edw].[tbl_ep_gp_llyds])
-- SnGaikwad End

		/*Gather info for etl_controller*/

        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)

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
                ROLLBACK TRANSACTION;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading LOOKUP_LLOYDS_OPENBOX between '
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

        SET @v_user_message = ERROR_MESSAGE();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

