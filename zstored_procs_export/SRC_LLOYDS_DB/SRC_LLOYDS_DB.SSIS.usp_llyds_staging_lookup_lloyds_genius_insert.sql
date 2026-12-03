-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_staging_lookup_lloyds_genius_insert


CREATE PROCEDURE [SSIS].[usp_llyds_staging_lookup_lloyds_genius_insert] 
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_llyds_staging_lookup_lloyds_genius_insert as select
	**		Desc:	Populate table tbl_staging_lookup_lloyds_genius
	**		Tables:  
	**			lloyds.tbl_staging_lookup_lloyds_genius
	**	 	
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------

	**		05/09/2017	xxx				Added LLYBDA
	**		2021-06-08  Gray Eastaugh	Changed table joins to use EDW2 tables	
	******************************************************************************/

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
			
        TRUNCATE TABLE edw_Staging.dbo.tbl_staging_lookup_lloyds_genius
			
        INSERT  INTO edw_Staging.dbo.tbl_staging_lookup_lloyds_genius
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
                  CashNetSettlement,
				  renewaltype,
				  reassuredname
                )
                    
                SELECT
                        
                        'Direct' AS BusinessType ,
                        mp.PLCY_NBR AS PolicyNumber ,
                        mp.PLCY_STAT_NAME AS PolicyStatus ,
                        mp.MSTR_PLCY_CD_2 AS PolicySectionDetailCode ,
                        mp.MSTR_PLCY_CD_2 AS SectionReference ,
                        mp.SECT_STAT AS SectionStatus ,
                        mp.INCEPT__1 AS InceptionDate ,
                        mp.EXP__1 AS ExpiryDate ,
				                MIN(mt.K2PERIOD_OF_TIME) AS ActiveDate ,
                        mp.BRKR_LEGAL_NM AS BrokerCompany ,
                        mp.ASSRD_LEGAL_NM AS AssuredCompany ,
                        mp.PLCY_PROD_GRP_NAME AS ProductGroup ,
                        mp.PLCY_PROD_DEPT_NAME AS Department ,
                        mp.BRANCH_NAME AS Branch ,
                        NULL AS LloydsLeader1Description ,
                        NULL AS LloydsLeader2Description ,
                        mp.PLCY_PUC_CD AS PUCCode ,
                        mp.PLCY_PUC_NAME AS PUC ,
                        mp.UW_NAME AS Underwriter ,
                        100 AS WrittenLinePercent ,
                        100 AS EstimatedLinePercent ,
                        100 AS SignedLinePercent ,
                        MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD AS OriginalCurrencyCode ,
                        SUM(rsd.PREMIUMUSD) AS Written_Premium_USD ,
                        SUM(rsd.PREMIUM) AS Written_Premium_Original ,
                        SUM(rsd.NETPREMIUMUSD) AS Written_Premium_Net_USD ,
                        SUM(rsd.NETPREMIUM) AS Written_Premium_Net_Original ,
                        0 AS Ceding_Commission_USD ,
                        0 AS Ceding_Commission_Original ,
                        SUM(rsd.BROKERAGEUSD) AS Gross_Brokerage_USD ,
                        SUM(rsd.BROKERAGE) AS Gross_Brokerage_Original ,
                        SUM(rsd.NETPREMIUMUSD - ( rsd.PREMIUMUSD
                                                  + BROKERAGEUSD
                                                  + INS_TX_DED_USD
                                                  + COMMISSIONUSD )) AS Miscellaneous_Expenses_USD ,
                        SUM(rsd.NETPREMIUM - ( rsd.PREMIUM + BROKERAGE
                                               + INS_TX_DED_ORIG + COMMISION )) AS Miscellaneous_Expenses_Original ,
                        0 AS Net_Brokerage_USD ,
                        0 AS Net_Brokerage_Original ,
                        0 AS Survey_Fees_USD ,
                        0 AS Survey_Fees_Original ,
                        SUM(rsd.INS_TX_DED_USD) AS Tax_USD ,
                        SUM(rsd.INS_TX_DED_ORIG) AS Tax_Original ,
                        0 AS Engineering_Fees_USD ,
                        0 AS Engineering_Fees_Original ,
                        SUM(rsd.BROKERAGEUSD) AS Brokerage_USD ,
                        SUM(rsd.BROKERAGE) AS Brokerage_Original ,
                        SUM(rsd.COMMISSIONUSD) AS Commission_USD ,
                        SUM(rsd.COMMISION) AS Commission_Original ,
                        0 AS Written_Premium_USD_100Percent ,
                        0 AS Written_Premium_Original_100Percent ,
                        0 AS Written_Premium_Net_USD_100Percent ,
                        0 AS Written_Premium_Net_Original_100Percent ,
                        0 AS Ceding_Commission_USD_100Percent ,
                        0 AS Ceding_Commission_Original_100Percent ,
                        0 AS Gross_Brokerage_USD_100Percent ,
                        0 AS Gross_Brokerage_Original_100Percent ,
                        0 AS Miscellaneous_Expenses_USD_100Percent ,
                        0 AS Miscellaneous_Expenses_Original_100Percent ,
                        0 AS Net_Brokerage_USD_100Percent ,
                        0 AS Net_Brokerage_Original_100Percent ,
                        0 AS Survey_Fees_USD_100Percent ,
                        0 AS Survey_Fees_Original_100Percent ,
                        0 AS Tax_USD_100Percent ,
                        0 AS Tax_Original_100Percent ,
                        0 AS Engineering_Fees_USD_100Percent ,
                        0 AS Engineering_Fees_Original_100Percent ,
                        0 AS Brokerage_USD_100Percent ,
                        0 AS Brokerage_Original_100Percent ,
                        0 AS Commission_USD_100Percent ,
                        0 AS Commission_Original_100Percent ,
                        SUM(rsd.PREMIUMUSD) AS Written_Premium_USD_Signed ,
                        SUM(rsd.PREMIUM) AS Written_Premium_Original_Signed ,
                        SUM(rsd.NETPREMIUMUSD) AS Written_Premium_USD_Net_Signed ,
                        SUM(rsd.NETPREMIUM) AS Written_Premium_Original_Net_Signed ,
                        SUM(rsd.CEDING_COMMISSION_USD) AS Ceding_Commission_USD_Signed ,
                        SUM(rsd.CEDING_COMMISSION) AS Ceding_Commission_Original_Signed ,
                        SUM(rsd.BROKERAGEUSD) AS Gross_Brokerage_USD_Signed ,
                        SUM(rsd.BROKERAGE) AS Gross_Brokerage_Original_Signed ,
                        SUM(rsd.NETPREMIUMUSD - ( rsd.PREMIUMUSD
                                                  + BROKERAGEUSD
                                                  + INS_TX_DED_USD
                                                  + COMMISSIONUSD )) AS Miscellaneous_Expenses_USD_Signed ,
                        SUM(rsd.NETPREMIUM - ( rsd.PREMIUM + BROKERAGE
                                               + INS_TX_DED_ORIG + COMMISION )) AS Miscellaneous_Expenses_Original_Signed ,
                        0 AS Net_Brokerage_USD_Signed ,
                        0 AS Net_Brokerage_Original_Signed ,
                        0 AS Survey_Fees_USD_Signed ,
                        0 AS Survey_Fees_Original_Signed ,
                        SUM(rsd.INS_TX_DED_USD) AS Tax_USD_Signed ,
                        SUM(rsd.INS_TX_DED_ORIG) AS Tax_Original_Signed ,
                        0 AS Engineering_Fees_USD_Signed ,
                        0 AS Engineering_Fees_Original_Signed ,
                        SUM(rsd.BROKERAGEUSD) AS Brokerage_USD_Signed ,
                        SUM(rsd.BROKERAGE) AS Brokerage_Original_Signed ,
                        SUM(rsd.COMMISSIONUSD) AS Commission_USD_Signed ,
                        SUM(rsd.COMMISION) AS Commission_Original_Signed ,
                        SUM(rsd.PREMIUMUSD) AS Written_Premium_USD_Reporting ,
                        SUM(rsd.PREMIUM) AS Written_Premium_Original_Reporting ,
                        SUM(rsd.NETPREMIUMUSD) AS Written_Premium_Net_USD_Reporting ,
                        SUM(rsd.NETPREMIUM) AS Written_Premium_Net_Original_Reporting ,
                        SUM(rsd.CEDING_COMMISSION_USD) AS Ceding_Commission_USD_Reporting ,
                        SUM(rsd.CEDING_COMMISSION) AS Ceding_Commission_Original_Reporting ,
                        SUM(rsd.BROKERAGEUSD) AS Gross_Brokerage_USD_Reporting ,
                        SUM(rsd.BROKERAGE) AS Gross_Brokerage_Original_Reporting ,
                        SUM(rsd.NETPREMIUMUSD - ( rsd.PREMIUMUSD
                                                  + BROKERAGEUSD
                                                  + INS_TX_DED_USD
                                                  + COMMISSIONUSD )) AS Miscellaneous_Expenses_USD_Reporting ,
                        SUM(rsd.NETPREMIUM - ( rsd.PREMIUM + BROKERAGE
                                               + INS_TX_DED_ORIG + COMMISION )) AS Miscellaneous_Expenses_Original_Reporting ,
                        0 AS Net_Brokerage_USD_Reporting ,
                        0 AS Net_Brokerage_Original_Reporting ,
                        0 AS Survey_Fees_USD_Reporting ,
                        0 AS Survey_Fees_Original_Reporting ,
                        SUM(rsd.INS_TX_DED_USD) AS Tax_USD_Reporting ,
                        SUM(rsd.INS_TX_DED_ORIG) AS Tax_Original_Reporting ,
                        0 AS Engineering_Fees_USD_Reporting ,
                        0 AS Engineering_Fees_Original_Reporting ,
                        SUM(rsd.BROKERAGEUSD) AS Brokerage_USD_Reporting ,
                        SUM(rsd.BROKERAGE) AS Brokerage_Original_Reporting ,
                        SUM(rsd.COMMISSIONUSD) AS Commission_USD_Reporting ,
                        SUM(rsd.COMMISION) AS Commission_Original_Reporting ,
                        mp.ASSRD_REG AS AssuredRegionCode ,
                        mp.ASSRD_REG AS AssuredRegionName ,
                        mp.ASSRD_CTRY AS AssuredCountryCode ,
                        mp.ASSRD_CTRY AS AssuredCountryName ,
                        mp.ASSRD_ST AS AssuredStateCode,
                        mp.ASSRD_ST AS AssuredStateName ,
                        mp.RISK_LOC_REG_CD AS RiskLocationRegionCode ,
                        mp.RISK_LOC_REG_NAME AS RiskLocationRegionName ,
                        mp.RISK_LOC_CTRY_CD AS RiskLocationCountryCode ,
                        mp.RISK_LOC_CTRY_NAME AS RiskLocationCountryName ,
                        mp.RISK_LOC_ST_CD AS RiskLocationStateCode ,
                        mp.RISK_LOC_ST_NAME AS RiskLocationStateName ,
                        mp.LOB_CD AS LineOfBusinessCode ,
                        mp.LOB_NAME AS LineOfBusinessName ,
                        mp.PLCY_TYPE_CD AS PolicyTypeCode ,
                        mp.PLCY_TYPE_NAME AS PolicyTypeName ,
                        CONVERT(VARCHAR(50), NULL) AS UMR,
                        NULL AS LloydsPolicyTypeCode ,
                        NULL AS RiskCode ,
                        mp.PLCY_PROD_GRP_CD AS ProductGroupCode ,
                        mp.PLCY_PROD_DEPT_CD AS DepartmentCode ,
                        NULL AS COB ,
                        'N/A' AS LloydsLeader ,
                        CONVERT(DECIMAL(38, 2), NULL) AS ReportingROE ,
                        NULL AS LloydsCountryCode ,
                        NULL AS ReturnPremiumCCY ,
                        mp.BRKR_CD AS BrokerCode ,
                        mp.UW__1 AS YOA ,
                        NULL AS Class ,
                        'Y' AS SingleRiskFlag ,
                        case mp.BRANCH_CD when 'snglyd' then 'ASIA' else 'LNDN' end AS DistributionChannel ,
                        min(NULLIF(MAP_WOFF_SETTL_CURR.ORIG_CURR_CD, '-9999')) AS SettlementCurrency ,
                        0 AS SettlementExchangeDifference ,
                        CONVERT(VARCHAR(10), 'N/A') AS FILCode ,
                        'N/A' AS FILCode2 ,
                        'N/A' AS FILCode4 ,
                        CONVERT(VARCHAR, 'N/C') AS BenchmarkPrice ,
                        xx.SIF_OIF ,
                        0 AS ReturnPremiumROE ,
                        100 AS BrokerOrderPct ,
                        NULL AS PolicyPremiumCurrency ,
                        0 AS PolicyPremiumROE ,
                        0 AS Written_Premium_Policy_100Percent ,
                        0 AS Written_Premium_Net_Policy_100Percent ,
                        0 AS Written_Premium_Policy ,
                        0 AS Written_Premium_Net_Policy ,
                        0 AS Written_Premium_Policy_Signed ,
                        0 AS Written_Premium_Net_Policy_Signed ,
                        0 AS Written_Premium_Policy_Reporting ,
                        0 AS Written_Premium_Net_Policy_Reporting ,
                        CAST(NULL AS VARCHAR(10)) AS PolicyLimitCurrency ,
                        NULL AS PolicyLimitOrig ,
                        NULL AS PolicyLimitUSD ,
                        CAST(NULL AS DECIMAL(18, 7)) AS PolicyLimitROE ,
                        NULL AS PolicyExcessOrig ,
                        NULL AS PolicyExcessUSD ,
                        NULL AS PolicyExposureOrig_Reporting ,
                        NULL AS PolicyExposureUSD_Reporting ,
                        NULL AS ActualSignedLinePercent ,
                        CONVERT(VARCHAR(10), SD.SD_ORIG_CURR) AS TIVCCY ,
                        ISNULL(SD.TIV_EXCH_RT, 0) AS TIVROE ,
                        ISNULL(SD.TIV, 0) AS TIVOrig ,
                        ISNULL(SD.TIV * SD.TIV_EXCH_RT, 0) AS TIVUSD ,
                        0 AS Written_Premium_Return_Reporting ,
                        0 AS Written_Premium_Net_Return_Reporting ,
                        0 AS Written_Premium_AcquisitionCost_Return_Reporting ,
                        0 AS SignedLinePercentReporting ,
                        0 AS Written_Premium_Return_Reporting_100Percent ,
                        0 AS Written_Premium_Net_Return_Reporting_100Percent ,
                        0 AS Written_Premium_Net_CNV_Reporting ,
                        0 AS Written_Premium_CNV_Reporting ,
                        0 AS Written_Premium_CNV_Reporting_100Percent ,
                        0 AS CessionPercentage ,
                        0 AS ReturnSettlementROE ,
                        0 AS SettlementExchangeDifference_Return_Reporting ,
                        0 AS SettlementExchangeDifference_CNV_Reporting ,
                        NULL AS ReturnSettlementCCY ,
                        0 AS DeductionPct ,
						            REPLACE(MIN(mt.MONTH_CODE),'M','/') AS AccountingPeriod, 
                        NULL AS PolicyRiskLocationCountryName ,
                        NULL AS PolicyLloydsCountryCode ,
                        NULL AS PredictedSettlementCCY ,
                        0 AS PredictedSettlementROE ,
                        NULL AS T2Code ,
                        NULL AS T9Code ,
                        NULL AS TrustFundCode ,
                        NULL AS TrustFundName ,
                        0 AS SettlementROE_Signed ,
                        NULL AS PolicyExposureOrig ,
                        NULL AS PolicyExposureUSD ,
                        NULL AS PolicyExposureOrig_Signed ,
                        NULL AS PolicyExposureUSD_Signed ,
                        NULL AS SegmentalClassFlag ,
                        NULL AS SegmentalClass ,
                        NULL AS SegmentalClassFlagKey ,
                        NULL AS PolicySigningStatus ,
                        'N' AS PremiumWarrantyFlag ,
                        NULL AS PremiumWarrantyCode ,
                        NULL AS PremiumWarrantyDesc ,
                        NULL AS ActualBenchmarkLossRatioPercent ,
                        NULL AS COBBusinessPlanLossRatioPercent ,
                        0 AS CashNetSettlement,
						case when mp.RENEW_BUS_NAME ='New Business' then 'New' else mp.RENEW_BUS_NAME end as renewaltype,
						case when mp.REASSRD_NAME='Uncoded' then null else mp.REASSRD_NAME end as REASSRD_NAME
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp --map policy
                        JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd --section detail
	                        ON mp.PLCY_SECT_DET = sd.BE_ID
                        JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rsd --underwriting
		                    ON mp.BE_ID = rsd.DIRECT_MSTR_PLCY_OID
                        JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIGINAL_CURRENCY ---get original currency 
			                ON MAP_ORIGINAL_CURRENCY.BE_ID = rsd.ORIG_ORIG_CURR_OID
                        JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_WOFF_SETTL_CURR --settlement currency
                        ON MAP_WOFF_SETTL_CURR.BE_ID = rsd.SETTLEMENT_ORIG_CURR_OID
                        JOIN EDW_PREPROD.dbo.MAP_TIME mt ON mt.DAY_ <> '$NOOID'
                                                            AND rsd.ENTRY_DATE_DAY__OID = mt.BE_ID
                        left outer JOIN EDW_STAGING.dbo.MAP_POLICY_SIF_OIF xx ON xx.PolicyNumber = mp.PLCY_NBR
						join EDW_PREPROD.dbo.MAP_TIME MAP_TIME_ACCOUNTINGPERIOD on rsd.ACCOUNTING_PERIOD_MONTH__ = MAP_TIME_ACCOUNTINGPERIOD.BE_ID

                WHERE   mp.POLICY_SOURCE = 'GENIUS'---only genius
                        AND mp.PLCY_REC_TYPE_NAME = 'Policy'---only insert policy records
                        AND mp.BRANCH_CD in ('snglyd','LLYSING','LLYMIA', 'LLYBDA')--branch 
                        AND mp.INCEPT__1 >= {ts '2010-01-01 00:00:00.000'} ---inception date criterion
                        AND rsd.CLM_SECT_OID = '10783162'---exclude claim records
                        AND rsd.CEDED_MSTR_PLCY_OID = '9033237' --exclude ceded records
						AND MAP_TIME_ACCOUNTINGPERIOD.k1period_of_time <= @vdt_accounting_date
						AND MAP_TIME_ACCOUNTINGPERIOD.MONTH_ <> '$NOOID'
						AND MAP_TIME_ACCOUNTINGPERIOD.DAY_ = '$NOOID'
                GROUP BY mp.PLCY_NBR ,
                        mp.UW__1,
                        case mp.BRANCH_CD when 'snglyd' then 'ASIA' else 'LNDN' end,
                        mp.PLCY_STAT_NAME ,
                        mp.MSTR_PLCY_CD_2 ,
                        mp.SECT_TYPE ,
                        mp.SECT_STAT ,
                        mp.INCEPT__1 ,
                        mp.EXP__1 ,
                        mp.WRTTN_DT ,
                        mp.BRKR_LEGAL_NM ,
                        mp.ASSRD_LEGAL_NM ,
                        mp.PLCY_PROD_GRP_NAME ,
                        mp.PLCY_PROD_DEPT_NAME ,
                        mp.BRANCH_NAME ,
                        mp.PLCY_PUC_CD ,
                        mp.PLCY_PUC_NAME ,
                        mp.UW_NAME ,
                        MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD ,
                        mp.ASSRD_REG ,
                        mp.ASSRD_CTRY ,
                        mp.ASSRD_ST ,
                        mp.RISK_LOC_REG_CD ,
                        mp.RISK_LOC_REG_NAME ,
                        mp.RISK_LOC_CTRY_CD ,
                        mp.RISK_LOC_CTRY_NAME ,
                        mp.RISK_LOC_ST_CD ,
                        mp.RISK_LOC_ST_NAME ,
                        mp.LOB_CD ,
                        mp.LOB_NAME ,
                        mp.PLCY_TYPE_CD ,
                        mp.PLCY_TYPE_NAME ,
                        mp.PLCY_PROD_GRP_CD ,
                        mp.PLCY_PROD_DEPT_CD ,
                        mp.BRKR_CD ,
                        SD.SD_ORIG_CURR ,
                        ISNULL(SD.TIV_EXCH_RT, 0) ,
                        ISNULL(SD.TIV, 0) ,
                        ISNULL(SD.TIV * SD.TIV_EXCH_RT, 0) ,
                        xx.SIF_OIF,
                        case when mp.RENEW_BUS_NAME ='New Business' then 'New' else mp.RENEW_BUS_NAME end,
                        case when mp.REASSRD_NAME='Uncoded' then null else mp.REASSRD_NAME end 

						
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
                ROLLBACK TRANSACTION ;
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

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

