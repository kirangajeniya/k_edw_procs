-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_staging_lookup_lloyds_genius_update


CREATE PROCEDURE [SSIS].[usp_llyds_staging_lookup_lloyds_genius_update] 
AS 

    SET NOCOUNT ON
	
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

        BEGIN TRANSACTION 
		
			
        UPDATE  OB
        SET     Written_Premium_USD_100Percent = Written_Premium_USD * 100
                / LKP.written_line_percent ,
                Written_Premium_Original_100Percent = Written_Premium_Original
                * 100 / LKP.written_line_percent ,
                Written_Premium_Net_USD_100Percent = Written_Premium_Net_USD
                * 100 / LKP.written_line_percent ,
                Written_Premium_Net_Original_100Percent = Written_Premium_Net_Original
                * 100 / LKP.written_line_percent ,
                Ceding_Commission_USD_100Percent = Ceding_Commission_USD * 100
                / LKP.written_line_percent ,
                Ceding_Commission_Original_100Percent = Ceding_Commission_Original
                * 100 / LKP.written_line_percent ,
                Gross_Brokerage_USD_100Percent = Gross_Brokerage_USD * 100
                / LKP.written_line_percent ,
                Gross_Brokerage_Original_100Percent = Gross_Brokerage_Original
                * 100 / LKP.written_line_percent ,
                Miscellaneous_Expenses_USD_100Percent = Miscellaneous_Expenses_USD
                * 100 / LKP.written_line_percent ,
                Miscellaneous_Expenses_Original_100Percent = Miscellaneous_Expenses_Original
                * 100 / LKP.written_line_percent ,
                Net_Brokerage_USD_100Percent = Net_Brokerage_USD * 100
                / LKP.written_line_percent ,
                Net_Brokerage_Original_100Percent = Net_Brokerage_Original
                * 100 / LKP.written_line_percent ,
                Survey_Fees_USD_100Percent = Survey_Fees_USD * 100
                / LKP.written_line_percent ,
                Survey_Fees_Original_100Percent = Survey_Fees_Original * 100
                / LKP.written_line_percent ,
                Tax_USD_100Percent = Tax_USD * 100 / LKP.written_line_percent ,
                Tax_Original_100Percent = Tax_Original * 100
                / LKP.written_line_percent ,
                Engineering_Fees_USD_100Percent = Engineering_Fees_USD * 100
                / LKP.written_line_percent ,
                Engineering_Fees_Original_100Percent = Engineering_Fees_Original
                * 100 / LKP.written_line_percent ,
                Brokerage_USD_100Percent = Brokerage_USD * 100
                / LKP.written_line_percent ,
                Brokerage_Original_100Percent = Brokerage_Original * 100
                / LKP.written_line_percent ,
                Commission_USD_100Percent = Commission_USD * 100
                / LKP.written_line_percent ,
                Commission_Original_100Percent = Commission_Original * 100
                / LKP.written_line_percent ,
                WrittenLinePercent = written_line_percent ,
                EstimatedLinePercent = written_line_percent ,
                SignedLinePercent = written_line_percent ,
                SignedLinePercentReporting = written_line_percent ,
                ActualSignedLinePercent = written_line_percent
        FROM    edw_staging.dbo.tbl_staging_lookup_lloyds_genius OB --genius staging
                JOIN SRC_LLOYDS_DB.lkp.tbl_lookup_genius_limits LKP ---genius limits
                ON LKP.policy_section_detail_code = OB.PolicySectionDetailCode COLLATE SQL_Latin1_General_CP1_CI_AS--join on section detail code


				 /**********************************
				 UPDATE all Reporting measures
				 ***********************************/

				
				 
        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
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
        WHERE   SignedLinePercent = 0---exclude recods for which no signings have been received


				

				/***********************
				UPDATE ReportingROE
				***********************/


        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
        SET     ReportingROE = CASE Written_Premium_USD_Reporting
                                 WHEN 0 THEN 0
                                 ELSE Written_Premium_Original_Reporting
                                      / Written_Premium_USD_Reporting
                               END ,---reporting roe based on written original and usd amounts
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
                                                         FROM SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE
                                                         WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND lkp.YOA = YOA
                                                       ) * ReportingROE
                                                  ELSE CURR.PMD_EXCHANGE_RATE
                                             END
                                   END
        FROM    edw_staging.dbo.tbl_staging_lookup_lloyds_genius LKP ---genius staging
                LEFT JOIN SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE CURR ---pmd currency lookup
                ON LKP.OriginalCurrencyCode = CURR.CURRENCY_CODE_FROM---join on currency code
                AND lkp.YOA = CURR.YOA---year of account

				/************************************
				UPDATE Premiums
				************************************/

        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
        SET     Written_Premium_Return_Reporting = COALESCE(Written_Premium_Original_Reporting
                 / NULLIF(ReturnPremiumROE,0), 0) ,
                Written_Premium_Net_Return_Reporting = COALESCE(Written_Premium_Net_Original_Reporting
                 / NULLIF(ReturnPremiumROE,0), 0) ,
                Written_Premium_AcquisitionCost_Return_Reporting = COALESCE(( Written_Premium_Original_Reporting - Written_Premium_Net_Original_Reporting )
                 / NULLIF(ReturnPremiumROE,0), 0) ,
                Written_Premium_Return_Reporting_100Percent = COALESCE((Written_Premium_Original_Reporting * 100)
                 / NULLIF((ReturnPremiumROE  * SignedLinePercentReporting),0), 0) ,
                Written_Premium_Net_Return_Reporting_100Percent = COALESCE((Written_Premium_Net_Original_Reporting * 100)
                 / NULLIF((ReturnPremiumROE  * SignedLinePercentReporting),0), 0)
        WHERE   Written_Premium_Original_Reporting <> 0---exclude 0 written premium in original currency


				/**************************************
				UPDATE Written_Premium_Net_CNV_Reporting
				**************************************/

        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
        SET     Written_Premium_Net_CNV_Reporting = CASE ReturnPremiumCCY
                                                      WHEN 'USD'
                                                      THEN Written_Premium_Net_Return_Reporting
                                                           / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                              FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE
                                                              WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND tbl_staging_lookup_lloyds_genius.YOA = YOA
                                                             )
                                                      ELSE Written_Premium_Net_Return_Reporting
                                                    END ,
                Written_Premium_CNV_Reporting = CASE ReturnPremiumCCY
                                                  WHEN 'USD'
                                                  THEN Written_Premium_Return_Reporting
                                                       / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                           FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE
                                                           WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND tbl_staging_lookup_lloyds_genius.YOA = YOA
                                                         )
                                                  ELSE Written_Premium_Return_Reporting
                                                END ,
                Written_Premium_CNV_Reporting_100Percent = CASE ReturnPremiumCCY
                                                             WHEN 'USD'
                                                             THEN Written_Premium_Return_Reporting_100Percent
                                                              / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                              FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE
                                                              WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND tbl_staging_lookup_lloyds_genius.YOA = YOA
                                                              )
                                                             ELSE Written_Premium_Return_Reporting_100Percent
                                                           END


				/********************************
				ReturnSettlementROE
				********************************/

        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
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
        FROM    edw_staging.dbo.tbl_staging_lookup_lloyds_genius LKP
                LEFT JOIN SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE CURR ON LKP.SettlementCurrency=CURR.CURRENCY_CODE_FROM---join on currency code
                                                              AND LKP.YOA = CURR.YOA---year of account


        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
        SET     ReturnSettlementROE = CASE ReturnSettlementCCY
                                        WHEN 'USD'
                                        THEN ReturnSettlementROE
                                             * ( SELECT PMD_EXCHANGE_RATE
                                                 FROM   SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE
                                                 WHERE  CURRENCY_CODE_FROM = 'USD'
                                                        AND tbl_staging_lookup_lloyds_genius.YOA = YOA
                                               )
                                        ELSE ReturnSettlementROE
                                             / ( SELECT PMD_EXCHANGE_RATE
                                                 FROM   SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE
                                                 WHERE  CURRENCY_CODE_FROM = 'USD'
                                                        AND tbl_staging_lookup_lloyds_genius.YOA = YOA
                                               )
                                      END
        WHERE   ReturnSettlementCCY <> ReturnPremiumCcy---return settlement currency <> return premium currency

				/*************************
				UPDATE Settlement Measures
				*************************/
        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
        SET     SettlementExchangeDifference_Return_Reporting = SettlementExchangeDifference
                / ReturnSettlementROE
        WHERE   SettlementExchangeDifference <> 0--settlement exchange difference is not 0

        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
        SET     SettlementExchangeDifference_CNV_Reporting = CASE ReturnPremiumCCY
                                                              WHEN 'USD'
                                                              THEN SettlementExchangeDifference_Return_Reporting
                                                              / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                              FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE
                                                              WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND tbl_staging_lookup_lloyds_genius.YOA = YOA
                                                              )
                                                              ELSE SettlementExchangeDifference_Return_Reporting
                                                             END
        WHERE   SettlementExchangeDifference <> 0--settlement exchange difference is not 0
				
				/*****************************
				UPDATE from Lookup
				*****************************/
        UPDATE  LKP
        SET     LloydsPolicyTypeCode = MOP.LloydsPolicyTypeCode
        FROM    edw_staging.dbo.tbl_staging_lookup_lloyds_genius LKP --staging
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_PMD_MOP MOP --pmd method of placement
                ON MOP.sCode = LKP.PolicyTypeCode COLLATE SQL_Latin1_General_CP1_CI_AS---policy type code
        WHERE   Branch <> 'Lloyds'---exclude Lloyds branch


				/***************************
				UPDATE .Class of Business
				***************************/

        UPDATE  LKP
        SET     COB = CLASS.ClassName ,
                Class = CLASS.ClassCode ,
                t2code = CLASS.t2code ,
                t9Code = CLASS.t9code
        FROM    edw_staging.dbo.tbl_staging_lookup_lloyds_genius LKP --staging
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS CLASS ---pmd class
                ON LKP.ProductGroupCode COLLATE SQL_Latin1_General_CP1_CI_AS = CLASS.ProductGroupCode--product group
                   AND LKP.DepartmentCode COLLATE SQL_Latin1_General_CP1_CI_AS = CLASS.ProductDepartmentCode--department
        WHERE   BusinessType = 'Direct'--only direct business

				/*********************
				UPDATE deductionPct
				**********************/

        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
        SET     DeductionPct = ( Written_Premium_Original
                                 - Written_Premium_Net_Original ) * 100
                / Written_Premium_Original
        WHERE   Written_Premium_Original <> 0--exclude rows where written premium original = 0


				/***************************************
				policy level premiums for Genius
				****************************************/

        UPDATE  OB
        SET     PolicyPremiumCurrency = OriginalCurrencyCode ,
                PolicyPremiumROE = ReportingROE ,
                Written_Premium_Policy_100Percent = Written_Premium_Original_100Percent ,
                Written_Premium_Net_Policy_100Percent = Written_Premium_Net_Original_100Percent ,
                Written_Premium_Policy = Written_Premium_Original ,
                Written_Premium_Net_Policy = Written_Premium_Net_Original
        FROM    edw_staging.dbo.tbl_staging_lookup_lloyds_genius OB --staging
                JOIN SRC_LLOYDS_DB.lkp.tbl_lookup_genius_limits LKP --genius limits
                ON LKP.policy_section_detail_code = OB.PolicySectionDetailCode COLLATE SQL_Latin1_General_CP1_CI_AS --on section detail code


				/***************************************
				policy level premiums for Genius. Set premium currency 
				to USD by default
				****************************************/

        UPDATE  OB
        SET     PolicyPremiumCurrency = 'USD' ,
                PolicyPremiumROE = 1 ,
                Written_Premium_Policy_100Percent = Written_Premium_USD_100Percent ,
                Written_Premium_Net_Policy_100Percent = Written_Premium_Net_USD_100Percent ,
                Written_Premium_Policy = Written_Premium_USD ,
                Written_Premium_Net_Policy = Written_Premium_Net_USD
        FROM    edw_staging.dbo.tbl_staging_lookup_lloyds_genius OB --staging
                JOIN SRC_LLOYDS_DB.lkp.tbl_lookup_genius_limits LKP --genius limits
                ON LKP.policy_section_detail_code = OB.PolicySectionDetailCode COLLATE SQL_Latin1_General_CP1_CI_AS--on section detail code
        WHERE   EXISTS ---check if the same policy has more than one original currency
							( SELECT    1
                              FROM      edw_staging.dbo.tbl_staging_lookup_lloyds_genius OBINNER
                              WHERE     OBINNER.PolicyNumber = OB.PolicyNumber---join on policy number
                                        AND OBINNER.OriginalCurrencyCode <> OB.OriginalCurrencyCode --exclude same currency code
							)


				/********************************************
				UPDATE Policy Signed AND reporting premiums
				********************************************/

        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
        SET     Written_Premium_Policy_Signed = SignedLinePercent
                * Written_Premium_Policy_100Percent / 100 ,
                Written_Premium_Net_Policy_Signed = SignedLinePercent
                * Written_Premium_Net_Policy_100Percent / 100 ,
                Written_Premium_Policy_Reporting = SignedLinePercentReporting
                * Written_Premium_Policy_100Percent / 100 ,
                Written_Premium_Net_Policy_Reporting = SignedLinePercentReporting
                * Written_Premium_Net_Policy_100Percent / 100


				/*****************************************************
				UPDATE GENIUS Policy limits
				******************************************************/

        UPDATE  OB
        SET     PolicyLimitCurrency = limit_original_currency ,
                PolicyLimitOrig = limit_original ,
                PolicyLimitUSD = limit_usd ,
                PolicyLimitROE = limit_exchange_rate ,
                PolicyExcessOrig = excess_original ,
                PolicyExcessUSD = excess_usd ,
                PolicyExposureOrig = exposure_original ,
                PolicyExposureUSD = exposure_usd ,
                PolicyExposureOrig_Reporting = exposure_original ,
                PolicyExposureUSD_Reporting = exposure_usd ,
                PolicyExposureOrig_Signed = exposure_original ,
                PolicyExposureUSD_Signed = exposure_usd
        FROM    edw_staging.dbo.tbl_staging_lookup_lloyds_genius OB
                JOIN SRC_LLOYDS_DB.lkp.tbl_lookup_genius_limits LKP ON LKP.policy_section_detail_code = OB.PolicySectionDetailCode COLLATE SQL_Latin1_General_CP1_CI_AS; --on section detail code
				
/*********************************
				poulate PML
				**********************************/
				
				with limits as
(SELECT DISTINCT
       MAP_POLICY_DIRECT.PLCY_NBR AS policynumber,
       ATT_PLCY_SECT_DET_DIRECT.PLCY_SECT_DET_CD AS policysectiondetailcode,
       isnull(MAP_POLICY_DIRECT.PMLAmount,0) AS policy_exposure_orig,
       isnull(MAP_POLICY_DIRECT.PMLAmountUSD,0) AS policy_exposure_usd,
       MAP_POLICY_DIRECT.PMLCurrency AS policy_limit_ccy,
       (isnull(MAP_POLICY_DIRECT.PercentTSI,0) /100) * isnull(MAP_POLICY_DIRECT.PMLPercent,0) AS policy_limit_orig,
       (isnull(MAP_POLICY_DIRECT.PercentTSIUSD,0) /100) * isnull(MAP_POLICY_DIRECT.PMLPercent,0) AS policy_limit_usd
  FROM EDW_PREPROD.dbo.vw_MAP_POLICY_DIRECT_EDW MAP_POLICY_DIRECT,
       EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW ATT_PLCY_SECT_DET_DIRECT,
       EDW_PREPROD.dbo.ATT_COV_EDW ATT_PLCY_COV_DIRECT
 WHERE MAP_POLICY_DIRECT.PLCY_SECT_DET = ATT_PLCY_SECT_DET_DIRECT.BE_ID
       AND MAP_POLICY_DIRECT.COV = ATT_PLCY_COV_DIRECT.BE_ID
       AND MAP_POLICY_DIRECT.BRANCH_NAME like '%lloyds%' 
       and isnull(MAP_POLICY_DIRECT.PMLAmount,0) <> 0)

update ob 
set
ob.policyexposureorig_reporting=limits.policy_exposure_orig,
ob.policyexposureorig_signed=limits.policy_exposure_orig,
ob.policyexposureorig=limits.policy_exposure_orig,
ob.policyexposureusd_reporting=limits.policy_exposure_usd,
ob.policyexposureusd_signed=limits.policy_exposure_usd,
ob.policyexposureusd=limits.policy_exposure_usd,
ob.policylimitcurrency=limits.policy_limit_ccy,
ob.policylimitorig=limits.policy_limit_orig,
ob.policylimitusd=limits.policy_limit_usd
from
edw_staging.dbo.tbl_staging_lookup_lloyds_genius ob inner join limits on ob.policynumber=limits.policynumber collate database_default and ob.policysectiondetailcode=limits.policysectiondetailcode collate database_default;
		


				/*********************************
				Predicted exchange rate
				**********************************/

        UPDATE  LKP
        SET     PredictedSettlementCCY = PSC.SettlementCurrencyCode ,
                PredictedSettlementROE = PSC.ExchangeRate
        FROM    edw_staging.dbo.tbl_staging_lookup_lloyds_genius LKP
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_PREDICTED_SETTLEMENT_CURRENCY PSC ON LKP.OriginalCurrencyCode COLLATE SQL_Latin1_General_CP1_CI_AS = PSC.OriginalCurrencyCode--join on original currency code

				/***************************
				Segmental class
				****************************/

        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
        SET     SegmentalClassFlagKey = CASE WHEN PolicyTypeCode IN ( 'CAS',
                                                              'PRO' ) THEN 1
                                             ELSE 2
                                        END ,
                SegmentalClassFlag = CASE WHEN PolicyTypeCode IN ( 'CAS',
                                                              'PRO' )
                                          THEN 'Direct'
                                          ELSE 'Reinsurance'
                                     END

        UPDATE  OB
        SET     SegmentalClass = LKPSC.SegmentalClass
        FROM    edw_staging.dbo.tbl_staging_lookup_lloyds_genius OB
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_SEGMENTAL_CLASS LKPSC ON LKPSC.RiskCode = OB.RiskCode COLLATE SQL_Latin1_General_CP1_CI_AS--on riskcode
                                                              AND LKPSC.SegmentalClassFlagKey = OB.SegmentalClassFlagKey--on segmental class flag key

				/*************************************
				Benchmark loss ratio
				**************************************/

				/*********************************
				COB Loss ratio
				********************************/
        UPDATE  OB
        SET     COBBusinessPlanLossRatioPercent = LCD.BusinessPlanLossRatioPercent
        FROM    edw_staging.dbo.tbl_staging_lookup_lloyds_genius OB
                JOIN SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS_DETAILS LCD ON OB.Class COLLATE SQL_Latin1_General_CP1_CI_AS = LCD.ClassCode--on class code
                                                              AND OB.YOA = LCD.YearofAccount---on year of account

				/***************************************
				UPDATE return columns for Cash policies
				***************************************/

        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
        SET     Written_Premium_Return_Reporting = ( CashNetSettlement
                                                     / ReturnSettlementROE )
                / ( 1 - DeductionPCT / 100 ) ,
                Written_Premium_AcquisitionCost_Return_Reporting = ( CashNetSettlement
                                                              / ReturnSettlementROE )
                * ( DeductionPCT / 100 ) / ( 1 - DeductionPCT / 100 ) ,
                SettlementExchangeDifference_Return_Reporting = Written_Premium_Net_Return_Reporting
                - ( CashNetSettlement / ReturnSettlementROE ) ,
                SettlementExchangeDifference = ( Written_Premium_Net_Return_Reporting
                                                 - ( CashNetSettlement
                                                     / ReturnSettlementROE ) )
                * ReturnSettlementROE
        WHERE   CashNetSettlement <> 0---Cash in settlement currency <> 0


        UPDATE  edw_staging.dbo.tbl_staging_lookup_lloyds_genius
        SET     Written_Premium_CNV_Reporting = CASE ReturnPremiumCCY
                                                  WHEN 'USD'
                                                  THEN Written_Premium_Return_Reporting
                                                       / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                           FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE
                                                           WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND tbl_staging_lookup_lloyds_genius.YOA = YOA
                                                         )
                                                  ELSE Written_Premium_Return_Reporting
                                                END ,
                SettlementExchangeDifference_CNV_Reporting = CASE ReturnPremiumCCY
                                                              WHEN 'USD'
                                                              THEN SettlementExchangeDifference_Return_Reporting
                                                              / ( SELECT
                                                              PMD_EXCHANGE_RATE
                                                              FROM
                                                              SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE
                                                              WHERE
                                                              CURRENCY_CODE_FROM = 'USD'
                                                              AND tbl_staging_lookup_lloyds_genius.YOA = YOA
                                                              )
                                                              ELSE SettlementExchangeDifference_Return_Reporting
                                                             END
        WHERE   CashNetSettlement <> 0;---Cash in settlement currency <> 0

	
				
				
				/***************************************
				UPDATE lloyds info
				***************************************/
				
        WITH    pmdinfo
                  AS ( SELECT   LTRIM(RTRIM(mst.MAPORF)) AS Policy_Reference ,
                                CASE LTRIM(RTRIM(ext.MYCO04))
                                  WHEN '' THEN NULL
                                  ELSE LTRIM(RTRIM(ext.MYCO04))
                                END AS Risk_Exposure_Location ,
                                CASE LTRIM(RTRIM(ext.MYCO05))
                                  WHEN '' THEN NULL
                                  ELSE LTRIM(RTRIM(ext.MYCO05))
                                END AS FIL_4Code_List
                       FROM     SRC_GENIUS_DB.dbo.ZUCODF00_coverage cov
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_master mst ON cov.COMANU = mst.MAMANU
                                                              AND cov.COMASE = mst.MAMASE
                       WHERE    cov.COCTCO = 'LYPM'
                                AND cov.COSDSQ = '001' --we select section 1 only as if they use the copy function in genius to create additional sections then multiple LYPM coverages are created however when the policy level attributes are changed only section 1 is updated
                     ),
                riskcodes
                  AS ( SELECT   *
                       FROM     ( SELECT    LTRIM(RTRIM(mst.MAPORF)) AS Policy_Reference ,
                                            LTRIM(RTRIM(ext.MYCO01)) AS Risk_Code ,
                                            ROW_NUMBER() OVER ( PARTITION BY LTRIM(RTRIM(mst.MAPORF)) ORDER BY ext.MYENU1 DESC, LTRIM(RTRIM(ext.MYCO01)) ASC ) AS rownum --rank the risk codes by split % desc and then risk code alphabetically asc
                                  FROM      SRC_GENIUS_DB.dbo.ZUCODF00_coverage cov
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_master mst ON cov.COMANU = mst.MAMANU
                                                              AND cov.COMASE = mst.MAMASE
                                  WHERE     cov.COCTCO = 'LYRC'
                                            AND cov.COSDSQ = '001'
                                ) a --we select section 1 only as if they use the copy function in genius to create additional sections then multiple LYPM coverages are created however when the policy level attributes are changed only section 1 is updated 
                       WHERE    rownum = 1 --just select the predominant risk code based on the rank logic above
                     ),
                legacydetails
                  AS ( SELECT   LTRIM(RTRIM(mst.MAPORF)) AS Policy_Reference ,
                                CASE LTRIM(RTRIM(ext.MYCO06))
                                  WHEN '' THEN NULL
                                  ELSE LTRIM(RTRIM(ext.MYCO06))
                                END AS Risk_Exposure_Location ,
                                CASE LTRIM(RTRIM(ext.MYCO05))
                                  WHEN '' THEN NULL
                                  ELSE LTRIM(RTRIM(ext.MYCO05))
                                END AS FIL_4Code_List ,
                                MYENU6 AS benchmark_premium ,
                                CASE LTRIM(RTRIM(ext.MYC103))
                                  WHEN '' THEN NULL
                                  ELSE LTRIM(RTRIM(ext.MYC103))
                                END AS Lloyds_Lead ,
                                CASE LTRIM(RTRIM(ext.MYCO04))
                                  WHEN '' THEN NULL
                                  ELSE LTRIM(RTRIM(ext.MYCO04))
                                END AS Risk_Code
                       FROM     SRC_GENIUS_DB.dbo.ZUCODF00_coverage cov
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_master mst ON cov.COMANU = mst.MAMANU
                                                              AND cov.COMASE = mst.MAMASE
                       WHERE    ( mst.MACNCD IN ( 'AWLL', 'AWAL' ) )
                                AND ( ( mst.MAMAPC = 'CASP'
                                        AND cov.COCTCO = 'OCC'
                                      )
                                      OR ( mst.MAMAPC IN ( 'CASH', 'CASG' )
                                           AND cov.COCTCO = 'DATA'
                                         )
                                    )
                                AND cov.COSDSQ = '001'
                     )
            UPDATE  gen
            SET     riskcode = COALESCE(riskcodes.risk_code,
                                        legacydetails.risk_code) ,
                    lloydscountrycode = COALESCE(pmdinfo.risk_exposure_location,
                                                 legacydetails.risk_exposure_location) ,
                    filcode = COALESCE(pmdinfo.FIL_4Code_List,
                                       legacydetails.FIL_4Code_List, 'N/A') ,
                    lloydsleader = COALESCE(legacydetails.lloyds_lead, 'N') ,
                    actualbenchmarklossratiopercent = legacydetails.benchmark_premium
            FROM    edw_staging.dbo.tbl_staging_lookup_lloyds_genius gen
                    LEFT OUTER JOIN pmdinfo ON gen.policynumber = pmdinfo.policy_reference
                    LEFT OUTER JOIN riskcodes ON gen.policynumber = riskcodes.policy_reference
                    LEFT OUTER JOIN legacydetails ON gen.policynumber = legacydetails.policy_reference;

						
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

        SET @v_user_message = 'Error: Loading tbl_staging_lookup_lloyds_genius between '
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



