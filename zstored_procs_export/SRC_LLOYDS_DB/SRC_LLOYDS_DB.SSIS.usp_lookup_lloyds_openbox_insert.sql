-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_lookup_lloyds_openbox_insert


CREATE PROCEDURE SSIS.usp_lookup_lloyds_openbox_insert
AS 

    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 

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
        @v_object_name VARCHAR(50),
		
				
        @vdt_accounting_date DATETIME

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

		SELECT @vdt_accounting_date = Closedate
		FROM [dbo].[tvf_GetReportingPeriodDetails] (GETDATE())
		
		
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX

		INSERT  INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
                ( [BusinessType] ,
                  [PolicyNumber] ,
                  [PolicyStatus] ,
                  [PolicySectionDetailCode] ,
                  [SectionReference] ,
                  [SectionStatus] ,
                  [InceptionDate] ,
                  [ExpiryDate] ,
                  [BrokerCompany] ,
                  [AssuredCompany] ,
                  [ProductGroup] ,
                  [Department] ,
                  [Branch] ,
                  [LloydsLeader1Description] ,
                  [LloydsLeader2Description] ,
                  [PUCCode] ,
                  [PUC] ,
                  [Underwriter] ,
                  [WrittenLinePercent] ,
                  [EstimatedLinePercent] ,
                  [SignedLinePercent] ,
                  [OriginalCurrencyCode] ,
                  [Written_Premium_USD] ,
                  [Written_Premium_Original] ,
                  [Written_Premium_Net_USD] ,
                  [Written_Premium_Net_Original] ,
                  [Ceding_Commission_USD] ,
                  [Ceding_Commission_Original] ,
                  [Gross_Brokerage_USD] ,
                  [Gross_Brokerage_Original] ,
                  [Miscellaneous_Expenses_USD] ,
                  [Miscellaneous_Expenses_Original] ,
                  [Net_Brokerage_USD] ,
                  [Net_Brokerage_Original] ,
                  [Survey_Fees_USD] ,
                  [Survey_Fees_Original] ,
                  [Tax_USD] ,
                  [Tax_Original] ,
                  [Engineering_Fees_USD] ,
                  [Engineering_Fees_Original] ,
                  [Brokerage_USD] ,
                  [Brokerage_Original] ,
                  [Commission_USD] ,
                  [Commission_Original] ,
                  [Written_Premium_USD_100Percent] ,
                  [Written_Premium_Original_100Percent] ,
                  [Written_Premium_Net_USD_100Percent] ,
                  [Written_Premium_Net_Original_100Percent] ,
                  [Ceding_Commission_USD_100Percent] ,
                  [Ceding_Commission_Original_100Percent] ,
                  [Gross_Brokerage_USD_100Percent] ,
                  [Gross_Brokerage_Original_100Percent] ,
                  [Miscellaneous_Expenses_USD_100Percent] ,
                  [Miscellaneous_Expenses_Original_100Percent] ,
                  [Net_Brokerage_USD_100Percent] ,
                  [Net_Brokerage_Original_100Percent] ,
                  [Survey_Fees_USD_100Percent] ,
                  [Survey_Fees_Original_100Percent] ,
                  [Tax_USD_100Percent] ,
                  [Tax_Original_100Percent] ,
                  [Engineering_Fees_USD_100Percent] ,
                  [Engineering_Fees_Original_100Percent] ,
                  [Brokerage_USD_100Percent] ,
                  [Brokerage_Original_100Percent] ,
                  [Commission_USD_100Percent] ,
                  [Commission_Original_100Percent] ,
                  [Written_Premium_USD_Signed] ,
                  [Written_Premium_Original_Signed] ,
                  [Written_Premium_Net_USD_Signed] ,
                  [Written_Premium_Net_Original_Signed] ,
                  [Ceding_Commission_USD_Signed] ,
                  [Ceding_Commission_Original_Signed] ,
                  [Gross_Brokerage_USD_Signed] ,
                  [Gross_Brokerage_Original_Signed] ,
                  [Miscellaneous_Expenses_USD_Signed] ,
                  [Miscellaneous_Expenses_Original_Signed] ,
                  [Net_Brokerage_USD_Signed] ,
                  [Net_Brokerage_Original_Signed] ,
                  [Survey_Fees_USD_Signed] ,
                  [Survey_Fees_Original_Signed] ,
                  [Tax_USD_Signed] ,
                  [Tax_Original_Signed] ,
                  [Engineering_Fees_USD_Signed] ,
                  [Engineering_Fees_Original_Signed] ,
                  [Brokerage_USD_Signed] ,
                  [Brokerage_Original_Signed] ,
                  [Commission_USD_Signed] ,
                  [Commission_Original_Signed] ,
                  [Written_Premium_USD_Reporting] ,
                  [Written_Premium_Original_Reporting] ,
                  [Written_Premium_Net_USD_Reporting] ,
                  [Written_Premium_Net_Original_Reporting] ,
                  [Ceding_Commission_USD_Reporting] ,
                  [Ceding_Commission_Original_Reporting] ,
                  [Gross_Brokerage_USD_Reporting] ,
                  [Gross_Brokerage_Original_Reporting] ,
                  [Miscellaneous_Expenses_USD_Reporting] ,
                  [Miscellaneous_Expenses_Original_Reporting] ,
                  [Net_Brokerage_USD_Reporting] ,
                  [Net_Brokerage_Original_Reporting] ,
                  [Survey_Fees_USD_Reporting] ,
                  [Survey_Fees_Original_Reporting] ,
                  [Tax_USD_Reporting] ,
                  [Tax_Original_Reporting] ,
                  [Engineering_Fees_USD_Reporting] ,
                  [Engineering_Fees_Original_Reporting] ,
                  [Brokerage_USD_Reporting] ,
                  [Brokerage_Original_Reporting] ,
                  [Commission_USD_Reporting] ,
                  [Commission_Original_Reporting] ,
                  [AssuredRegionCode] ,
                  [AssuredRegionName] ,
                  [AssuredCountryCode] ,
                  [AssuredCountryName] ,
                  [AssuredStateCode] ,
                  [AssuredStateName] ,
                  [RiskLocationRegionCode] ,
                  [RiskLocationRegionName] ,
                  [RiskLocationCountryCode] ,
                  [RiskLocationCountryName] ,
                  [RiskLocationStateCode] ,
                  [RiskLocationStateName] ,
                  [LineOfBusinessCode] ,
                  [LineOfBusinessName] ,
                  [PolicyTypeCode] ,
                  [PolicyTypeName] ,
                  [UMR] ,
                  [LloydsPolicyTypeCode] ,
                  [RiskCode] ,
                  [ProductGroupCode] ,
                  [DepartmentCode] ,
                  [COB] ,
                  [LloydsLeader] ,
                  [ReportingROE] ,
                  [LloydsCountryCode] ,
                  [ReturnPremiumCCY] ,
                  [BrokerCode] ,
                  [YOA] ,
                  [Class] ,
                  [SingleRiskFlag] ,
                  [DistributionChannel] ,
                  [SettlementCurrency] ,
                  [SettlementExchangeDifference] ,
                  [FILCode] ,
                  [FILCode2] ,
                  [FILCode4] ,
                  [BenchmarkPrice] ,
                  [SIF_OIF] ,
                  [ReturnPremiumROE] ,
                  [BrokerOrderPct] ,
                  [PolicyPremiumCurrency] ,
                  [PolicyPremiumROE] ,
                  [Written_Premium_Policy_100Percent] ,
                  [Written_Premium_Net_Policy_100Percent] ,
                  [Written_Premium_Policy] ,
                  [Written_Premium_Net_Policy] ,
                  [Written_Premium_Policy_Signed] ,
                  [Written_Premium_Net_Policy_Signed] ,
                  [Written_Premium_Policy_Reporting] ,
                  [Written_Premium_Net_Policy_Reporting] ,
                  [PolicyLimitCurrency] ,
                  [PolicyLimitOrig] ,
                  [PolicyLimitUSD] ,
                  [PolicyLimitROE] ,
                  [PolicyExcessOrig] ,
                  [PolicyExcessUSD] ,
                  [PolicyExposureOrig_Reporting] ,
                  [PolicyExposureUSD_Reporting] ,
                  [ActualSignedLinePercent] ,
                  [COMBINED_RATIO],
				  [binder_master_policy_currency] ,
				  [binder_master_policy_currency_ROE] ,
				  [OnshoreOffshoreFlag] ,
				  renewaltype,
				  reassuredname,
                  [Written_Premium_Return_Reporting] ,
                  [Written_Premium_Net_Return_Reporting] ,
                  [Written_Premium_AcquisitionCost_Return_Reporting] ,
                  [SignedLinePercentReporting] ,
                  [Written_Premium_Return_Reporting_100Percent] ,
                  [Written_Premium_Net_Return_Reporting_100Percent] ,
                  [Written_Premium_Net_CNV_Reporting] ,
                  [Written_Premium_CNV_Reporting] ,
                  [Written_Premium_CNV_Reporting_100Percent] ,
                  [CessionPercentage] ,
                  [ReturnSettlementROE] ,
                  [SettlementExchangeDifference_Return_Reporting] ,
                  [SettlementExchangeDifference_CNV_Reporting] ,
                  [ReturnSettlementCCY] ,
                  [ActiveDate] ,
                  [DeductionPct] ,
                  [AccountingPeriod] ,
                  [PolicyRiskLocationCountryName] ,
                  [PolicyLloydsCountryCode] ,
                  [TIVCCY] ,
                  [TIVROE] ,
                  [TIVOrig] ,
                  [TIVUSD] ,
                  [PredictedSettlementCCY] ,
                  [PredictedSettlementROE] ,
                  [T2Code] ,
                  [T9Code] ,
                  [TrustFundCode] ,
                  [TrustFundName] ,
                  [SettlementROE_Signed] ,
                  [PolicyExposureOrig] ,
                  [PolicyExposureUSD] ,
                  [PolicyExposureOrig_Signed] ,
                  [PolicyExposureUSD_Signed] ,
                  [SegmentalClassFlag] ,
                  [SegmentalClass] ,
                  [SegmentalClassFlagKey] ,
                  [PolicySigningStatus] ,
                  [PremiumWarrantyFlag] ,
                  [PremiumWarrantyCode] ,
                  [PremiumWarrantyDesc] ,
                  [ActualBenchmarkLossRatioPercent] ,
                  [COBBusinessPlanLossRatioPercent] ,
				  [COBBusinessPlanGrossLossRatioPercent] ,
                  [CashNetSettlement] ,
                  [policy_exchange_rate] ,
                  [policy_limit_average_exchange_rate] ,
                  [policy_limit_average_original] ,
                  [policy_excess_average_original] ,
                  [policy_exposure_average_original_signed] ,
                  [policy_exposure_average_original_written] ,
                  [policy_exposure_average_original_reporting] ,
                  [ICPFlag] ,
                  [fac_percent] ,
                  [treaty_percent] ,
                  [fac_commission_percent] ,
                  [brokerage_percent] ,
                  [Written_Premium_AcquisitionCost_Return_CNV_Reporting] ,
                  [solvency_II_class_desc] ,
                  TypeOfExclusionQualifier ,  -- AR#1258
	                TypeOfTerrorismArrangement ,  -- AR#1258
	                BTRIAEXCLUDED , -- AR#1258
					CoverholderPIN
					
                )
                SELECT  t1.* ,
                        CONVERT(MONEY, 0) AS Written_Premium_Return_Reporting ,
                        CONVERT(MONEY, 0) AS Written_Premium_Net_Return_Reporting ,
                        CONVERT(MONEY, 0) AS Written_Premium_AcquisitionCost_Return_Reporting ,
                        CONVERT(DECIMAL(18, 7), 0) AS SignedLinePercentReporting ,
                        CONVERT(MONEY, 0) AS Written_Premium_Return_Reporting_100Percent ,
                        CONVERT(MONEY, 0) AS Written_Premium_Net_Return_Reporting_100Percent ,
                        CONVERT(MONEY, 0) AS Written_Premium_Net_CNV_Reporting ,
                        CONVERT(MONEY, 0) AS Written_Premium_CNV_Reporting ,
                        CONVERT(MONEY, 0) AS Written_Premium_CNV_Reporting_100Percent ,
                        CONVERT(DECIMAL(8, 2), 0) AS CessionPercentage ,
                        CONVERT(DECIMAL(18, 7), 0) AS ReturnSettlementROE ,
                        CONVERT(MONEY, 0) AS SettlementExchangeDifference_Return_Reporting ,
                        CONVERT(MONEY, 0) AS SettlementExchangeDifference_CNV_Reporting ,
                        CONVERT(VARCHAR(10), NULL) AS ReturnSettlementCCY ,
                        CONVERT(DATETIME, NULL) AS ActiveDate ,
                        CONVERT(NUMERIC(18, 7), 0) AS DeductionPct ,
                        CONVERT(VARCHAR(10), NULL) AS AccountingPeriod ,
                        CONVERT(VARCHAR(200), NULL) AS PolicyRiskLocationCountryName ,
                        CONVERT(VARCHAR(10), NULL) AS PolicyLloydsCountryCode ,
                        CONVERT(VARCHAR(10), NULL) AS TIVCCY ,
                        CONVERT(DECIMAL(18, 7), 0) AS TIVROE ,
                        CONVERT(DECIMAL(20, 2), 0) AS TIVOrig ,
                        CONVERT(DECIMAL(20, 2), 0) AS TIVUSD ,
                        CONVERT(VARCHAR(10), NULL) AS PredictedSettlementCCY ,
                        CONVERT(DECIMAL(18, 7), 0) AS PredictedSettlementROE ,
                        CONVERT(VARCHAR(10), NULL) AS T2Code ,
                        CONVERT(VARCHAR(10), NULL) AS T9Code ,
                        CONVERT(VARCHAR(10), NULL) AS TrustFundCode ,
                        CONVERT(VARCHAR(10), NULL) AS TrustFundName ,
                        CONVERT(DECIMAL(18, 7), NULL) AS SettlementROE_Signed ,
                        CONVERT(DECIMAL(20, 2), NULL) AS PolicyExposureOrig ,
                        CONVERT(DECIMAL(20, 2), NULL) AS PolicyExposureUSD ,
                        CONVERT(DECIMAL(20, 2), NULL) AS PolicyExposureOrig_Signed ,
                        CONVERT(DECIMAL(20, 2), NULL) AS PolicyExposureUSD_Signed ,
                        CONVERT(VARCHAR(50), NULL) AS SegmentalClassFlag ,
                        CONVERT(VARCHAR(250), NULL) AS SegmentalClass ,
                        CONVERT(INT, NULL) AS SegmentalClassFlagKey ,
                        CONVERT(VARCHAR(20), NULL) AS PolicySigningStatus ,
                        CONVERT(CHAR(1), 'N') AS PremiumWarrantyFlag ,
                        CONVERT(VARCHAR(10), NULL) AS PremiumWarrantyCode ,
                        CONVERT(VARCHAR(50), NULL) AS PremiumWarrantyDesc ,
                        CONVERT(NUMERIC(18, 2), NULL) AS ActualBenchmarkLossRatioPercent ,
                        CONVERT(NUMERIC(18, 2), NULL) AS COBBusinessPlanLossRatioPercent ,
						CONVERT(NUMERIC(18, 2), NULL) AS COBBusinessPlanGrossLossRatioPercent ,
                        CONVERT(MONEY, 0) AS CashNetSettlement ,
                        CONVERT(DECIMAL(18, 7), 0) AS policy_exchange_rate ,
                        CONVERT(DECIMAL(18, 7), 0) AS policy_limit_average_exchange_rate ,
                        CONVERT(DECIMAL(20, 2), NULL) AS policy_limit_average_original ,
                        CONVERT(DECIMAL(20, 2), NULL) AS policy_excess_average_original ,
                        CONVERT(DECIMAL(20, 2), NULL) AS policy_exposure_average_original_signed ,
                        CONVERT(DECIMAL(20, 2), NULL) AS policy_exposure_average_original_written ,
                        CONVERT(DECIMAL(20, 2), NULL) AS policy_exposure_average_original_reporting ,
                        CONVERT(VARCHAR(50), 'Uncoded') AS ICPFlag ,
                        CONVERT(DECIMAL(20, 2), 0) AS fac_percent ,
                        CONVERT(DECIMAL(20, 2), 0) AS treaty_percent ,
                        CONVERT(DECIMAL(20, 2), 0) AS fac_commission_percent ,
                        CONVERT(DECIMAL(20, 2), 0) AS brokerage_percent ,
                        CONVERT(MONEY, 0) AS Written_Premium_AcquisitionCost_Return_CNV_Reporting ,
                        CAST(NULL AS VARCHAR(200)) AS solvency_II_class_desc ,
                        CONVERT(VARCHAR(50), NULL) AS TypeOfExclusionQualifier ,  -- AR#1258
	                      CONVERT(VARCHAR(100), NULL) AS TypeOfTerrorismArrangement ,  -- AR#1258
	                      CONVERT(SMALLINT, NULL) AS BTRIAEXCLUDED,  -- AR#1258
						  CONVERT(VARCHAR(9), NULL) AS CoverholderPIN
                FROM    ( SELECT    'Assumed' AS BusinessType ,
                                    CASE WHEN mc.CONTRACT_REFERENCE = ''
                                         THEN mc.CONTRACT_nbr
                                         ELSE mc.CONTRACT_REFERENCE
                                    END AS PolicyNumber ,
                                    mc.CNTRCT_STATUS_NAME AS PolicyStatus ,
                                    sec.CNTRCT_SEC_NBR AS PolicySectionDetailCode ,
                                    mc.SECTION_REFERENCE AS SectionReference ,
                                    mc.SECTION_STATUS AS SectionStatus ,
                                    mc.INCEPT_DT AS InceptionDate ,
                                    mc.EXP_DT AS ExpiryDate ,
                                    mc.BRKR_COMPANY_NAME AS BrokerCompany ,
                                    mc.CEDNG_COMPANY_NAME AS AssuredCompany ,
                                    mc.DIV_NAME AS ProductGroup ,
                                    mc.DEPT_NAME AS Department ,
                                    mc.RPT_OFF_NAME AS Branch , 
--case  when patindex('%:%', mc.AWAC_LEAD) > 0 then left(mc.AWAC_LEAD, patindex('%:%', mc.AWAC_LEAD) - 1) else NULL end  AS LloydsLeader1Code, 
                                    CASE WHEN PATINDEX('%:%', mc.AWAC_LEAD) > 0
                                         THEN SUBSTRING(mc.AWAC_LEAD,
                                                        PATINDEX('%:%',
                                                              mc.AWAC_LEAD)
                                                        + 2,
                                                        ( LEN(mc.AWAC_LEAD)
                                                          - PATINDEX('%:%',
                                                              mc.AWAC_LEAD) )
                                                        + 2)
                                         ELSE NULL
                                    END AS LloydsLeader1Description , 
--case  when patindex('%:%', mc.AWAC_LND_REFR) > 0 then left(mc.AWAC_LND_REFR, patindex('%:%', mc.AWAC_LND_REFR) - 1) else NULL end  AS LloydsLeader2Code, 
                                    CASE WHEN PATINDEX('%:%', mc.AWAC_LND_REFR) > 0
                                         THEN SUBSTRING(mc.AWAC_LND_REFR,
                                                        PATINDEX('%:%',
                                                              mc.AWAC_LND_REFR)
                                                        + 2,
                                                        ( LEN(mc.AWAC_LND_REFR)
                                                          - PATINDEX('%:%',
                                                              mc.AWAC_LND_REFR) )
                                                        + 2)
                                         ELSE NULL
                                    END AS LloydsLeader2Description ,
                                    mc.PSAC_NBR AS PUCCode ,
                                    mc.LIRMA_BUS AS PUC ,
                                    mc.CUR_UW_NAME AS Underwriter ,
                                    MAX(rs.WRTN_LN_PCT) AS WrittenLinePercent ,
                                    MAX(rs.EST_LN_PCT) AS EstimatedLinePercent ,
                                    MAX(rs.SGN_LN_PCT) AS SignedLinePercent ,
                                    origcurr.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT AS OriginalCurrencyCode , 


---Estimates
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.AWAC_EST_PREM_USD
                                             ELSE 0
                                        END) AS Written_Premium_USD ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.AWAC_EST_PREM
                                             ELSE 0
                                        END) AS Written_Premium_Original ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.AWAC_EST_NET_PREM_USD
                                             ELSE 0
                                        END) AS Written_Premium_Net_USD ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.AWAC_EST_NET_PREM
                                             ELSE 0
                                        END) AS Written_Premium_Net_Original ,
 
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Ceding Commission'
                                             THEN rs.AWAC_EST_PREM_USD
                                             ELSE 0
                                        END) AS Ceding_Commission_USD ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Ceding Commission'
                                             THEN rs.AWAC_EST_PREM
                                             ELSE 0
                                        END) AS Ceding_Commission_Original ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Gross Brokerage'
                                             THEN rs.AWAC_EST_PREM_USD
                                             ELSE 0
                                        END) AS Gross_Brokerage_USD ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Gross Brokerage'
                                             THEN rs.AWAC_EST_PREM
                                             ELSE 0
                                        END) AS Gross_Brokerage_Original ,
                                    SUM(CASE WHEN rs.REV_CD_CD NOT IN ( 'PRM',
                                                              'LR1', 'LR11',
                                                              'LR21', 'LR35',
                                                              'LR7', 'LR8',
                                                              'LR10', 'LR14',
                                                              'LR19', 'LR26','LR42',
                                                              'LR37', 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.AWAC_EST_PREM_USD
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_USD , ---modify this
                                    SUM(CASE WHEN rs.REV_CD_CD NOT IN ( 'PRM',
                                                              'LR1', 'LR11',
                                                              'LR21', 'LR35',
                                                              'LR7', 'LR8',
                                                              'LR10', 'LR14',
                                                              'LR19', 'LR26','LR42',
                                                              'LR37', 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.AWAC_EST_PREM
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_Original , ---modify this
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Net Brokerage'
                                             THEN rs.AWAC_EST_PREM_USD
                                             ELSE 0
                                        END) AS Net_Brokerage_USD ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Net Brokerage'
                                             THEN rs.AWAC_EST_PREM
                                             ELSE 0
                                        END) AS Net_Brokerage_Original ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Survey Fees'
                                             THEN rs.AWAC_EST_PREM_USD
                                             ELSE 0
                                        END) AS Survey_Fees_USD ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Survey Fees'
                                             THEN rs.AWAC_EST_PREM
                                             ELSE 0
                                        END) AS Survey_Fees_Original ,
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR1',
                                                              'LR11', 'LR21',
                                                              'LR35' )
                                             THEN rs.AWAC_EST_PREM_USD
                                             ELSE 0
                                        END) AS Tax_USD ,---modify this 
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR1',
                                                              'LR11', 'LR21',
                                                              'LR35' )
                                             THEN rs.AWAC_EST_PREM
                                             ELSE 0
                                        END) AS Tax_Original , --modify this
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'ENGINEERING FEES'
                                             THEN rs.AWAC_EST_PREM_USD
                                             ELSE 0
                                        END) AS Engineering_Fees_USD ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'ENGINEERING FEES'
                                             THEN rs.AWAC_EST_PREM
                                             ELSE 0
                                        END) AS Engineering_Fees_Original ,
--new
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR7',
                                                              'LR8', 'LR10',
                                                              'LR14', 'LR19','LR42',
                                                              'LR26', 'LR37' )
                                             THEN rs.AWAC_EST_PREM_USD
                                             ELSE 0
                                        END) AS Brokerage_USD ,---Add this 
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR7',
                                                              'LR8', 'LR10',
                                                              'LR14', 'LR19','LR42',
                                                              'LR26', 'LR37' )
                                             THEN rs.AWAC_EST_PREM
                                             ELSE 0
                                        END) AS Brokerage_Original , --Add this
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.AWAC_EST_PREM_USD
                                             ELSE 0
                                        END) AS Commission_USD ,---Add this 
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.AWAC_EST_PREM
                                             ELSE 0
                                        END) AS Commission_Original , --Add this

--100% Premiums
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.EST_PREM_USD
                                             ELSE 0
                                        END) AS Written_Premium_USD_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.EST_PREM
                                             ELSE 0
                                        END) AS Written_Premium_Original_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.EST_NET_PREM_USD
                                             ELSE 0
                                        END) AS Written_Premium_Net_USD_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.EST_NET_PREM
                                             ELSE 0
                                        END) AS Written_Premium_Net_Original_100Percent ,
--case  when min(rs.REV_CD_DESC) = 'Ceding Commission' then SUM(rs.EST_PREM_USD) else 0 end  AS Ceding_Commission_USD_100Percent, 
--case  when min(rs.REV_CD_DESC) = 'Ceding Commission' then SUM(rs.EST_PREM) else 0 end  AS Ceding_Commission_Original_100Percent, 
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Ceding Commission'
                                             THEN rs.EST_PREM_USD
                                             ELSE 0
                                        END) AS Ceding_Commission_USD_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Ceding Commission'
                                             THEN rs.EST_PREM
                                             ELSE 0
                                        END) AS Ceding_Commission_Original_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Gross Brokerage'
                                             THEN rs.EST_PREM_USD
                                             ELSE 0
                                        END) AS Gross_Brokerage_USD_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Gross Brokerage'
                                             THEN rs.EST_PREM
                                             ELSE 0
                                        END) AS Gross_Brokerage_Original_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_CD NOT IN ( 'PRM',
                                                              'LR1', 'LR11',
                                                              'LR21', 'LR35',
                                                              'LR7', 'LR8',
                                                              'LR10', 'LR14',
                                                              'LR19', 'LR26','LR42',
                                                              'LR37', 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.EST_PREM_USD
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_USD_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_CD NOT IN ( 'PRM',
                                                              'LR1', 'LR11',
                                                              'LR21', 'LR35',
                                                              'LR7', 'LR8',
                                                              'LR10', 'LR14',
                                                              'LR19', 'LR26','LR42',
                                                              'LR37', 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.EST_PREM
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_Original_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Net Brokerage'
                                             THEN rs.EST_PREM_USD
                                             ELSE 0
                                        END) AS Net_Brokerage_USD_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Net Brokerage'
                                             THEN rs.EST_PREM
                                             ELSE 0
                                        END) AS Net_Brokerage_Original_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Survey Fees'
                                             THEN rs.EST_PREM_USD
                                             ELSE 0
                                        END) AS Survey_Fees_USD_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Survey Fees'
                                             THEN rs.EST_PREM
                                             ELSE 0
                                        END) AS Survey_Fees_Original_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR1',
                                                              'LR11', 'LR21',
                                                              'LR35' )
                                             THEN rs.EST_PREM_USD
                                             ELSE 0
                                        END) AS Tax_USD_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR1',
                                                              'LR11', 'LR21',
                                                              'LR35' )
                                             THEN rs.EST_PREM
                                             ELSE 0
                                        END) AS Tax_Original_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'ENGINEERING FEES'
                                             THEN rs.EST_PREM_USD
                                             ELSE 0
                                        END) AS Engineering_Fees_USD_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'ENGINEERING FEES'
                                             THEN rs.EST_PREM
                                             ELSE 0
                                        END) AS Engineering_Fees_Original_100Percent ,
--new
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR7',
                                                              'LR8', 'LR10',
                                                              'LR14', 'LR19','LR42',
                                                              'LR26', 'LR37' )
                                             THEN rs.EST_PREM_USD
                                             ELSE 0
                                        END) AS Brokerage_USD_100Percent ,---Add this 
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR7',
                                                              'LR8', 'LR10',
                                                              'LR14', 'LR19','LR42',
                                                              'LR26', 'LR37' )
                                             THEN rs.EST_PREM
                                             ELSE 0
                                        END) AS Brokerage_Original_100Percent , --Add this
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.EST_PREM_USD
                                             ELSE 0
                                        END) AS Commission_USD_100Percent ,---Add this 
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.EST_PREM
                                             ELSE 0
                                        END) AS Commission_Original_100Percent , --Add this

---Actual Signed
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Written_Premium_USD_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Written_Premium_Original_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.EST_NET_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Written_Premium_Net_USD_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.EST_NET_PREM
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Written_Premium_Net_Original_Signed ,
--case  when min(rs.REV_CD_DESC) = 'Ceding Commission' then SUM(rs.EST_PREM_USD*rs.SGN_LN_PCT/100) else 0 end  AS Ceding_Commission_USD_Signed, 
--case  when min(rs.REV_CD_DESC) = 'Ceding Commission' then SUM(rs.EST_PREM*rs.SGN_LN_PCT/100) else 0 end  AS Ceding_Commission_Original_Signed, 
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Ceding Commission'
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Ceding_Commission_USD_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Ceding Commission'
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Ceding_Commission_Original_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Gross Brokerage'
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Gross_Brokerage_USD_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Gross Brokerage'
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Gross_Brokerage_Original_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_CD NOT IN ( 'PRM',
                                                              'LR1', 'LR11',
                                                              'LR21', 'LR35',
                                                              'LR7', 'LR8',
                                                              'LR10', 'LR14',
                                                              'LR19', 'LR26','LR42',
                                                              'LR37', 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_USD_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_CD NOT IN ( 'PRM',
                                                              'LR1', 'LR11',
                                                              'LR21', 'LR35',
                                                              'LR7', 'LR8',
                                                              'LR10', 'LR14',
                                                              'LR19', 'LR26','LR42',
                                                              'LR37', 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_Original_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Net Brokerage'
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Net_Brokerage_USD_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Net Brokerage'
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Net_Brokerage_Original_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Survey Fees'
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Survey_Fees_USD_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Survey Fees'
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Survey_Fees_Original_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR1',
                                                              'LR11', 'LR21',
                                                              'LR35' )
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Tax_USD_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR1',
                                                              'LR11', 'LR21',
                                                              'LR35' )
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Tax_Original_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'ENGINEERING FEES'
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Engineering_Fees_USD_Signed ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'ENGINEERING FEES'
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Engineering_Fees_Original_Signed ,

--new
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR7',
                                                              'LR8', 'LR10',
                                                              'LR14', 'LR19','LR42',
                                                              'LR26', 'LR37' )
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Brokerage_USD_Signed ,---Add this 
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR7',
                                                              'LR8', 'LR10',
                                                              'LR14', 'LR19','LR42',
                                                              'LR26', 'LR37' )
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                        END) AS Brokerage_Original_Signed , --Add this
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Commission_USD_Signed ,---Add this 
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Commission_Original_Signed , --Add this

---Reporting Columns: signed for now UPDATE 0 to estimates
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Written_Premium_USD_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Written_Premium_Original_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.EST_NET_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Written_Premium_Net_USD_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.EST_NET_PREM
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Written_Premium_Net_Original_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Ceding Commission'
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Ceding_Commission_USD_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Ceding Commission'
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Ceding_Commission_Original_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Gross Brokerage'
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Gross_Brokerage_USD_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Gross Brokerage'
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Gross_Brokerage_Original_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_CD NOT IN ( 'PRM',
                                                              'LR1', 'LR11',
                                                              'LR21', 'LR35',
                                                              'LR7', 'LR8',
                                                              'LR10', 'LR14',
                                                              'LR19', 'LR26','LR42',
                                                              'LR37', 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_USD_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_CD NOT IN ( 'PRM',
                                                              'LR1', 'LR11',
                                                              'LR21', 'LR35',
                                                              'LR7', 'LR8',
                                                              'LR10', 'LR14',
                                                              'LR19', 'LR26','LR42',
                                                              'LR37', 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_Original_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Net Brokerage'
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Net_Brokerage_USD_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Net Brokerage'
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Net_Brokerage_Original_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Survey Fees'
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Survey_Fees_USD_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Survey Fees'
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Survey_Fees_Original_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR1',
                                                              'LR11', 'LR21',
                                                              'LR35' )
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Tax_USD_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR1',
                                                              'LR11', 'LR21',
                                                              'LR35' )
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Tax_Original_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'ENGINEERING FEES'
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Engineering_Fees_USD_Reporting ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'ENGINEERING FEES'
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Engineering_Fees_Original_Reporting ,

--new
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR7',
                                                              'LR8', 'LR10',
                                                              'LR14', 'LR19','LR42',
                                                              'LR26', 'LR37' )
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Brokerage_USD_Reporting ,---Add this 
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR7',
                                                              'LR8', 'LR10',
                                                              'LR14', 'LR19','LR42',
                                                              'LR26', 'LR37' )
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                        END) AS Brokerage_Original_Reporting , --Add this
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.EST_PREM_USD
                                                  * rs.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Commission_USD_Reporting ,---Add this 
                                    SUM(CASE WHEN rs.REV_CD_CD IN ( 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                             THEN rs.EST_PREM * rs.SGN_LN_PCT
                                                  / 100
                                             ELSE 0
                                        END) AS Commission_Original_Reporting , --Add this


---Columns required for Ceded per Chris
                                    CONVERT(VARCHAR(20), NULL) AS AssuredRegionCode ,
                                    CONVERT(VARCHAR(200), NULL) AS AssuredRegionName ,
                                    CONVERT(VARCHAR(20), mc.CTRY_CD) AS AssuredCountryCode ,
                                    CONVERT(VARCHAR(200), mc.COMPANY_DOMICILE_NAME) AS AssuredCountryName ,
                                    CONVERT(VARCHAR(20), NULL) AS AssuredStateCode ,
                                    CONVERT(VARCHAR(200), NULL) AS AssuredStateName ,
                                    CONVERT(VARCHAR(20), NULL) AS RiskLocationRegionCode ,
                                    CONVERT(VARCHAR(200), NULL) AS RiskLocationRegionName ,
                                    CONVERT(VARCHAR(20), NULL) AS RiskLocationCountryCode ,
                                    max(rs.EXPOS_CNTRY_NM) AS RiskLocationCountryName ,
 --CONVERT(VARCHAR(200),CASE WHEN rs.EXPOS_CNTRY_NM='UNCODED' OR rs.EXPOS_CNTRY_NM IS NULL THEN mc.CEDING_COUNTRY ELSE rs.EXPOS_CNTRY_NM END ) AS RiskLocationCountryName,
                                    CONVERT(VARCHAR(20), NULL) AS RiskLocationStateCode ,
                                    CONVERT(VARCHAR(200), NULL) AS RiskLocationStateName ,


/*******************************************************
Extra fields for the PMD report
********************************************************/
                                    mc.SUB_DEPT_CD AS LineOfBusinessCode ,
                                    mc.SUB_DEPT_NAME AS LineOfBusinessName ,
                                    mc.TRTY_TYPE_CD AS PolicyTypeCode ,
                                    mc.TRTY_TYPE_NAME AS PolicyTypeName ,
                                    CONVERT(VARCHAR(50), NULL) AS UMR ,
                                    CONVERT(VARCHAR(10), NULL) AS LloydsPolicyTypeCode ,
                                    CONVERT(VARCHAR(10), NULL) AS RiskCode ,
                                    mc.DIV_CD AS ProductGroupCode ,
                                    mc.DEPT_CD AS DepartmentCode ,
                                    CONVERT(VARCHAR(50), NULL) AS COB ,
                                    CONVERT(VARCHAR(10), NULL) AS LloydsLeader ,
                                    CONVERT(DECIMAL(18, 7), 0) AS ReportingROE ,---liability level
                                    CONVERT(VARCHAR(10), NULL) AS LloydsCountryCode ,
                                    CONVERT(VARCHAR(10), NULL) AS ReturnPremiumCCY ,
                                    mc.BRKR_COMPANY_CD AS BrokerCode ,
                                    mc.UNDERWRITING_YEAR AS YOA ,
                                    CONVERT(VARCHAR(50), NULL) AS Class ,
                                    CONVERT(VARCHAR(10), 'Y') AS SingleRiskFlag ,
                                    CONVERT(VARCHAR(10), 'LNDN') AS DistributionChannel ,
                                    CONVERT(VARCHAR(10), NULL) AS SettlementCurrency ,
                                    CONVERT(MONEY, 0) AS SettlementExchangeDifference ,
--CONVERT(MONEY,0) AS SettlementExchangeDifference,
                                    CONVERT(VARCHAR, NULL) AS FILCode ,
                                    CONVERT(VARCHAR, NULL) AS FILCode2 ,
                                    CONVERT(VARCHAR, NULL) AS FILCode4 ,
                                    CONVERT(VARCHAR, 'N/C') AS BenchmarkPrice ,
                                    case mc.sif_oif when 'SGTF' then 'SIF' when 'OFSG' then 'OIF' else null end AS SIF_OIF ,
                                    CONVERT(MONEY, 0) AS ReturnPremiumROE ,
                                    MAX(rs.ACTL_SGN_ORDER_PCT) AS BrokerOrderPct ,

---policy premium columns
                                    CONVERT(VARCHAR(10), rs.CNTRCT_PREM_CURR_CD) COLLATE DATABASE_DEFAULT AS PolicyPremiumCurrency ,
                                    MAX(CAST(rs.CNTRCT_EXCHANGE_RATE AS DECIMAL(18,
                                                              7))) AS PolicyPremiumROE ,---this should be maximum

--100percent--no usd required
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.CNTRCT_EST_PREM
                                             ELSE 0
                                        END) AS Written_Premium_Policy_100Percent ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.CNTRCT_EST_NET_PREM
                                             ELSE 0
                                        END) AS Written_Premium_Net_Policy_100Percent , 

--IN Policy currency
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.CNTRCT_AWAC_EST_PREM
                                             ELSE 0
                                        END) AS Written_Premium_Policy ,
                                    SUM(CASE WHEN rs.REV_CD_DESC = 'Premium'
                                             THEN rs.CNTRCT_AWAC_EST_NET_PREM
                                             ELSE 0
                                        END) AS Written_Premium_Net_Policy , 

---policy premium signed--updated later ON FROM 100percent policy
                                    CONVERT(MONEY, 0) AS Written_Premium_Policy_Signed ,
                                    CONVERT(MONEY, 0) AS Written_Premium_Net_Policy_Signed ,

---policy premium reporting--updated later ON FROM 100percent policy
                                    CONVERT(MONEY, 0) AS Written_Premium_Policy_Reporting ,
                                    CONVERT(MONEY, 0) AS Written_Premium_Net_Policy_Reporting ,

--policy limit columns
                                    CONVERT(VARCHAR(10), mc.LMT_CURR_CD) AS PolicyLimitCurrency ,
                                    MAX(CAST(mc.AGG_LMT_AMT_CENT_PCT AS DECIMAL(20,
                                                              2))) AS PolicyLimitOrig ,
                                    CONVERT(DECIMAL(18, 2), NULL) AS PolicyLimitUSD ,
                                    MAX(CAST(mc.LMT_EXCHANGE_RATE AS DECIMAL(18,
                                                              7))) AS PolicyLimitROE ,
                                    MAX(CAST(mc.CUR_LR_CAP_LMT_AMT AS DECIMAL(20,
                                                              2))) AS PolicyExcessOrig ,
                                    CONVERT(DECIMAL(20, 2), NULL) AS PolicyExcessUSD ,
                                    MAX(CAST(NULL AS DECIMAL(20, 2))) AS PolicyExposureOrig_Reporting ,
                                    CONVERT(DECIMAL(20, 2), NULL) AS PolicyExposureUSD_Reporting ,
                                    MAX(CONVERT(DECIMAL(18, 7), rs.ACTL_SGN_LN_PCT)) AS ActualSignedLinePercent ,
                                    CAST(ISNULL(rs.COMBINED_RATIO, 0) AS DECIMAL(18,
                                                              2)) AS COMBINED_RATIO,
									NULL AS binder_master_policy_currency,
									NULL AS binder_master_policy_currency_ROE,
									CONVERT(VARCHAR(50), mc.sif_oif) AS OnshoreOffshoreFlag,
									mc.NEW_RENW_NAME as renewaltype,
									null as reassuredname
                          FROM      EDW_PREPROD.dbo.MAP_CONTRACT_EDW mc ,
                                    EDW_PREPROD.dbo.ATT_CNTRCT_SEC sec ,
                                    EDW_PREPROD.WHSUSR.RS_RI_Underwriting rs ,
                                    EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR origcurr
                          WHERE     mc.START_DATE <= GETDATE()
                                    AND mc.END_DATE > GETDATE()
                                    AND sec.START_DATE <= GETDATE()
                                    AND sec.END_DATE > GETDATE()
                                    AND sec.BE_ID = mc.CNTRCT_SEC
                                    AND mc.PLCY_SRC IN ( 'OPENBOX' )
                                    AND rs.CNTRCT_SEC_OID = mc.BE_ID
                                    AND origcurr.BE_ID = rs.TIRS_ORIG_TIRS_ORIG_CURR_
                          GROUP BY  mc.CNTRCT_STATUS_NAME ,
                                    mc.CONTRACT_NBR ,
                                    mc.CONTRACT_REFERENCE ,
                                    SUBSTRING(mc.CONTRACT_NBR, 1, 5) ,
                                    mc.INCEPT_DT ,
                                    mc.EXP_DT ,
                                    mc.BRKR_COMPANY_NAME ,
                                    mc.CEDNG_COMPANY_NAME ,
                                    mc.DIV_NAME ,
                                    mc.DEPT_NAME ,
                                    mc.RPT_OFF_NAME ,
                                    mc.CUR_UW_NAME ,
                                    origcurr.TIRS_ORIG_CURR_CD ,
                                    mc.SECTION_REFERENCE ,
                                    mc.SECTION_STATUS ,
                                    mc.AWAC_LEAD ,
                                    mc.AWAC_LND_REFR ,
                                    mc.PSAC_NBR ,
                                    mc.LIRMA_BUS ,
                                    mc.CTRY_CD ,
									mc.COMPANY_DOMICILE_NAME,
                                    --rs.EXPOS_CNTRY_NM ,
                                    mc.SUB_DEPT_CD ,
                                    mc.SUB_DEPT_NAME ,
                                    mc.TRTY_TYPE_CD ,
                                    mc.TRTY_TYPE_NAME ,
                                    mc.DIV_CD ,
                                    mc.DEPT_CD ,
                                    rs.CNTRCT_PREM_CURR_CD ,
                                    mc.LMT_CURR_CD ,
                                    sec.CNTRCT_SEC_NBR ,
                                    rs.COMBINED_RATIO,
									mc.UNDERWRITING_YEAR,
									case mc.sif_oif when 'SGTF' then 'SIF' when 'OFSG' then 'OIF' else null end,
									CONVERT(VARCHAR(50), mc.sif_oif),
									mc.NEW_RENW_NAME,
									mc.BRKR_COMPANY_CD
 --order BY 5 asc 
                          UNION ALL

---- tirs lloyds 
                          SELECT    'Assumed' AS BusinessType ,
                                    mc.CONTRACT_nbr AS PolicyNumber ,
                                    CASE WHEN mc.CNTRCT_STATUS_NAME = 'Active'
                                         THEN 'Written'
                                         ELSE mc.CNTRCT_STATUS_NAME
                                    END AS PolicyStatus ,
                                    sec.CNTRCT_SEC_NBR AS PolicySectionDetailCode ,
                                    mc.CONTRACT_nbr AS SectionReference ,
                                    CASE WHEN mc.CNTRCT_STATUS_NAME = 'Active'
                                         THEN 'Written'
                                         ELSE mc.CNTRCT_STATUS_NAME
                                    END AS SectionStatus ,
                                    mc.EFF_DT AS InceptionDate , ---rmotiani 01/31/2011 effective date AS inceptiondate for TIRS policies
                                    mc.EXP_DT AS ExpiryDate ,
                                    mc.BRKR_COMPANY_NAME AS BrokerCompany ,
                                    mc.CEDNG_COMPANY_NAME AS AssuredCompany ,
                                    mc.DIV_NAME AS ProductGroup ,
                                    mc.DEPT_NAME AS Department ,
                                    mc.RPT_OFF_NAME AS Branch ,
                                    CASE WHEN PATINDEX('%:%', mc.AWAC_LEAD) > 0
                                         THEN SUBSTRING(mc.AWAC_LEAD,
                                                        PATINDEX('%:%',
                                                              mc.AWAC_LEAD)
                                                        + 2,
                                                        ( LEN(mc.AWAC_LEAD)
                                                          - PATINDEX('%:%',
                                                              mc.AWAC_LEAD) )
                                                        + 2)
                                         ELSE NULL
                                    END AS LloydsLeader1Description ,
                                    CASE WHEN PATINDEX('%:%', mc.AWAC_LND_REFR) > 0
                                         THEN SUBSTRING(mc.AWAC_LND_REFR,
                                                        PATINDEX('%:%',
                                                              mc.AWAC_LND_REFR)
                                                        + 2,
                                                        ( LEN(mc.AWAC_LND_REFR)
                                                          - PATINDEX('%:%',
                                                              mc.AWAC_LND_REFR) )
                                                        + 2)
                                         ELSE NULL
                                    END AS LloydsLeader2Description ,
                                    '' AS PUCCode ,
                                    '' AS PUC ,
                                    mc.CUR_UW_NAME AS Underwriter ,
                                    mc.ACTL_SGND_LN AS WrittenLinePercent ,
                                    mc.EST_SGND_LN_PCT AS EstimatedLinePercent ,
                                    mc.ACTL_SGND_LN AS SignedLinePercent ,
                                    origcurr.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT AS OriginalCurrencyCode , 


---Estimates
                                    SUM(rs.WRTN_PREM_USD) AS Written_Premium_USD ,
                                    SUM(rs.WRTN_PREM) AS Written_Premium_Original ,

--Net Amount
--0 AS Written_Premium_Net_USD,
                                    SUM(rs.WRTN_PREM_USD - rs.COMM_USD
                                        - rs.OVR_COMM_USD
                                        - rs.SLDNG_SCL_COMM_USD
                                        - rs.TIRS_ACCT_BRKRG_USD
                                        - rs.OTHR_EXPNS_USD - rs.PREM_TAX_USD) AS Written_Premium_Net_USD , 
--0 AS Written_Premium_Net_Original,
                                    SUM(rs.WRTN_PREM - rs.COMM - rs.OVR_COMM
                                        - rs.SLDNG_SCL_COMM
                                        - rs.TIRS_ACCT_BRKRG - rs.OTHR_EXPNS
                                        - rs.PREM_TAX) AS Written_Premium_Net_Original ,
                                    ( -1 ) * SUM(rs.COMM_USD) AS Ceding_Commission_USD ,
                                    ( -1 ) * SUM(rs.COMM) AS Ceding_Commission_Original ,
                                    ( -1 ) * SUM(rs.TIRS_ACCT_BRKRG_USD) AS Gross_Brokerage_USD ,
                                    ( -1 ) * SUM(rs.TIRS_ACCT_BRKRG) AS Gross_Brokerage_Original ,
                                    ( -1 ) * SUM(rs.OTHR_EXPNS_USD) AS Miscellaneous_Expenses_USD ,
                                    ( -1 ) * SUM(rs.OTHR_EXPNS) AS Miscellaneous_Expenses_Original ,
                                    0 AS Net_Brokerage_USD ,
                                    0 AS Net_Brokerage_Original ,
                                    0 AS Survey_Fees_USD ,
                                    0 AS Survey_Fees_Original ,
                                    ( -1 ) * SUM(rs.PREM_TAX_USD) AS Tax_USD ,
                                    ( -1 ) * SUM(rs.PREM_TAX) AS Tax_Original ,
                                    0 AS Engineering_Fees_USD ,
                                    0 AS Engineering_Fees_Original ,

--new
                                    ( -1 ) * SUM(rs.TIRS_ACCT_BRKRG_USD) AS Brokerage_USD ,---Add this 
                                    ( -1 ) * SUM(rs.TIRS_ACCT_BRKRG) AS Brokerage_Original , --Add this
                                    ( -1 ) * SUM(rs.COMM_USD + rs.OVR_COMM_USD
                                                 + rs.SLDNG_SCL_COMM_USD) AS Commission_USD ,---Add this 
                                    ( -1 ) * SUM(rs.COMM + rs.OVR_COMM
                                                 + rs.SLDNG_SCL_COMM) AS Commission_Original , --Add this


---100 percent
                                    SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                          WHEN 0 THEN 0
                                          ELSE rs.WRTN_PREM_USD * 100
                                               / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                        END) AS Written_Premium_USD_100Percent ,
                                    SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                          WHEN 0 THEN 0
                                          ELSE rs.WRTN_PREM * 100
                                               / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                        END) AS Written_Premium_Original_100Percent ,

--0 AS Written_Premium_USD_Net_100Percent,
--0 AS Written_Premium_Original_Net_100Percent,
                                    SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                          WHEN 0 THEN 0
                                          ELSE ( rs.WRTN_PREM_USD
                                                 - rs.COMM_USD
                                                 - rs.OVR_COMM_USD
                                                 - rs.SLDNG_SCL_COMM_USD
                                                 - rs.TIRS_ACCT_BRKRG_USD
                                                 - rs.OTHR_EXPNS_USD
                                                 - rs.PREM_TAX_USD ) * 100
                                               / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                        END) AS Written_Premium_USD_Net_100Percent ,
                                    SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                          WHEN 0 THEN 0
                                          ELSE ( rs.WRTN_PREM - rs.COMM
                                                 - rs.OVR_COMM
                                                 - rs.SLDNG_SCL_COMM
                                                 - rs.TIRS_ACCT_BRKRG
                                                 - rs.OTHR_EXPNS - rs.PREM_TAX )
                                               * 100 / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                        END) AS Written_Premium_Original_Net_100Percent ,
                                    ( -1 )
                                    * SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                            WHEN 0 THEN 0
                                            ELSE rs.COMM_USD * 100
                                                 / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                          END) AS Ceding_Commission_USD_100Percent ,
                                    ( -1 )
                                    * SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                            WHEN 0 THEN 0
                                            ELSE rs.COMM * 100
                                                 / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                          END) AS Ceding_Commission_Original_100Percent ,
                                    ( -1 )
                                    * SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                            WHEN 0 THEN 0
                                            ELSE rs.TIRS_ACCT_BRKRG_USD * 100
                                                 / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                          END) AS Gross_Brokerage_USD_100Percent ,
                                    ( -1 )
                                    * SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                            WHEN 0 THEN 0
                                            ELSE rs.TIRS_ACCT_BRKRG * 100
                                                 / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                          END) AS Gross_Brokerage_Original_100Percent ,
                                    ( -1 )
                                    * SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                            WHEN 0 THEN 0
                                            ELSE rs.OTHR_EXPNS_USD * 100
                                                 / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                          END) AS Miscellaneous_Expenses_USD_100Percent ,
                                    ( -1 )
                                    * SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                            WHEN 0 THEN 0
                                            ELSE rs.OTHR_EXPNS * 100
                                                 / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                          END) AS Miscellaneous_Expenses_Original_100Percent ,
                                    0 AS Net_Brokerage_USD_100Percent ,
                                    0 AS Net_Brokerage_Original_100Percent ,
                                    0 AS Survey_Fees_USD_100Percent ,
                                    0 AS Survey_Fees_Original_100Percent ,
                                    ( -1 )
                                    * SUM(CASE ISNUMERIC(rs.PREM_TAX_USD)
                                            WHEN 0 THEN 0
                                            ELSE rs.PREM_TAX_USD * 100
                                                 / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                          END) AS Tax_USD_100Percent ,
                                    ( -1 ) * SUM(CASE ISNUMERIC(rs.PREM_TAX)
                                                   WHEN 0 THEN 0
                                                   ELSE rs.PREM_TAX * 100
                                                        / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                                 END) AS Tax_Original_100Percent ,
                                    0 AS Engineering_Fees_USD_100Percent ,
                                    0 AS Engineering_Fees_Original_100Percent ,

--new
                                    ( -1 )
                                    * SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                            WHEN 0 THEN 0
                                            ELSE ( rs.COMM_USD
                                                   + rs.OVR_COMM_USD
                                                   + rs.SLDNG_SCL_COMM_USD )
                                                 * 100 / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                          END) AS Commission_USD_100Percent ,
                                    ( -1 )
                                    * SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                            WHEN 0 THEN 0
                                            ELSE ( rs.COMM + rs.OVR_COMM
                                                   + rs.SLDNG_SCL_COMM ) * 100
                                                 / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                          END) AS Commission_Original_100Percent ,
                                    ( -1 )
                                    * SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                            WHEN 0 THEN 0
                                            ELSE rs.TIRS_ACCT_BRKRG_USD * 100
                                                 / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                          END) AS Brokerage_USD_100Percent ,
                                    ( -1 )
                                    * SUM(CASE ISNUMERIC(mc.ACTL_SGND_LN)
                                            WHEN 0 THEN 0
                                            ELSE rs.TIRS_ACCT_BRKRG * 100
                                                 / CAST(mc.ACTL_SGND_LN as decimal(38,15))
                                          END) AS Brokerage_Original_100Percent ,
-----Actuals
                                    SUM(rs.WRTN_PREM_USD) AS Written_Premium_USD_Signed ,
                                    SUM(rs.WRTN_PREM) AS Written_Premium_Original_Signed ,


--0 AS Written_Premium_Original_Net_100Percent,
--0 AS Written_Premium_Net_Original_Signed,
--Net Amount
                                    SUM(rs.WRTN_PREM_USD - rs.COMM_USD
                                        - rs.OVR_COMM_USD
                                        - rs.SLDNG_SCL_COMM_USD
                                        - rs.TIRS_ACCT_BRKRG_USD
                                        - rs.OTHR_EXPNS_USD - rs.PREM_TAX_USD) AS Written_Premium_Net_USD_Signed ,
                                    SUM(rs.WRTN_PREM - rs.COMM - rs.OVR_COMM
                                        - rs.SLDNG_SCL_COMM
                                        - rs.TIRS_ACCT_BRKRG - rs.OTHR_EXPNS
                                        - rs.PREM_TAX) AS Written_Premium_Net_Original_Signed ,
                                    ( -1 ) * SUM(rs.COMM_USD) AS Ceding_Commission_USD_Signed ,
                                    ( -1 ) * SUM(rs.COMM) AS Ceding_Commission_Original_Signed ,
                                    ( -1 ) * SUM(rs.TIRS_ACCT_BRKRG_USD) AS Gross_Brokerage_USD_Signed ,
                                    ( -1 ) * SUM(rs.TIRS_ACCT_BRKRG) AS Gross_Brokerage_Original_Signed ,
                                    ( -1 ) * SUM(rs.OTHR_EXPNS_USD) AS Miscellaneous_Expenses_USD_Signed ,
                                    ( -1 ) * SUM(rs.OTHR_EXPNS) AS Miscellaneous_Expenses_Original_Signed ,
                                    0 AS Net_Brokerage_USD_Signed ,
                                    0 AS Net_Brokerage_Original_Signed ,
                                    0 AS Survey_Fees_USD_Signed ,
                                    0 AS Survey_Fees_Original_Signed ,
                                    ( -1 ) * SUM(rs.PREM_TAX_USD) AS Tax_USD_Signed ,
                                    ( -1 ) * SUM(rs.PREM_TAX) AS Tax_Original_Signed ,
                                    0 AS Engineering_Fees_USD_Signed ,
                                    0 AS Engineering_Fees_Original_Signed ,
                                    ( -1 ) * SUM(rs.COMM_USD + rs.OVR_COMM_USD
                                                 + rs.SLDNG_SCL_COMM_USD) AS Commission_USD_Signed ,
                                    ( -1 ) * SUM(rs.COMM + rs.OVR_COMM
                                                 + rs.SLDNG_SCL_COMM) AS Commission_Original_Signed ,
                                    ( -1 ) * SUM(rs.TIRS_ACCT_BRKRG_USD) AS Brokerage_USD_Signed ,
                                    ( -1 ) * SUM(rs.TIRS_ACCT_BRKRG) AS Brokerage_Original_Signed , 


---Reported
                                    SUM(rs.WRTN_PREM_USD) AS Written_Premium_USD_Reporting ,
                                    SUM(rs.WRTN_PREM) AS Written_Premium_Original_Reporting ,

--Net Amount
--0 AS Written_Premium_Net_USD_Reporting,
                                    SUM(rs.WRTN_PREM_USD - rs.COMM_USD
                                        - rs.OVR_COMM_USD
                                        - rs.SLDNG_SCL_COMM_USD
                                        - rs.TIRS_ACCT_BRKRG_USD
                                        - rs.OTHR_EXPNS_USD - rs.PREM_TAX_USD) AS Written_Premium_Net_USD_Reporting , 
--0 AS Written_Premium_Net_Original_Reporting,
                                    SUM(rs.WRTN_PREM - rs.COMM - rs.OVR_COMM
                                        - rs.SLDNG_SCL_COMM
                                        - rs.TIRS_ACCT_BRKRG - rs.OTHR_EXPNS
                                        - rs.PREM_TAX) AS Written_Premium_Net_Original_Reporting ,
                                    ( -1 ) * SUM(rs.COMM_USD) AS Ceding_Commission_USD_Reporting ,
                                    ( -1 ) * SUM(rs.COMM) AS Ceding_Commission_Original_Reporting ,
                                    ( -1 ) * SUM(rs.TIRS_ACCT_BRKRG_USD) AS Gross_Brokerage_USD_Reporting ,
                                    ( -1 ) * SUM(rs.TIRS_ACCT_BRKRG) AS Gross_Brokerage_Original_Reporting ,
                                    ( -1 ) * SUM(rs.OTHR_EXPNS_USD) AS Miscellaneous_Expenses_USD_Reporting ,
                                    ( -1 ) * SUM(rs.OTHR_EXPNS) AS Miscellaneous_Expenses_Original_Reporting ,
                                    0 AS Net_Brokerage_USD_Reporting ,
                                    0 AS Net_Brokerage_Original_Reporting ,
                                    0 AS Survey_Fees_USD_Reporting ,
                                    0 AS Survey_Fees_Original_Reporting ,
                                    ( -1 ) * SUM(rs.PREM_TAX_USD) AS Tax_USD_Reporting ,
                                    ( -1 ) * SUM(rs.PREM_TAX) AS Tax_Original_Reporting ,
                                    0 AS Engineering_Fees_USD_Reporting ,
                                    0 AS Engineering_Fees_Original_Reporting ,
                                    ( -1 ) * SUM(rs.COMM_USD + rs.OVR_COMM_USD
                                                 + rs.SLDNG_SCL_COMM_USD) AS Commission_USD_Reporting ,
                                    ( -1 ) * SUM(rs.COMM + rs.OVR_COMM
                                                 + rs.SLDNG_SCL_COMM) AS Commission_Original_Reporting ,
                                    ( -1 ) * SUM(rs.TIRS_ACCT_BRKRG_USD) AS Brokerage_USD_Reporting ,
                                    ( -1 ) * SUM(rs.TIRS_ACCT_BRKRG) AS Brokerage_Original_Reporting , 

 ---Columns required for Ceded per Chris
                                    CONVERT(VARCHAR(20), NULL) AS AssuredRegionCode ,
                                    CONVERT(VARCHAR(200), NULL) AS AssuredRegionName ,
                                    CONVERT(VARCHAR(20), mc.CTRY_CD) AS AssuredCountryCode ,
                                    CONVERT(VARCHAR(200), mc.COMPANY_DOMICILE_NAME) AS AssuredCountryName ,
                                    CONVERT(VARCHAR(20), NULL) AS AssuredStateCode ,
                                    CONVERT(VARCHAR(200), NULL) AS AssuredStateName ,
                                    CONVERT(VARCHAR(20), NULL) AS RiskLocationRegionCode ,
                                    CONVERT(VARCHAR(200), NULL) AS RiskLocationRegionName ,
                                    mc.EXPOS_TERR_CD AS RiskLocationCountryCode ,
                                    mc.EXPOS_TERR_NAME AS RiskLocationCountryName ,
                                    CONVERT(VARCHAR(20), NULL) AS RiskLocationStateCode ,
                                    CONVERT(VARCHAR(200), NULL) AS RiskLocationStateName ,



/*******************************************************
Extra fields for the PMD report
********************************************************/
                                    mc.SUB_DEPT_CD AS LineOfBusinessCode ,
                                    mc.SUB_DEPT_NAME AS LineOfBusinessName ,
                                    mc.TRTY_TYPE_CD AS PolicyTypeCode ,
                                    mc.TRTY_TYPE_NAME AS PolicyTypeName ,
                                    CONVERT(VARCHAR(50), NULL) AS UMR ,
                                    CONVERT(VARCHAR(10), NULL) AS LloydsPolicyTypeCode ,
                                    CONVERT(VARCHAR(10), NULL) AS RiskCode ,
                                    mc.DIV_CD AS ProductGroupCode ,
                                    mc.DEPT_CD AS DepartmentCode ,
                                    CONVERT(VARCHAR(50), NULL) AS COB ,
                                    CONVERT(VARCHAR(10), NULL) AS LloydsLeader ,
                                    CONVERT(DECIMAL(18, 7), 0) AS ReportingROE ,---liability level
                                    CONVERT(VARCHAR(10), NULL) AS LloydsCountryCode ,
                                    CONVERT(VARCHAR(10), NULL) AS ReturnPremiumCCY ,
                                    mc.BRKR_COMPANY_CD AS BrokerCode ,
                                    mc.UNDERWRITING_YEAR AS YOA ,
                                    CONVERT(VARCHAR(50), NULL) AS Class ,
                                    CONVERT(VARCHAR(10), 'Y') AS SingleRiskFlag ,
                                    CONVERT(VARCHAR(10), 'LNDN') AS DistributionChannel ,
                                    CONVERT(VARCHAR(10), NULL) AS SettlementCurrency ,
                                    CONVERT(MONEY, 0) AS SettlementExchangeDifference ,
                                    CONVERT(VARCHAR, NULL) AS FILCode ,
                                    CONVERT(VARCHAR, NULL) AS FILCode2 ,
                                    CONVERT(VARCHAR, NULL) AS FILCode4 ,
                                    CONVERT(VARCHAR, 'N/C') AS BenchmarkPrice ,
                                    case mc.sif_oif when 'SGTF' then 'SIF' when 'OFSG' then 'OIF' else null end AS SIF_OIF ,
                                    CONVERT(MONEY, 0) AS ReturnPremiumROE ,
                                    MAX(rs.ACTL_SGN_ORDER_PCT) AS BrokerOrderPct ,

---policy premium columns
                                    CONVERT(VARCHAR(10), origcurr.TIRS_ORIG_CURR_CD) COLLATE DATABASE_DEFAULT AS PolicyPremiumCurrency ,
                                    MAX(CAST(0 AS DECIMAL(18, 7))) AS PolicyPremiumROE ,

--100percent--no usd required
                                    CAST(0 AS MONEY) AS Written_Premium_Policy_100Percent ,
                                    CAST(0 AS MONEY) AS Written_Premium_Net_Policy_100Percent , 

--IN Policy currency
                                    CAST(0 AS MONEY) AS Written_Premium_Policy ,
                                    CAST(0 AS MONEY) AS Written_Premium_Net_Policy , 

---policy premium signed--updated later ON FROM 100percent policy
                                    CONVERT(MONEY, 0) AS Written_Premium_Policy_Signed ,
                                    CONVERT(MONEY, 0) AS Written_Premium_Net_Policy_Signed ,

---policy premium reporting--updated later ON FROM 100percent policy
                                    CONVERT(MONEY, 0) AS Written_Premium_Policy_Reporting ,
                                    CONVERT(MONEY, 0) AS Written_Premium_Net_Policy_Reporting ,

--policy limit columns
                                    CONVERT(VARCHAR(10), mc.LMT_CURR_CD) AS PolicyLimitCurrency ,
                                    MAX(CAST(NULL AS DECIMAL(20, 2))) AS PolicyLimitOrig ,
                                    CONVERT(DECIMAL(18, 2), NULL) AS PolicyLimitUSD ,
                                    MAX(CAST(NULL AS DECIMAL(18, 7))) AS PolicyLimitROE ,
                                    MAX(CAST(NULL AS DECIMAL(20, 2))) AS PolicyExcessOrig ,
                                    CONVERT(DECIMAL(20, 2), NULL) AS PolicyExcessUSD ,
                                    MAX(CAST(NULL AS DECIMAL(20, 2))) AS PolicyExposureOrig_Reporting ,
                                    CONVERT(DECIMAL(20, 2), NULL) AS PolicyExposureUSD_Reporting ,
                                    MAX(CONVERT(DECIMAL(18, 7), rs.SIGN_LN_PCT)) AS ActualSignedLinePercent ,
                                    CAST(0 AS DECIMAL(18, 2)) AS COMBINED_RATIO,
									NULL AS binder_master_policy_currency,
									NULL AS binder_master_policy_currency_ROE,
									CONVERT(VARCHAR(50), mc.sif_oif) AS OnshoreOffshoreFlag,
									mc.NEW_RENW_NAME as renewaltype,
									null as reassuredname
                          FROM      EDW_PREPROD.dbo.MAP_CONTRACT_EDW mc ,
                                    EDW_PREPROD.dbo.ATT_CNTRCT_SEC sec ,
                                    EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR origcurr ,
                                    EDW_PREPROD.WHSUSR.RS_RI_Acct rs,
                                    EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT
                          WHERE     mc.END_DATE = '12/31/9999'
                                    AND sec.END_DATE = '12/31/9999'
                                    AND sec.BE_ID = mc.CNTRCT_SEC
                                    AND mc.RPT_OFF_CD IN ( '10', '15', '16' )
                                    AND rs.CONTRACT_OID = mc.BE_ID
                                    AND origcurr.BE_ID = rs.TIRS_ORIG_TIRS_ORIG_CURR_
									and MAP_REGT_DT.BE_ID =rs.TIRS_ACCT_RGTN_DAY__OID
                                    and MAP_REGT_DT.K2PERIOD_OF_TIME <= @vdt_accounting_date
									and mc.TIRS_UW_ASSM_CEDED_CD='A' --exclude ceded
                          GROUP BY  mc.CONTRACT_NBR ,
									mc.UNDERWRITING_YEAR,
                                    mc.CNTRCT_STATUS_NAME ,
                                    mc.EFF_DT ,
                                    mc.EXP_DT ,
                                    mc.BRKR_COMPANY_NAME ,
                                    mc.CEDNG_COMPANY_NAME ,
                                    mc.DIV_NAME ,
                                    mc.DEPT_NAME ,
                                    mc.RPT_OFF_NAME ,
                                    CASE WHEN PATINDEX('%:%', mc.AWAC_LEAD) > 0
                                         THEN SUBSTRING(mc.AWAC_LEAD,
                                                        PATINDEX('%:%',
                                                              mc.AWAC_LEAD)
                                                        + 2,
                                                        ( LEN(mc.AWAC_LEAD)
                                                          - PATINDEX('%:%',
                                                              mc.AWAC_LEAD) )
                                                        + 2)
                                         ELSE NULL
                                    END ,
                                    CASE WHEN PATINDEX('%:%', mc.AWAC_LND_REFR) > 0
                                         THEN SUBSTRING(mc.AWAC_LND_REFR,
                                                        PATINDEX('%:%',
                                                              mc.AWAC_LND_REFR)
                                                        + 2,
                                                        ( LEN(mc.AWAC_LND_REFR)
                                                          - PATINDEX('%:%',
                                                              mc.AWAC_LND_REFR) )
                                                        + 2)
                                         ELSE NULL
                                    END ,
                                    mc.CUR_UW_NAME ,
                                    mc.ACTL_SGND_LN ,
                                    mc.EST_SGND_LN_PCT ,
                                    origcurr.TIRS_ORIG_CURR_CD ,
                                    origcurr.TIRS_ORIG_CURR_NAME ,
                                    mc.CTRY_CD ,
                                    mc.COMPANY_DOMICILE_NAME ,
                                    mc.EXPOS_TERR_NAME ,
                                    mc.EXPOS_TERR_CD ,
                                    mc.SUB_DEPT_CD ,
                                    mc.SUB_DEPT_NAME ,
                                    mc.TRTY_TYPE_CD ,
                                    mc.TRTY_TYPE_NAME ,
                                    mc.DIV_CD ,
                                    mc.DEPT_CD ,
                                    mc.LMT_CURR_CD ,
                                    sec.CNTRCT_SEC_NBR,
									case mc.sif_oif when 'SGTF' then 'SIF' when 'OFSG' then 'OIF' else null end,
									CONVERT(VARCHAR(50), mc.sif_oif),
									mc.NEW_RENW_NAME,
									mc.BRKR_COMPANY_CD
                          UNION ALL
                          SELECT    'Direct' AS BusinessType ,									
                                    mp.PLCY_NBR AS PolicyNumber ,
                                    mp.PLCY_STAT_NAME AS PolicyStatus ,
                                    mp.MSTR_PLCY_CD_2 ,
                                    mp.SECT_TYPE AS SectionReference ,
                                    mp.SECT_STAT AS SectionStatus ,
                                    mp.INCEPT__1 AS InceptionDate ,
                                    mp.EXP__1 AS ExpiryDate ,
                                    mp.BRKR_LEGAL_NM AS BrokerCompany ,
                                    mp.ASSRD_LEGAL_NM AS AssuredCompany ,
                                    mp.PLCY_PROD_GRP_NAME AS ProductGroup ,
                                    mp.PLCY_PROD_DEPT_NAME AS Department ,
                                    mp.BRANCH_NAME AS Branch ,
                                    ATT_PLCY.LLOYDS_LEADER1_DESC AS LloydsLeader1Description ,
                                    ATT_PLCY.LLOYDS_LEADER2_DESC AS LloydsLeader2Description ,
                                    mp.PLCY_PUC_CD AS PUCCode ,
                                    mp.PLCY_PUC_NAME AS PUC ,
                                    mp.UW_NAME AS Underwriter ,
                                    MAX(rs.WRTN_LN_PCT) AS WrittenLinePercent ,
                                    MAX(rs.EST_LN_PCT) AS EstimatedLinePercent ,
                                    MAX(rs.SGN_LN_PCT) AS SignedLinePercent ,
                                    CASE 
										WHEN MAP_ORIGINAL_CURRENCY_WP.ORIG_CURR_CD IS NULL THEN sd.SD_ORIG_CURR COLLATE DATABASE_DEFAULT
										ELSE MAP_ORIGINAL_CURRENCY_WP.ORIG_CURR_CD
									END AS OriginalCurrencyCode ,  

 ---Estimates
                                    SUM(rs.WRITTEN_PREMIUM_USD) AS Written_Premium_USD ,
                                    SUM(rs.WRITTEN_PREMIUM_ORIG) AS Written_Premium_Original ,
                                    SUM(rs.WRITTEN_NET_PREMIUM_USD) AS Written_Premium_Net_USD ,
                                    SUM(rs.WRITTEN_NET_PREMIUM_ORIG) AS Written_Premium_Net_Original ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Ceding Commission'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD
                                             ELSE 0
                                        END) AS Ceding_Commission_USD ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Ceding Commission'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG
                                             ELSE 0
                                        END) AS Ceding_Commission_Original ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Gross Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD
                                             ELSE 0
                                        END) AS Gross_Brokerage_USD ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Gross Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG
                                             ELSE 0
                                        END) AS Gross_Brokerage_Original ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD NOT IN (
                                                  'PRM', 'LR1', 'LR11', 'LR21',
                                                  'LR35', 'LR7', 'LR8', 'LR10',
                                                  'LR14', 'LR19', 'LR26','LR42',
                                                  'LR37', 'LR12', 'LR15',
                                                  'LR16', 'LR17', 'LR22',
                                                  'LR23', 'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_USD ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD NOT IN (
                                                  'PRM', 'LR1', 'LR11', 'LR21',
                                                  'LR35', 'LR7', 'LR8', 'LR10',
                                                  'LR14', 'LR19', 'LR26','LR42',
                                                  'LR37', 'LR12', 'LR15',
                                                  'LR16', 'LR17', 'LR22',
                                                  'LR23', 'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG
                                             ELSE 0
                                        END) AS c48 ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Net Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD
                                             ELSE 0
                                        END) AS Net_Brokerage_USD ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Net Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG
                                             ELSE 0
                                        END) AS Net_Brokerage_Original ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Survey Fees'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD
                                             ELSE 0
                                        END) AS Survey_Fees_USD ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Survey Fees'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG
                                             ELSE 0
                                        END) AS Survey_Fees_Original ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR1', 'LR11', 'LR21',
                                                  'LR35' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD
                                             ELSE 0
                                        END) AS Tax_USD ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR1', 'LR11', 'LR21',
                                                  'LR35' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG
                                             ELSE 0
                                        END) AS Tax_Original ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'ENGINEERING FEES'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD
                                             ELSE 0
                                        END) AS Engineering_Fees_USD ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'ENGINEERING FEES'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG
                                             ELSE 0
                                        END) AS Engineering_Fees_Original ,

 --new
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR7', 'LR8', 'LR10', 'LR14',
                                                  'LR19', 'LR26', 'LR37','LR42')
                                             THEN rs.WRITTEN_NET_PREMIUM_USD
                                             ELSE 0
                                        END) AS Brokerage_USD ,---Add this 
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR7', 'LR8', 'LR10', 'LR14',
                                                  'LR19', 'LR26', 'LR37','LR42' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG
                                             ELSE 0
                                        END) AS Brokerage_Original , --Add this
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR12', 'LR15', 'LR16',
                                                  'LR17', 'LR22', 'LR23',
                                                  'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD
                                             ELSE 0
                                        END) AS Commission_USD ,---Add this 
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR12', 'LR15', 'LR16',
                                                  'LR17', 'LR22', 'LR23',
                                                  'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG
                                             ELSE 0
                                        END) AS Commission_Original , --Add this





 --100 percent
                                    SUM(rs.WRITTEN_PREMIUM_USD_CENTPERCENT) AS Written_Premium_USD_100Percent ,
                                    SUM(rs.WRITTEN_PREMIUM_ORIG_CENTPERCENT) AS Written_Premium_Original_100Percent ,
                                    SUM(rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT) AS Written_Premium_Net_USD_100Percent ,
                                    SUM(rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT) AS Written_Premium_Net_Original_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Ceding Commission'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                             ELSE 0
                                        END) AS Ceding_Commission_USD_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Ceding Commission'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                             ELSE 0
                                        END) AS Ceding_Commission_Original_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Gross Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                             ELSE 0
                                        END) AS Gross_Brokerage_USD_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Gross Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                             ELSE 0
                                        END) AS Gross_Brokerage_Original_100Percent , 
 --Misc
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD NOT IN (
                                                  'PRM', 'LR1', 'LR11', 'LR21',
                                                  'LR35', 'LR7', 'LR8', 'LR10',
                                                  'LR14', 'LR19', 'LR26','LR42',
                                                  'LR37', 'LR12', 'LR15',
                                                  'LR16', 'LR17', 'LR22',
                                                  'LR23', 'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_USD_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD NOT IN (
                                                  'PRM', 'LR1', 'LR11', 'LR21',
                                                  'LR35', 'LR7', 'LR8', 'LR10',
                                                  'LR14', 'LR19', 'LR26','LR42',
                                                  'LR37', 'LR12', 'LR15',
                                                  'LR16', 'LR17', 'LR22',
                                                  'LR23', 'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_Original_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Net Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                             ELSE 0
                                        END) AS Net_Brokerage_USD_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Net Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                             ELSE 0
                                        END) AS Net_Brokerage_Original_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Survey Fees'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                             ELSE 0
                                        END) AS Survey_Fees_USD_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Survey Fees'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                             ELSE 0
                                        END) AS Survey_Fees_Original_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR1', 'LR11', 'LR21',
                                                  'LR35' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                             ELSE 0
                                        END) AS Tax_USD_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR1', 'LR11', 'LR21',
                                                  'LR35' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                             ELSE 0
                                        END) AS Tax_Original_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'ENGINEERING FEES'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                             ELSE 0
                                        END) AS Engineering_Fees_USD_100Percent ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'ENGINEERING FEES'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                             ELSE 0
                                        END) AS Engineering_Fees_Original_100Percent ,

 --new
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR7', 'LR8', 'LR10', 'LR14',
                                                  'LR19', 'LR26', 'LR37', 'LR42' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                             ELSE 0
                                        END) AS Brokerage_USD_100Percent ,---Add this 
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR7', 'LR8', 'LR10', 'LR14',
                                                  'LR19', 'LR26', 'LR37', 'LR42' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                             ELSE 0
                                        END) AS Brokerage_Original_100Percent , --Add this
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR12', 'LR15', 'LR16',
                                                  'LR17', 'LR22', 'LR23',
                                                  'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                             ELSE 0
                                        END) AS Commission_USD_100Percent ,---Add this 
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR12', 'LR15', 'LR16',
                                                  'LR17', 'LR22', 'LR23',
                                                  'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                             ELSE 0
                                        END) AS Commission_Original_100Percent , --Add this





 --SignedLine
                                    SUM(rs.WRITTEN_PREMIUM_USD_CENTPERCENT * RS.SGN_LN_PCT / 100) AS Written_Premium_USD_Signed ,
                                    SUM(rs.WRITTEN_PREMIUM_ORIG_CENTPERCENT * RS.SGN_LN_PCT / 100) AS Written_Premium_Original_Signed ,
                                    SUM(rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT * RS.SGN_LN_PCT / 100) AS Written_Premium_USD_Net_Signed ,
                                    SUM(rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT * RS.SGN_LN_PCT / 100) AS Written_Premium_Original_Net_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Ceding Commission'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Ceding_Commission_USD_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Ceding Commission'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Ceding_Commission_Original_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Gross Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Gross_Brokerage_USD_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Gross Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Gross_Brokerage_Original_Signed , 

 --Misc
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD NOT IN (
                                                  'PRM', 'LR1', 'LR11', 'LR21',
                                                  'LR35', 'LR7', 'LR8', 'LR10',
                                                  'LR14', 'LR19', 'LR26','LR42',
                                                  'LR37', 'LR12', 'LR15',
                                                  'LR16', 'LR17', 'LR22',
                                                  'LR23', 'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_USD_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD NOT IN (
                                                  'PRM', 'LR1', 'LR11', 'LR21',
                                                  'LR35', 'LR7', 'LR8', 'LR10',
                                                  'LR14', 'LR19', 'LR26','LR42',
                                                  'LR37', 'LR12', 'LR15',
                                                  'LR16', 'LR17', 'LR22',
                                                  'LR23', 'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_Original_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Net Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Net_Brokerage_USD_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Net Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Net_Brokerage_Original_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Survey Fees'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Survey_Fees_USD_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Survey Fees'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Survey_Fees_Original_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR1', 'LR11', 'LR21',
                                                  'LR35' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Tax_USD_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR1', 'LR11', 'LR21',
                                                  'LR35' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Tax_Original_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'ENGINEERING FEES'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Engineering_Fees_USD_Signed ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'ENGINEERING FEES'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Engineering_Fees_Original_Signed ,

 --new
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR7', 'LR8', 'LR10', 'LR14',
                                                  'LR19', 'LR26', 'LR37', 'LR42' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Brokerage_USD_Signed ,---Add this 
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR7', 'LR8', 'LR10', 'LR14',
                                                  'LR19', 'LR26', 'LR37', 'LR42' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Brokerage_Original_Signed , --Add this
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR12', 'LR15', 'LR16',
                                                  'LR17', 'LR22', 'LR23',
                                                  'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Commission_USD_Signed ,---Add this 
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR12', 'LR15', 'LR16',
                                                  'LR17', 'LR22', 'LR23',
                                                  'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Commission_Original_Signed , --Add this





 --Reported
                                    SUM(rs.WRITTEN_PREMIUM_USD_CENTPERCENT * RS.SGN_LN_PCT / 100) AS Written_Premium_USD_Reporting ,
                                    SUM(rs.WRITTEN_PREMIUM_ORIG_CENTPERCENT * RS.SGN_LN_PCT / 100) AS Written_Premium_Original_Reporting ,
                                    SUM(rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT * RS.SGN_LN_PCT / 100) AS Written_Premium_USD_Net_Reporting ,
                                    SUM(rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT * RS.SGN_LN_PCT / 100) AS Written_Premium_Original_Net_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Ceding Commission'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Ceding_Commission_USD_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Ceding Commission'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Ceding_Commission_Original_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Gross Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Gross_Brokerage_USD_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Gross Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Gross_Brokerage_Original_Reporting , 
 --Misc
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD NOT IN (
                                                  'PRM', 'LR1', 'LR11', 'LR21',
                                                  'LR35', 'LR7', 'LR8', 'LR10',
                                                  'LR14', 'LR19', 'LR26','LR42',
                                                  'LR37', 'LR12', 'LR15',
                                                  'LR16', 'LR17', 'LR22',
                                                  'LR23', 'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_USD_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD NOT IN (
                                                  'PRM', 'LR1', 'LR11', 'LR21',
                                                  'LR35', 'LR7', 'LR8', 'LR10',
                                                  'LR14', 'LR19', 'LR26','LR42',
                                                  'LR37', 'LR12', 'LR15',
                                                  'LR16', 'LR17', 'LR22',
                                                  'LR23', 'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Miscellaneous_Expenses_Original_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Net Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Net_Brokerage_USD_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Net Brokerage'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Net_Brokerage_Original_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Survey Fees'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Survey_Fees_USD_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'Survey Fees'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Survey_Fees_Original_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR1', 'LR11', 'LR21',
                                                  'LR35' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Tax_USD_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR1', 'LR11', 'LR21',
                                                  'LR35' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Tax_Original_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'ENGINEERING FEES'
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Engineering_Fees_Reporting ,
                                    SUM(CASE WHEN ATT_REV_CD_EST.BE_NAME = 'ENGINEERING FEES'
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Engineering_Fees_Reporting ,

 --new
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR7', 'LR8', 'LR10', 'LR14',
                                                  'LR19', 'LR26', 'LR37', 'LR42' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Brokerage_USD_Reporting ,---Add this 
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR7', 'LR8', 'LR10', 'LR14',
                                                  'LR19', 'LR26', 'LR37', 'LR42' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Brokerage_Original_Reporting , --Add this
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR12', 'LR15', 'LR16',
                                                  'LR17', 'LR22', 'LR23',
                                                  'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_USD_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Commission_USD_Reporting ,---Add this 
                                    SUM(CASE WHEN ATT_REV_CD_EST.REV_CD_CD IN (
                                                  'LR12', 'LR15', 'LR16',
                                                  'LR17', 'LR22', 'LR23',
                                                  'LR28' )
                                             THEN rs.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
                                                  * RS.SGN_LN_PCT / 100
                                             ELSE 0
                                        END) AS Commission_Original_Reporting , --Add this




 --Columns required for Ceded per Chris
                                    CONVERT(VARCHAR(20), null) AS AssuredRegionCode ,
                                    CONVERT(VARCHAR(200), null) AS AssuredRegionName ,
                                    CONVERT(VARCHAR(20), null) AS AssuredCountryCode ,
                                    CONVERT(VARCHAR(200), null) AS AssuredCountryName ,
                                    CONVERT(VARCHAR(20), null) AS AssuredStateCode ,
                                    CONVERT(VARCHAR(200), null) AS AssuredStateName ,
                                    CONVERT(VARCHAR(20), NULL) AS RiskLocationRegionCode ,
                                    CONVERT(VARCHAR(200), NULL) AS RiskLocationRegionName ,
                                    CONVERT(VARCHAR(255), mp.RISK_LOC_CTRY_CD ) AS RiskLocationCountryCode ,
                                    CONVERT(VARCHAR(255), mp.RISK_LOC_CTRY_NAME) AS RiskLocationCountryName ,
                                    CONVERT(VARCHAR(20), NULL) AS RiskLocationStateCode ,
                                    CONVERT(VARCHAR(200), NULL) AS RiskLocationStateName ,

 /***********************
 New columns
 ************************/
                                    mp.LOB_CD AS LineOfBusinessCode ,
                                    mp.LOB_NAME AS LineOfBusinessName ,
                                    mp.PLCY_TYPE_CD AS PolicyTypeCode ,
                                    mp.PLCY_TYPE_NAME AS PolicyTypeName ,
                                    CONVERT(VARCHAR(50), NULL) AS UMR ,
                                    CONVERT(VARCHAR(10), NULL) AS LloydsPolicyTypeCode ,
                                    CONVERT(VARCHAR(10), NULL) AS RiskCode ,
                                    mp.PLCY_PROD_GRP_CD AS ProductGroup ,
                                    mp.PLCY_PROD_DEPT_CD AS DepartmentCode ,
                                    CONVERT(VARCHAR(50), NULL) AS COB ,
                                    CONVERT(VARCHAR(10), NULL) AS LloydsLeader ,
                                    CONVERT(DECIMAL(18, 7), 0) AS ReportingROE ,---liability level
                                    CONVERT(VARCHAR(10), NULL) AS LloydsCountryCode ,
                                    CONVERT(VARCHAR(10), NULL) AS ReturnPremiumCCY ,
                                    mp.BRKR_CD AS BrokerCode ,
                                    mp.UW__1 AS YOA ,
                                    CONVERT(VARCHAR(50), NULL) AS Class ,
                                    CONVERT(VARCHAR(10), 'Y') AS SingleRiskFlag ,
                                    CONVERT(VARCHAR(10), 'LNDN') AS DistributionChannel ,
                                    CONVERT(VARCHAR(10), NULL) AS SettlementCurrency ,
                                    CONVERT(MONEY, 0) AS SettlementExchangeDifference ,
                                    CONVERT(VARCHAR, NULL) AS FILCode ,
                                    CONVERT(VARCHAR, NULL) AS FILCode2 ,
                                    CONVERT(VARCHAR, NULL) AS FILCode4 ,
                                    CONVERT(VARCHAR, 'N/C') AS BenchmarkPrice ,
                                    CONVERT(VARCHAR, NULL) AS SIF_OIF ,
                                    CONVERT(MONEY, 0) AS ReturnPremiumROE ,
                                    MAX(RS.ACTL_SGN_ORDER_PCT) AS BrokerOrderPct ,

---policy premium columns
                                    CONVERT(VARCHAR(10), rs.PLCY_ORIG_CURR_CD) COLLATE DATABASE_DEFAULT AS PolicyPremiumCurrency ,
                                    MAX(CAST(rs.PLCY_EFF_EXCHANGE_RATE AS DECIMAL(18,
                                                              7))) AS PolicyPremiumROE ,

--100percent--no usd required
                                    SUM(rs.PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT) AS Written_Premium_Policy_100Percent ,
                                    SUM(rs.PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT) AS Written_Premium_Net_Policy_100Percent , 

--IN Policy currency
                                    SUM(rs.PLCY_WRITTEN_PREMIUM_ORIG) AS Written_Premium_Policy_100Percent ,
                                    SUM(rs.PLCY_WRITTEN_NET_PREMIUM_ORIG) AS Written_Premium_Net_Policy_100Percent , 

---policy premium signed--updated later ON FROM 100percent policy
                                    CONVERT(MONEY, 0) AS Written_Premium_Policy_Signed ,
                                    CONVERT(MONEY, 0) AS Written_Premium_Net_Policy_Signed ,

---policy premium reporting--updated later ON FROM 100percent policy
                                    CONVERT(MONEY, 0) AS Written_Premium_Policy_Reporting ,
                                    CONVERT(MONEY, 0) AS Written_Premium_Net_Policy_Reporting ,

--policy limit columns
                                    CAST(ATT_PLCY.PLCY_CURR_CD AS VARCHAR(10)) AS PolicyLimitCurrency ,
                                    MAX(CAST(ATT_PLCY.PLCY_LIMIT AS DECIMAL(20,
                                                              2))) AS PolicyLimitOrig ,
                                    MAX(CAST(ATT_PLCY.PLCY_LIMIT_USD AS DECIMAL(20,
                                                              2))) AS PolicyLimitUSD ,
                                    MAX(CAST(ATT_PLCY.PLCY_LIMIT_EXCH_RATE AS DECIMAL(18,
                                                              7))) AS PolicyLimitROE ,
                                    MAX(CAST(ATT_PLCY.PLCY_EXCESS AS DECIMAL(20,
                                                              2))) AS PolicyExcessOrig ,
                                    MAX(CAST(ATT_PLCY.PLCY_EXCESS_USD AS DECIMAL(20,
                                                              2))) AS PolicyExcessUSD ,
                                    MAX(CAST(NULL AS DECIMAL(20, 2))) AS PolicyExposureOrig_Reporting ,
                                    MAX(CAST(ATT_PLCY.PLCY_EXPOSURE_USD AS DECIMAL(20,
                                                              2))) AS PolicyExposureUSD_Reporting ,
                                    MAX(CONVERT(DECIMAL(18, 7), rs.ACTL_SGN_LN_PCT)) AS ActualSignedLinePercent ,
                                    CAST(ISNULL(rs.COMBINED_RATIO, 0) AS DECIMAL(18,
                                                              2)) AS COMBINED_RATIO,
									CASE
										WHEN pf.lTypeOfMasterPolicyKey IS NULL THEN NULL
										ELSE sd.SD_ORIG_CURR 
									END AS binder_master_policy_currency,
									NULL AS binder_master_policy_currency_ROE,
									null AS OnshoreOffshoreFlag,
									case when mp.RENEW_BUS_NAME ='New Business' then 'New' else mp.RENEW_BUS_NAME end as renewaltype,
									case when mp.REASSRD_NAME='Uncoded' then null else mp.REASSRD_NAME end as reassuredname
                          FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp 
									INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd 
										ON mp.PLCY_SECT_DET = sd.BE_ID
									INNER JOIN EDW_PREPROD.dbo.ATT_COV_EDW cov 
										ON mp.COV = cov.BE_ID
									INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY 
        								ON ATT_PLCY.MSTR_PLCY_CD = mp.MSTR_PLCY_CD        
									LEFT JOIN EDW_PREPROD.WHSUSR.RS_Written_Premium rs 
        								ON DIRECT_MSTR_PLCY_OID = mp.BE_ID
									LEFT JOIN EDW_PREPROD.dbo.ATT_REV_CD ATT_REV_CD_EST
										ON ATT_REV_CD_EST.BE_ID = rs.REV_CD_OID
										AND ATT_REV_CD_EST.START_DATE <= GETDATE()
										AND ATT_REV_CD_EST.END_DATE > GETDATE()
									LEFT JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIGINAL_CURRENCY_WP 
        								ON MAP_ORIGINAL_CURRENCY_WP.BE_ID = rs.ORIG_ORIG_CURR_OID	
									INNER JOIN SRC_LLOYDS_DB.dbo.Policy pol 
										ON mp.PLCY_NBR = pol.sPolicyReference COLLATE Latin1_General_CI_AI
									INNER JOIN SRC_LLOYDS_DB.dbo.PolicyFolder pf 
										ON pf.lPolicyFolderKey = pol.lPolicyFolderKey
									LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfMasterPolicy tmpol 
										ON tmpol.lTypeOfMasterPolicyKey = pf.lTypeOfMasterPolicyKey										
							WHERE	1 = 1
									AND sd.START_DATE <= GETDATE()
									AND sd.END_DATE > GETDATE()
									AND cov.START_DATE <= GETDATE()
									AND cov.END_DATE > GETDATE()
									AND NOT ATT_PLCY.ICP IS NULL
									AND ATT_PLCY.POLICY_SOURCE IN ( 'OPENBOX' )
									AND sd.SD_ORIG_CURR != 'Not classified at this level'
									AND MAP_ORIGINAL_CURRENCY_WP.START_DATE <= GETDATE()
									AND MAP_ORIGINAL_CURRENCY_WP.END_DATE > GETDATE()

									
									
 --AND mp.PLCY_STAT_NAME = 'Written'
--AND mp.SECT_TYPE='P00001H10AA'
                          GROUP BY  mp.RISK_LOC_CTRY_CD,
						  mp.RISK_LOC_CTRY_NAME,
						  mp.PLCY_STAT_NAME ,
									sd.SD_ORIG_CURR ,
                                    mp.PLCY_NBR ,
                                    mp.PLCY_NAME ,
                                    mp.INCEPT__1 ,
                                    mp.EXP__1 ,
                                    mp.PLCY_PROD_DEPT_NAME ,
                                    mp.PLCY_LOB_NAME ,
                                    mp.ASSRD_LEGAL_NM ,
                                    mp.BRKR_LEGAL_NM ,
                                    MAP_ORIGINAL_CURRENCY_WP.ORIG_CURR_CD ,
                                    MAP_ORIGINAL_CURRENCY_WP.ORIG_CURR_NAME ,
                                    rs.FINANCIALS_EXCHANGE_RATE ,
                                    mp.PLCY_PROD_DEPT_CD ,
                                    
                                    mp.UW__1,
                                    ATT_PLCY.LLOYDS_LEADER2_DESC ,
                                    ATT_PLCY.LLOYDS_LEADER1_DESC ,
                                    mp.PLCY_PUC_CD ,
                                    mp.PLCY_PUC_NAME ,
                                    mp.BRKR_CTRY ,
                                    mp.ASSRD_NAIC ,
                                    mp.BRANCH_NAME ,
                                    mp.UW_NAME ,
                                    mp.SECT_TYPE ,
                                    mp.SECT_STAT ,
                                    mp.PLCY_PROD_GRP_NAME ,
                                    
                                    mp.LOB_CD ,
                                    mp.LOB_NAME ,
                                    mp.PLCY_TYPE_CD ,
                                    mp.PLCY_TYPE_NAME ,
                                    mp.PLCY_PROD_GRP_CD ,
                                    mp.PLCY_PROD_DEPT_CD ,
                                    rs.PLCY_ORIG_CURR_CD ,
                                    ATT_PLCY.PLCY_CURR_CD ,
                                    mp.MSTR_PLCY_CD_2 ,
                                    rs.COMBINED_RATIO,
									mp.UW__1,
									pf.lTypeOfMasterPolicyKey,
									case when mp.RENEW_BUS_NAME ='New Business' then 'New' else mp.RENEW_BUS_NAME end,
									case when mp.REASSRD_NAME='Uncoded' then null else mp.REASSRD_NAME end,
									mp.BRKR_CD
                        ) t1


        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
                ( BusinessType ,
                  PolicyNumber ,
                  PolicyStatus ,
                  PolicySectionDetailCode ,
                  SectionReference ,
                  SectionStatus ,
                  InceptionDate ,
                  ExpiryDate ,
                  ActiveDate ,
                  BrokerCompany ,
                  AssuredCompany ,
                  ProductGroup ,
                  Department ,
                  Branch ,
                  LloydsLeader1Description ,
                  LloydsLeader2Description ,
                  PUCCode ,
                  PUC ,
                  Underwriter ,
                  WrittenLinePercent ,
                  EstimatedLinePercent ,
                  SignedLinePercent ,
                  OriginalCurrencyCode ,
                  Written_Premium_USD ,
                  Written_Premium_Original ,
                  Written_Premium_Net_USD ,
                  Written_Premium_Net_Original ,
                  Ceding_Commission_USD ,
                  Ceding_Commission_Original ,
                  Gross_Brokerage_USD ,
                  Gross_Brokerage_Original ,
                  Miscellaneous_Expenses_USD ,
                  Miscellaneous_Expenses_Original ,
                  Net_Brokerage_USD ,
                  Net_Brokerage_Original ,
                  Survey_Fees_USD ,
                  Survey_Fees_Original ,
                  Tax_USD ,
                  Tax_Original ,
                  Engineering_Fees_USD ,
                  Engineering_Fees_Original ,
                  Brokerage_USD ,
                  Brokerage_Original ,
                  Commission_USD ,
                  Commission_Original ,
                  Written_Premium_USD_100Percent ,
                  Written_Premium_Original_100Percent ,
                  Written_Premium_Net_USD_100Percent ,
                  Written_Premium_Net_Original_100Percent ,
                  Ceding_Commission_USD_100Percent ,
                  Ceding_Commission_Original_100Percent ,
                  Gross_Brokerage_USD_100Percent ,
                  Gross_Brokerage_Original_100Percent ,
                  Miscellaneous_Expenses_USD_100Percent ,
                  Miscellaneous_Expenses_Original_100Percent ,
                  Net_Brokerage_USD_100Percent ,
                  Net_Brokerage_Original_100Percent ,
                  Survey_Fees_USD_100Percent ,
                  Survey_Fees_Original_100Percent ,
                  Tax_USD_100Percent ,
                  Tax_Original_100Percent ,
                  Engineering_Fees_USD_100Percent ,
                  Engineering_Fees_Original_100Percent ,
                  Brokerage_USD_100Percent ,
                  Brokerage_Original_100Percent ,
                  Commission_USD_100Percent ,
                  Commission_Original_100Percent ,
                  Written_Premium_USD_Signed ,
                  Written_Premium_Original_Signed ,
                  Written_Premium_Net_USD_Signed ,
                  Written_Premium_Net_Original_Signed ,
                  Ceding_Commission_USD_Signed ,
                  Ceding_Commission_Original_Signed ,
                  Gross_Brokerage_USD_Signed ,
                  Gross_Brokerage_Original_Signed ,
                  Miscellaneous_Expenses_USD_Signed ,
                  Miscellaneous_Expenses_Original_Signed ,
                  Net_Brokerage_USD_Signed ,
                  Net_Brokerage_Original_Signed ,
                  Survey_Fees_USD_Signed ,
                  Survey_Fees_Original_Signed ,
                  Tax_USD_Signed ,
                  Tax_Original_Signed ,
                  Engineering_Fees_USD_Signed ,
                  Engineering_Fees_Original_Signed ,
                  Brokerage_USD_Signed ,
                  Brokerage_Original_Signed ,
                  Commission_USD_Signed ,
                  Commission_Original_Signed ,
                  Written_Premium_USD_Reporting ,
                  Written_Premium_Original_Reporting ,
                  Written_Premium_Net_USD_Reporting ,
                  Written_Premium_Net_Original_Reporting ,
                  Ceding_Commission_USD_Reporting ,
                  Ceding_Commission_Original_Reporting ,
                  Gross_Brokerage_USD_Reporting ,
                  Gross_Brokerage_Original_Reporting ,
                  Miscellaneous_Expenses_USD_Reporting ,
                  Miscellaneous_Expenses_Original_Reporting ,
                  Net_Brokerage_USD_Reporting ,
                  Net_Brokerage_Original_Reporting ,
                  Survey_Fees_USD_Reporting ,
                  Survey_Fees_Original_Reporting ,
                  Tax_USD_Reporting ,
                  Tax_Original_Reporting ,
                  Engineering_Fees_USD_Reporting ,
                  Engineering_Fees_Original_Reporting ,
                  Brokerage_USD_Reporting ,
                  Brokerage_Original_Reporting ,
                  Commission_USD_Reporting ,
                  Commission_Original_Reporting ,
                  AssuredRegionCode ,
                  AssuredRegionName ,
                  AssuredCountryCode ,
                  AssuredCountryName ,
                  AssuredStateCode ,
                  AssuredStateName ,
                  RiskLocationRegionCode ,
                  RiskLocationRegionName ,
                  RiskLocationCountryCode ,
                  RiskLocationCountryName ,
                  RiskLocationStateCode ,
                  RiskLocationStateName ,
                  LineOfBusinessCode ,
                  LineOfBusinessName ,
                  PolicyTypeCode ,
                  PolicyTypeName ,
                  UMR ,
                  LloydsPolicyTypeCode ,
                  RiskCode ,
                  ProductGroupCode ,
                  DepartmentCode ,
                  COB ,
                  LloydsLeader ,
                  ReportingROE ,
                  LloydsCountryCode ,
                  ReturnPremiumCCY ,
                  BrokerCode ,
                  YOA ,
                  Class ,
                  SingleRiskFlag ,
                  DistributionChannel ,
                  SettlementCurrency ,
                  SettlementExchangeDifference ,
                  FILCode ,
                  FILCode2 ,
                  FILCode4 ,
                  BenchmarkPrice ,
                  SIF_OIF ,
                  ReturnPremiumROE ,
                  BrokerOrderPct ,
                  PolicyPremiumCurrency ,
                  PolicyPremiumROE ,
                  Written_Premium_Policy_100Percent ,
                  Written_Premium_Net_Policy_100Percent ,
                  Written_Premium_Policy ,
                  Written_Premium_Net_Policy ,
                  Written_Premium_Policy_Signed ,
                  Written_Premium_Net_Policy_Signed ,
                  Written_Premium_Policy_Reporting ,
                  Written_Premium_Net_Policy_Reporting ,
                  PolicyLimitCurrency ,
                  PolicyLimitOrig ,
                  PolicyLimitUSD ,
                  PolicyLimitROE ,
                  PolicyExcessOrig ,
                  PolicyExcessUSD ,
                  PolicyExposureOrig_Reporting ,
                  PolicyExposureUSD_Reporting ,
                  ActualSignedLinePercent ,
                  TIVCCY ,
                  TIVROE ,
                  TIVOrig ,
                  TIVUSD ,
                  Written_Premium_Return_Reporting ,
                  Written_Premium_Net_Return_Reporting ,
                  Written_Premium_AcquisitionCost_Return_Reporting ,
                  SignedLinePercentReporting ,
                  Written_Premium_Return_Reporting_100Percent ,
                  Written_Premium_Net_Return_Reporting_100Percent ,
                  Written_Premium_Net_CNV_Reporting ,
                  Written_Premium_CNV_Reporting ,
                  Written_Premium_CNV_Reporting_100Percent ,
                  CessionPercentage ,
                  ReturnSettlementROE ,
                  SettlementExchangeDifference_Return_Reporting ,
                  SettlementExchangeDifference_CNV_Reporting ,
                  ReturnSettlementCCY ,
                  DeductionPct ,
                  AccountingPeriod ,
                  PolicyRiskLocationCountryName ,
                  PolicyLloydsCountryCode ,
                  PredictedSettlementCCY ,
                  PredictedSettlementROE ,
                  T2Code ,
                  T9Code ,
                  TrustFundCode ,
                  TrustFundName ,
                  SettlementROE_Signed ,
                  PolicyExposureOrig ,
                  PolicyExposureUSD ,
                  PolicyExposureOrig_Signed ,
                  PolicyExposureUSD_Signed ,
                  SegmentalClassFlag ,
                  SegmentalClass ,
                  SegmentalClassFlagKey ,
                  PolicySigningStatus ,
                  PremiumWarrantyFlag ,
                  PremiumWarrantyCode ,
                  PremiumWarrantyDesc ,
                  ActualBenchmarkLossRatioPercent ,
                  COBBusinessPlanLossRatioPercent ,
				  COBBusinessPlanGrossLossRatioPercent ,
                  CashNetSettlement ,
                  Combined_Ratio ,
                  TypeOfExclusionQualifier ,  --AR#1258
                  TypeOfTerrorismArrangement ,  --AR#1258
                  BTRIAEXCLUDED , --AR#1258                  
				  CoverholderPIN,
				  renewaltype,
				  reassuredname
                )
                SELECT  BusinessType ,
                        PolicyNumber ,
                        PolicyStatus ,
                        PolicySectionDetailCode ,
                        SectionReference ,
                        SectionStatus ,
                        InceptionDate ,
                        ExpiryDate ,
                        ActiveDate ,
                        BrokerCompany ,
                        AssuredCompany ,
                        ProductGroup ,
                        Department ,
                        Branch ,
                        LloydsLeader1Description ,
                        LloydsLeader2Description ,
                        PUCCode ,
                        PUC ,
                        Underwriter ,
                        WrittenLinePercent ,
                        EstimatedLinePercent ,
                        SignedLinePercent ,
                        OriginalCurrencyCode ,
                        Written_Premium_USD ,
                        Written_Premium_Original ,
                        Written_Premium_Net_USD ,
                        Written_Premium_Net_Original ,
                        Ceding_Commission_USD ,
                        Ceding_Commission_Original ,
                        Gross_Brokerage_USD ,
                        Gross_Brokerage_Original ,
                        Miscellaneous_Expenses_USD ,
                        Miscellaneous_Expenses_Original ,
                        Net_Brokerage_USD ,
                        Net_Brokerage_Original ,
                        Survey_Fees_USD ,
                        Survey_Fees_Original ,
                        Tax_USD ,
                        Tax_Original ,
                        Engineering_Fees_USD ,
                        Engineering_Fees_Original ,
                        Brokerage_USD ,
                        Brokerage_Original ,
                        Commission_USD ,
                        Commission_Original ,
                        Written_Premium_USD_100Percent ,
                        Written_Premium_Original_100Percent ,
                        Written_Premium_Net_USD_100Percent ,
                        Written_Premium_Net_Original_100Percent ,
                        Ceding_Commission_USD_100Percent ,
                        Ceding_Commission_Original_100Percent ,
                        Gross_Brokerage_USD_100Percent ,
                        Gross_Brokerage_Original_100Percent ,
                        Miscellaneous_Expenses_USD_100Percent ,
                        Miscellaneous_Expenses_Original_100Percent ,
                        Net_Brokerage_USD_100Percent ,
                        Net_Brokerage_Original_100Percent ,
                        Survey_Fees_USD_100Percent ,
                        Survey_Fees_Original_100Percent ,
                        Tax_USD_100Percent ,
                        Tax_Original_100Percent ,
                        Engineering_Fees_USD_100Percent ,
                        Engineering_Fees_Original_100Percent ,
                        Brokerage_USD_100Percent ,
                        Brokerage_Original_100Percent ,
                        Commission_USD_100Percent ,
                        Commission_Original_100Percent ,
                        Written_Premium_USD_Signed ,
                        Written_Premium_Original_Signed ,
                        Written_Premium_USD_Net_Signed ,
                        Written_Premium_Original_Net_Signed ,
                        Ceding_Commission_USD_Signed ,
                        Ceding_Commission_Original_Signed ,
                        Gross_Brokerage_USD_Signed ,
                        Gross_Brokerage_Original_Signed ,
                        Miscellaneous_Expenses_USD_Signed ,
                        Miscellaneous_Expenses_Original_Signed ,
                        Net_Brokerage_USD_Signed ,
                        Net_Brokerage_Original_Signed ,
                        Survey_Fees_USD_Signed ,
                        Survey_Fees_Original_Signed ,
                        Tax_USD_Signed ,
                        Tax_Original_Signed ,
                        Engineering_Fees_USD_Signed ,
                        Engineering_Fees_Original_Signed ,
                        Brokerage_USD_Signed ,
                        Brokerage_Original_Signed ,
                        Commission_USD_Signed ,
                        Commission_Original_Signed ,
                        Written_Premium_USD_Reporting ,
                        Written_Premium_Original_Reporting ,
                        Written_Premium_Net_USD_Reporting ,
                        Written_Premium_Net_Original_Reporting ,
                        Ceding_Commission_USD_Reporting ,
                        Ceding_Commission_Original_Reporting ,
                        Gross_Brokerage_USD_Reporting ,
                        Gross_Brokerage_Original_Reporting ,
                        Miscellaneous_Expenses_USD_Reporting ,
                        Miscellaneous_Expenses_Original_Reporting ,
                        Net_Brokerage_USD_Reporting ,
                        Net_Brokerage_Original_Reporting ,
                        Survey_Fees_USD_Reporting ,
                        Survey_Fees_Original_Reporting ,
                        Tax_USD_Reporting ,
                        Tax_Original_Reporting ,
                        Engineering_Fees_USD_Reporting ,
                        Engineering_Fees_Original_Reporting ,
                        Brokerage_USD_Reporting ,
                        Brokerage_Original_Reporting ,
                        Commission_USD_Reporting ,
                        Commission_Original_Reporting ,
                        AssuredRegionCode ,
                        AssuredRegionName ,
                        AssuredCountryCode ,
                        AssuredCountryName ,
                        AssuredStateCode ,
                        AssuredStateName ,
                        RiskLocationRegionCode ,
                        RiskLocationRegionName ,
                        RiskLocationCountryCode ,
                        RiskLocationCountryName ,
                        RiskLocationStateCode ,
                        RiskLocationStateName ,
                        LineOfBusinessCode ,
                        LineOfBusinessName ,
                        PolicyTypeCode ,
                        PolicyTypeName ,
                        UMR ,
                        LloydsPolicyTypeCode ,
                        RiskCode ,
                        ProductGroupCode ,
                        DepartmentCode ,
                        COB ,
                        LloydsLeader ,
                        ReportingROE ,
                        LloydsCountryCode ,
                        ReturnPremiumCCY ,
                        BrokerCode ,
                        YOA ,
                        Class ,
                        SingleRiskFlag ,
                        DistributionChannel ,
                        SettlementCurrency ,
                        SettlementExchangeDifference ,
                        FILCode ,
                        FILCode2 ,
                        FILCode4 ,
                        BenchmarkPrice ,
                        SIF_OIF ,
                        ReturnPremiumROE ,
                        BrokerOrderPct ,
                        PolicyPremiumCurrency ,
                        PolicyPremiumROE ,
                        Written_Premium_Policy_100Percent ,
                        Written_Premium_Net_Policy_100Percent ,
                        Written_Premium_Policy ,
                        Written_Premium_Net_Policy ,
                        Written_Premium_Policy_Signed ,
                        Written_Premium_Net_Policy_Signed ,
                        Written_Premium_Policy_Reporting ,
                        Written_Premium_Net_Policy_Reporting ,
                        PolicyLimitCurrency ,
                        PolicyLimitOrig ,
                        PolicyLimitUSD ,
                        PolicyLimitROE ,
                        PolicyExcessOrig ,
                        PolicyExcessUSD ,
                        PolicyExposureOrig_Reporting ,
                        PolicyExposureUSD_Reporting ,
                        ActualSignedLinePercent ,
                        TIVCCY ,
                        TIVROE ,
                        TIVOrig ,
                        TIVUSD ,
                        Written_Premium_Return_Reporting ,
                        Written_Premium_Net_Return_Reporting ,
                        Written_Premium_AcquisitionCost_Return_Reporting ,
                        SignedLinePercentReporting ,
                        Written_Premium_Return_Reporting_100Percent ,
                        Written_Premium_Net_Return_Reporting_100Percent ,
                        Written_Premium_Net_CNV_Reporting ,
                        Written_Premium_CNV_Reporting ,
                        Written_Premium_CNV_Reporting_100Percent ,
                        CessionPercentage ,
                        ReturnSettlementROE ,
                        SettlementExchangeDifference_Return_Reporting ,
                        SettlementExchangeDifference_CNV_Reporting ,
                        ReturnSettlementCCY ,
                        DeductionPct ,
                        AccountingPeriod ,
                        PolicyRiskLocationCountryName ,
                        PolicyLloydsCountryCode ,
                        PredictedSettlementCCY ,
                        PredictedSettlementROE ,
                        T2Code ,
                        T9Code ,
                        TrustFundCode ,
                        TrustFundName ,
                        SettlementROE_Signed ,
                        PolicyExposureOrig ,
                        PolicyExposureUSD ,
                        PolicyExposureOrig_Signed ,
                        PolicyExposureUSD_Signed ,
                        SegmentalClassFlag ,
                        SegmentalClass ,
                        SegmentalClassFlagKey ,
                        PolicySigningStatus ,
                        PremiumWarrantyFlag ,
                        PremiumWarrantyCode ,
                        PremiumWarrantyDesc ,
                        ActualBenchmarkLossRatioPercent ,
                        COBBusinessPlanLossRatioPercent ,
						null as COBBusinessPlanGrossLossRatioPercent ,
                        CashNetSettlement ,
                        CAST(0 AS DECIMAL(18, 2)) AS Combined_Ratio ,
                        NULL AS TypeOfExclusionQualifier ,  --AR#1258
                        NULL AS TypeOfTerrorismArrangement ,  --AR#1258
                        NULL AS BTRIAEXCLUDED , --AR#1258
						NULL AS CoverholderPIN,
						renewaltype,
						reassuredname
                FROM    edw_Staging.dbo.tbl_staging_lookup_lloyds_genius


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

        SET @v_user_message = 'Error: Loading LOOKUP_LLOYDS_OPENBOX from tbl_staging_lookup_lloyds_genius between '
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



