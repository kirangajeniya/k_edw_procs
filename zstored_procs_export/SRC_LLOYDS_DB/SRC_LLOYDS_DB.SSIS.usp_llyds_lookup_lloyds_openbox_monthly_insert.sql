-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_lloyds_openbox_monthly_insert


CREATE PROCEDURE SSIS.usp_llyds_lookup_lloyds_openbox_monthly_insert
AS /**********************************************************************************
**     Name:    SSIS.usp_llyds_lookup_lloyds_openbox_monthly_insert.sql
**     Desc:    Insert records for the current month end in EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
**     Tables:  
**	 	   
**		   EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
**
**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		08/04/2011	Rohit Motiani   Initial Version
**		08/16/2011	Rohit Motiani   Added if exists before deleting records 
									with additional comments 
		6/26/12	rmm	added distinct, MP failure
		6/30/12 rmm	added where clause, MP failure for duplicate key
		10/02/2012	Simon Assender	Added Combined Ratio
		 10/18/2012 - Tom Pickrell -  Temp fix for duplicate key issue 
		 11/15/2012	Paul Creedon	Removed hacks for duplicate key - underlying problem fixed
**    02/16/2015  Robert Mc Gonigle  Added new fields:
**                                    TypeOfExclusionQualifier
**                                    TypeOfTerrorismArrangement
**                                    BTRIAEXCLUDED
**                                   AccuRev 1258, INC0183240, CCB #4787.	
**		25/06/2015	Kevin Broderick	 Temporarily adding P04455X15C as an exclusion in the 
									ReportingPeriodNumeric delete
		22/03/2016	Kevin Broderick	 Temporary addition of code to add 201603 USD reversal records
									 for policies P03295V15A/B/C as currency has changed to EUR.
		2016-05-12	Kevin Broderick	 Refactor of PC code to inster reversals where sect ref and/or
									 original currency code changes between accounting periods.
		2017-06-02	Kevin Broderick	 Add additional fields from OB source requested in SD-51
**	02/14/2019	  Robert Mc Gonigle Added ClientClassificationTypeDescription, TypeOfElectronicPlacementMethodDescription fields.
**		2020-04-02  Colin Daley		 EDW-4478: Added PrimaryExcess
**		2021-01-07  Chris OToole 	 SD-136850 correct reportingDate
**		2024-01-25  SnGaikwad		 SD-269813 : Added new column PremiumWarrantyDesc. 
**									 Reffered from existing table [EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_OPENBOX] and the column name is [PremiumWarrantyDesc].
**********************************************************************************/




    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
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
        @v_object_name VARCHAR(50);

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 
        
        DECLARE @vs_accounting_period VARCHAR(10) ,
            @vs_cut_off_date VARCHAR(10) ,
            @vdt_current_date DATETIME ,
            @vn_accounting_period INT= 0 ,
            @vdt_accounting_date DATETIME ,
            @vs_sql AS NVARCHAR(4000) ,
            @currentReportingNumeric INT = 0 ,
            @previousReportingNumeric INT = 0;

			/***********************************
			Get currentdate minus the time part
			************************************/
        SELECT  @vdt_current_date = CONVERT(DATETIME, CONVERT(VARCHAR(10), GETDATE(), 101)); ---get current date

        SELECT  @vs_accounting_period = ReportingMonth ,
                @previousReportingNumeric = LEFT(CONVERT(VARCHAR, DATEADD(MONTH,
                                                              -1,
                                                              DATEADD(MONTH,
                                                              DATEDIFF(MONTH,
                                                              0, Closedate), 0)), 112),
                                                 6) ,
                @currentReportingNumeric = LEFT(CONVERT(VARCHAR, DATEADD(MONTH,
                                                              DATEDIFF(MONTH,
                                                              0, Closedate), 0), 112),
                                                6)
        FROM    [dbo].[tvf_GetReportingPeriodDetails](GETDATE());

        SELECT  @vn_accounting_period = CAST(( REPLACE(@vs_accounting_period,
                                                       '/', '') ) AS INT);---get accounting period in INT
-- Begin SD-136850
        --SELECT  @vdt_accounting_date = MIN(DATE_TIME) ,
        --        @vs_cut_off_date = CONVERT(VARCHAR, MAX(DATE_TIME), 112)
        --FROM    EARNINGS.dbo.STG_TDS_EP_TIME
        --WHERE   DT_ACCTPERIOD = @vs_accounting_period;--get accounting date for the accounting period

        SELECT  @vdt_accounting_date = MIN(LOOKUP_TIME_PERIOD.JoinAPDate) ,
                @vs_cut_off_date =CONVERT(VARCHAR,  MAX(CASE WHEN LOOKUP_TIME_PERIOD.JoinDate='9999-12-31 03:00:00.000' THEN null ELSE [JoinDate] END), 112) 
        FROM    [EDW_PREPROD].[dbo].[LOOKUP_TIME_PERIOD] LOOKUP_TIME_PERIOD
        WHERE   LOOKUP_TIME_PERIOD.period = @vs_accounting_period; --get accounting date for the accounting period
--End SD-136850
						/* Start logic */
        IF EXISTS ( SELECT  *-- 1
                    FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
                    WHERE   ReportingPeriodNumeric = @vn_accounting_period )--check if records for current accounting period exist
            BEGIN

                DELETE  FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
                WHERE   ReportingPeriodNumeric = @vn_accounting_period---delete current accounting period records if they exist before loading
                        AND PolicyNumber != 'P04455X15C';

            END;
			/**************************************************************
			Insert current accounting period records
			***************************************************************/


			
		
        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
                ( BusinessType ,
                  PolicyNumber ,
                  PolicyStatus ,
                  SectionReference ,
                  SectionStatus ,
                  InceptionDate ,
                  ExpiryDate ,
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
                  ActiveDate ,
                  DeductionPct ,
                  AccountingPeriod ,
                  PolicyRiskLocationCountryName ,
                  PolicyLloydsCountryCode ,
                  TIVCCY ,
                  TIVROE ,
                  TIVOrig ,
                  TIVUSD ,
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
                  ReportingPeriodNumeric ,
                  ReportingPeriod ,
                  ReportingDate ,
                  PolicySigningStatus ,
                  ActualBenchmarkLossRatioPercent ,
                  COBBusinessPlanLossRatioPercent ,
                  COBBusinessPlanGrossLossRatioPercent ,
                  OnshoreOffshoreFlag ,
                  ICPFlag ,
                  fac_percent ,
                  treaty_percent ,
                  fac_commission_percent ,
                  brokerage_percent ,
                  cutoff_reporting_period_numeric ,
                  cutoff_reporting_period_date ,
                  Written_Premium_AcquisitionCost_Return_CNV_Reporting ,
                  solvency_II_class_desc ,
                  aw_combined_ratio ,
                  BROKERGROUP ,
                  agreement_type ,
                  master_policy ,
                  bordereau_frequency ,
                  master_epi_orig_100 ,
                  premium_income_limit ,
                  binder_master_policy_currency ,
                  binder_master_policy_currency_ROE ,
                  TypeOfExclusionQualifier ,  -- AR#1258
                  TypeOfTerrorismArrangement ,  -- AR#1258
                  BTRIAEXCLUDED , -- AR#1258
                  CoverholderPIN ,
                  PolicyDocumentsAttached , --AR#3014
                  DocumentsAttached ,
                  renewaltype ,
                  reassuredname ,
				  endorsement_version ,
				  checkedby ,
				  completedby ,
				  datechecked ,
				  referredto ,
					  datereferred ,
            ClientClassificationTypeDescription, 
            TypeOfElectronicPlacementMethodDescription,
			PrimaryExcess,
			PremiumWarrantyDesc
                )
                SELECT  DISTINCT
                        BusinessType ,
                        PolicyNumber ,
                        PolicyStatus ,
                        SectionReference ,
                        SectionStatus ,
                        InceptionDate ,
                        ExpiryDate ,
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
                        ActiveDate ,
                        DeductionPct ,
                        AccountingPeriod ,
                        PolicyRiskLocationCountryName ,
                        PolicyLloydsCountryCode ,
                        TIVCCY ,
                        TIVROE ,
                        TIVOrig ,
                        TIVUSD ,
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
                        @vn_accounting_period ,
                        @vs_accounting_period ,
                        @vdt_accounting_date ,
                        PolicySigningStatus ,
                        ActualBenchmarkLossRatioPercent ,
                        COBBusinessPlanLossRatioPercent ,
                        COBBusinessPlanGrossLossRatioPercent ,
                        OnshoreOffshoreFlag ,
                        ICPFlag ,
                        fac_percent ,
                        CASE WHEN treaty_percent > 1000 THEN 0
                             ELSE treaty_percent
                        END , -- 0 out treaty pc's that have gone haywire
                        fac_commission_percent ,
                        brokerage_percent ,
                        @vn_accounting_period ,
                        @vdt_accounting_date ,
                        Written_Premium_AcquisitionCost_Return_CNV_Reporting ,
                        solvency_II_class_desc ,
                        ISNULL(COMBINED_RATIO, 0) ,
                        BROKERGROUP ,
                        agreement_type ,
                        master_policy ,
                        bordereau_frequency ,
                        master_epi_orig_100 ,
                        premium_income_limit ,
                        binder_master_policy_currency ,
                        binder_master_policy_currency_ROE ,
                        TypeOfExclusionQualifier ,  -- AR#1258
                        TypeOfTerrorismArrangement ,  -- AR#1258
                        BTRIAEXCLUDED , -- AR#1258
                        CoverholderPIN ,
                        PolicyDocumentsAttached , --AR#3014
                        DocumentsAttached ,
                        renewaltype ,
                        reassuredname ,
					 	endorsement_version ,
					  checkedby ,
					  completedby ,
					  datechecked ,
					  referredto ,
					  datereferred ,
            ClientClassificationTypeDescription, 
            TypeOfElectronicPlacementMethodDescription,
			PrimaryExcess,
			PremiumWarrantyDesc
                FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX;

			--temp code for the rest of 2016. it persists rows that have been deleted due to e.g fx changing. this allows the movements to aggregate correctly
        IF LEFT(@vs_accounting_period, 4) = '2018'
            BEGIN

                INSERT  INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
                        ( ReportingPeriodNumeric ,
                          SectionReference ,
                          OriginalCurrencyCode ,
                          BusinessType ,
                          PolicyNumber ,
                          PolicyStatus ,
                          SectionStatus ,
                          InceptionDate ,
                          ExpiryDate ,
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
                          ActiveDate ,
                          DeductionPct ,
                          AccountingPeriod ,
                          PolicyRiskLocationCountryName ,
                          PolicyLloydsCountryCode ,
                          TIVCCY ,
                          TIVROE ,
                          TIVOrig ,
                          TIVUSD ,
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
                          Written_Premium_Net_Original_Reporting_Monthly_Movement ,
                          PreviousReportingPeriod ,
                          Written_Premium_Net_USD_Reporting_Monthly_Movement ,
                          Written_Premium_Net_Original_Reporting_YTD ,
                          Written_Premium_Net_USD_Reporting_YTD ,
                          ReportingYear ,
                          Written_Premium_USD_Reporting_Monthly_Movement ,
                          Written_Premium_Original_Reporting_Monthly_Movement ,
                          Miscellaneous_Expenses_USD_Reporting_Monthly_Movement ,
                          Miscellaneous_Expenses_Original_Reporting_Monthly_Movement ,
                          Tax_USD_Reporting_Monthly_Movement ,
                          Tax_Original_Reporting_Monthly_Movement ,
                          Brokerage_USD_Reporting_Monthly_Movement ,
                          Brokerage_Original_Reporting_Monthly_Movement ,
                          Commission_USD_Reporting_Monthly_Movement ,
                          Commission_Original_Reporting_Monthly_Movement ,
                          Written_Premium_USD_Reporting_YTD ,
                          Written_Premium_Original_Reporting_YTD ,
                          Miscellaneous_Expenses_USD_Reporting_YTD ,
                          Miscellaneous_Expenses_Original_Reporting_YTD ,
                          Tax_USD_Reporting_YTD ,
                          Tax_Original_Reporting_YTD ,
                          Brokerage_USD_Reporting_YTD ,
                          Brokerage_Original_Reporting_YTD ,
                          Commission_USD_Reporting_YTD ,
                          Commission_Original_Reporting_YTD ,
                          ReportingDate ,
                          ReportingPeriod ,
                          SignedLinePercentReporting_Monthly_Movement ,
                          SignedLinePercentReporting_YTD ,
                          PolicySigningStatus ,
                          ActualBenchmarkLossRatioPercent ,
                          COBBusinessPlanLossRatioPercent ,
                          OnshoreOffshoreFlag ,
                          ICPFlag ,
                          expiring_premium ,
                          deduction_excess_limit_percent ,
                          breadth_of_cover_percent ,
                          other_factors_percent ,
                          change_in_deductions_percent ,
                          pure_rate_change_percent ,
                          current_premium_to_100_percent ,
                          aw_combined_ratio ,
                          parent_pmd_key ,
                          pmd_key ,
                          has_pmd_child ,
                          has_pmd_parent ,
                          is_renewal_data_complete ,
                          pmd_processing_errors_key ,
                          renewal_premium_balancing_item_original_amount ,
                          pmd_adjusted_policy_expiry_date ,
                          section_reference_key ,
                          parent_section_reference_key ,
                          fac_percent ,
                          treaty_percent ,
                          fac_commission_percent ,
                          brokerage_percent ,
                          Written_Premium_AcquisitionCost_Return_CNV_Reporting ,
                          cutoff_reporting_period_date ,
                          cutoff_reporting_period_numeric ,
                          solvency_II_class_desc ,
                          BROKERGROUP ,
                          is_key_field_error ,
                          is_renewal_complete_error ,
                          is_starting_premium_missing_error ,
                          starting_premium_100 ,
                          expiring_premium_percent ,
                          is_renewal ,
                          was_renewed ,
                          is_new_buiness ,
                          is_PMD_renewal ,
                          parent_policy_reference ,
                          child_policy_reference ,
                          agreement_type ,
                          master_policy ,
                          bordereau_frequency ,
                          master_epi ,
                          master_epi_orig_100 ,
                          premium_income_limit ,
                          binder_master_policy_currency ,
                          binder_master_policy_currency_ROE ,
                          binder_master_return_ROE ,
                          cumulative_binder_master_net_premium_return_ROE ,
                          epi_monthly_movement_orig_100 ,
                          cumulative_binder_master_net_premium_USD ,
                          TypeOfExclusionQualifier ,
                          TypeOfTerrorismArrangement ,
                          BTRIAEXCLUDED ,
                          COBBusinessPlanGrossLossRatioPercent ,
                          CoverholderPIN ,
                          PolicyDocumentsAttached , --AR#3014
                          DocumentsAttached ,
                          renewaltype ,
                          reassuredname,
                          PremiumWarrantyDesc
                        )
                        SELECT  @vn_accounting_period AS ReportingPeriodNumeric ,
                                llom.SectionReference ,
                                llom.OriginalCurrencyCode ,
                                llom.BusinessType ,
                                llom.PolicyNumber ,
                                llom.PolicyStatus ,
                                llom.SectionStatus ,
                                llom.InceptionDate ,
                                llom.ExpiryDate ,
                                llom.BrokerCompany ,
                                llom.AssuredCompany ,
                                llom.ProductGroup ,
                                llom.Department ,
                                llom.Branch ,
                                llom.LloydsLeader1Description ,
                                llom.LloydsLeader2Description ,
                                llom.PUCCode ,
                                llom.PUC ,
                                llom.Underwriter ,
                                llom.WrittenLinePercent ,
                                llom.EstimatedLinePercent ,
                                llom.SignedLinePercent ,
                                0 AS Written_Premium_USD ,
                                0 AS Written_Premium_Original ,
                                0 AS Written_Premium_Net_USD ,
                                0 AS Written_Premium_Net_Original ,
                                0 AS Ceding_Commission_USD ,
                                0 AS Ceding_Commission_Original ,
                                0 AS Gross_Brokerage_USD ,
                                0 AS Gross_Brokerage_Original ,
                                0 AS Miscellaneous_Expenses_USD ,
                                0 AS Miscellaneous_Expenses_Original ,
                                0 AS Net_Brokerage_USD ,
                                0 AS Net_Brokerage_Original ,
                                0 AS Survey_Fees_USD ,
                                0 AS Survey_Fees_Original ,
                                0 AS Tax_USD ,
                                0 AS Tax_Original ,
                                0 AS Engineering_Fees_USD ,
                                0 AS Engineering_Fees_Original ,
                                0 AS Brokerage_USD ,
                                0 AS Brokerage_Original ,
                                0 AS Commission_USD ,
                                0 AS Commission_Original ,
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
                                0 AS Written_Premium_USD_Signed ,
                                0 AS Written_Premium_Original_Signed ,
                                0 AS Written_Premium_Net_USD_Signed ,
                                0 AS Written_Premium_Net_Original_Signed ,
                                0 AS Ceding_Commission_USD_Signed ,
                                0 AS Ceding_Commission_Original_Signed ,
                                0 AS Gross_Brokerage_USD_Signed ,
                                0 AS Gross_Brokerage_Original_Signed ,
                                0 AS Miscellaneous_Expenses_USD_Signed ,
                                0 AS Miscellaneous_Expenses_Original_Signed ,
                                0 AS Net_Brokerage_USD_Signed ,
                                0 AS Net_Brokerage_Original_Signed ,
                                0 AS Survey_Fees_USD_Signed ,
                                0 AS Survey_Fees_Original_Signed ,
                                0 AS Tax_USD_Signed ,
                                0 AS Tax_Original_Signed ,
                                0 AS Engineering_Fees_USD_Signed ,
                                0 AS Engineering_Fees_Original_Signed ,
                                0 AS Brokerage_USD_Signed ,
                                0 AS Brokerage_Original_Signed ,
                                0 AS Commission_USD_Signed ,
                                0 AS Commission_Original_Signed ,
                                0 AS Written_Premium_USD_Reporting ,
                                0 AS Written_Premium_Original_Reporting ,
                                0 AS Written_Premium_Net_USD_Reporting ,
                                0 AS Written_Premium_Net_Original_Reporting ,
                                0 AS Ceding_Commission_USD_Reporting ,
                                0 AS Ceding_Commission_Original_Reporting ,
                                0 AS Gross_Brokerage_USD_Reporting ,
                                0 AS Gross_Brokerage_Original_Reporting ,
                                0 AS Miscellaneous_Expenses_USD_Reporting ,
                                0 AS Miscellaneous_Expenses_Original_Reporting ,
                                0 AS Net_Brokerage_USD_Reporting ,
                                0 AS Net_Brokerage_Original_Reporting ,
                                0 AS Survey_Fees_USD_Reporting ,
                                0 AS Survey_Fees_Original_Reporting ,
                                0 AS Tax_USD_Reporting ,
                                0 AS Tax_Original_Reporting ,
                                0 AS Engineering_Fees_USD_Reporting ,
                                0 AS Engineering_Fees_Original_Reporting ,
                                0 AS Brokerage_USD_Reporting ,
                                0 AS Brokerage_Original_Reporting ,
                                0 AS Commission_USD_Reporting ,
                                0 AS Commission_Original_Reporting ,
                                llom.AssuredRegionCode ,
                                llom.AssuredRegionName ,
                                llom.AssuredCountryCode ,
                                llom.AssuredCountryName ,
                                llom.AssuredStateCode ,
                                llom.AssuredStateName ,
                                llom.RiskLocationRegionCode ,
                                llom.RiskLocationRegionName ,
                                llom.RiskLocationCountryCode ,
                                llom.RiskLocationCountryName ,
                                llom.RiskLocationStateCode ,
                                llom.RiskLocationStateName ,
                                llom.LineOfBusinessCode ,
                                llom.LineOfBusinessName ,
                                llom.PolicyTypeCode ,
                                llom.PolicyTypeName ,
                                llom.UMR ,
                                llom.LloydsPolicyTypeCode ,
                                llom.RiskCode ,
                                llom.ProductGroupCode ,
                                llom.DepartmentCode ,
                                llom.COB ,
                                llom.LloydsLeader ,
                                llom.ReportingROE ,
                                llom.LloydsCountryCode ,
                                llom.ReturnPremiumCCY ,
                                llom.BrokerCode ,
                                llom.YOA ,
                                llom.Class ,
                                llom.SingleRiskFlag ,
                                llom.DistributionChannel ,
                                llom.SettlementCurrency ,
                                llom.SettlementExchangeDifference ,
                                llom.FILCode ,
                                llom.FILCode2 ,
                                llom.FILCode4 ,
                                llom.BenchmarkPrice ,
                                llom.SIF_OIF ,
                                llom.ReturnPremiumROE ,
                                llom.BrokerOrderPct ,
                                llom.PolicyPremiumCurrency ,
                                llom.PolicyPremiumROE ,
                                0 AS Written_Premium_Policy_100Percent ,
                                0 AS Written_Premium_Net_Policy_100Percent ,
                                0 AS Written_Premium_Policy ,
                                0 AS Written_Premium_Net_Policy ,
                                0 AS Written_Premium_Policy_Signed ,
                                0 AS Written_Premium_Net_Policy_Signed ,
                                0 AS Written_Premium_Policy_Reporting ,
                                0 AS Written_Premium_Net_Policy_Reporting ,
                                llom.PolicyLimitCurrency ,
                                llom.PolicyLimitOrig ,
                                llom.PolicyLimitUSD ,
                                llom.PolicyLimitROE ,
                                0 AS PolicyExcessOrig ,
                                0 AS PolicyExcessUSD ,
                                0 AS PolicyExposureOrig_Reporting ,
                                0 AS PolicyExposureUSD_Reporting ,
                                llom.ActualSignedLinePercent ,
                                0 AS Written_Premium_Return_Reporting ,
                                0 AS Written_Premium_Net_Return_Reporting ,
                                0 AS Written_Premium_AcquisitionCost_Return_Reporting ,
                                llom.SignedLinePercentReporting ,
                                0 AS Written_Premium_Return_Reporting_100Percent ,
                                0 AS Written_Premium_Net_Return_Reporting_100Percent ,
                                0 AS Written_Premium_Net_CNV_Reporting ,
                                0 AS Written_Premium_CNV_Reporting ,
                                0 AS Written_Premium_CNV_Reporting_100Percent ,
                                llom.CessionPercentage ,
                                llom.ReturnSettlementROE ,
                                llom.SettlementExchangeDifference_Return_Reporting ,
                                llom.SettlementExchangeDifference_CNV_Reporting ,
                                llom.ReturnSettlementCCY ,
                                llom.ActiveDate ,
                                llom.DeductionPct ,
                                llom.AccountingPeriod ,
                                llom.PolicyRiskLocationCountryName ,
                                llom.PolicyLloydsCountryCode ,
                                llom.TIVCCY ,
                                llom.TIVROE ,
                                llom.TIVOrig ,
                                llom.TIVUSD ,
                                llom.PredictedSettlementCCY ,
                                llom.PredictedSettlementROE ,
                                llom.T2Code ,
                                llom.T9Code ,
                                llom.TrustFundCode ,
                                llom.TrustFundName ,
                                llom.SettlementROE_Signed ,
                                llom.PolicyExposureOrig ,
                                llom.PolicyExposureUSD ,
                                llom.PolicyExposureOrig_Signed ,
                                llom.PolicyExposureUSD_Signed ,
                                llom.SegmentalClassFlag ,
                                llom.SegmentalClass ,
                                llom.SegmentalClassFlagKey ,
                                0 AS Written_Premium_Net_Original_Reporting_Monthly_Movement ,
                                @vn_accounting_period - 1 AS PreviousReportingPeriod ,
                                0 AS Written_Premium_Net_USD_Reporting_Monthly_Movement ,
                                0 AS Written_Premium_Net_Original_Reporting_YTD ,
                                0 AS Written_Premium_Net_USD_Reporting_YTD ,
                                llom.ReportingYear ,
                                0 AS Written_Premium_USD_Reporting_Monthly_Movement ,
                                0 AS Written_Premium_Original_Reporting_Monthly_Movement ,
                                0 AS Miscellaneous_Expenses_USD_Reporting_Monthly_Movement ,
                                0 AS Miscellaneous_Expenses_Original_Reporting_Monthly_Movement ,
                                0 AS Tax_USD_Reporting_Monthly_Movement ,
                                0 AS Tax_Original_Reporting_Monthly_Movement ,
                                0 AS Brokerage_USD_Reporting_Monthly_Movement ,
                                0 AS Brokerage_Original_Reporting_Monthly_Movement ,
                                0 AS Commission_USD_Reporting_Monthly_Movement ,
                                0 AS Commission_Original_Reporting_Monthly_Movement ,
                                0 AS Written_Premium_USD_Reporting_YTD ,
                                0 AS Written_Premium_Original_Reporting_YTD ,
                                0 AS Miscellaneous_Expenses_USD_Reporting_YTD ,
                                0 AS Miscellaneous_Expenses_Original_Reporting_YTD ,
                                0 AS Tax_USD_Reporting_YTD ,
                                0 AS Tax_Original_Reporting_YTD ,
                                0 AS Brokerage_USD_Reporting_YTD ,
                                0 AS Brokerage_Original_Reporting_YTD ,
                                0 AS Commission_USD_Reporting_YTD ,
                                0 AS Commission_Original_Reporting_YTD ,
                                @vdt_accounting_date AS ReportingDate ,
                                @vs_accounting_period AS ReportingPeriod ,
                                llom.SignedLinePercentReporting_Monthly_Movement ,
                                llom.SignedLinePercentReporting_YTD ,
                                llom.PolicySigningStatus ,
                                llom.ActualBenchmarkLossRatioPercent ,
                                llom.COBBusinessPlanLossRatioPercent ,
                                llom.OnshoreOffshoreFlag ,
                                llom.ICPFlag ,
                                llom.expiring_premium ,
                                llom.deduction_excess_limit_percent ,
                                llom.breadth_of_cover_percent ,
                                llom.other_factors_percent ,
                                llom.change_in_deductions_percent ,
                                llom.pure_rate_change_percent ,
                                llom.current_premium_to_100_percent ,
                                llom.aw_combined_ratio ,
                                llom.parent_pmd_key ,
                                llom.pmd_key ,
                                llom.has_pmd_child ,
                                llom.has_pmd_parent ,
                                llom.is_renewal_data_complete ,
                                llom.pmd_processing_errors_key ,
                                llom.renewal_premium_balancing_item_original_amount ,
                                llom.pmd_adjusted_policy_expiry_date ,
                                llom.section_reference_key ,
                                llom.parent_section_reference_key ,
                                llom.fac_percent ,
                                llom.treaty_percent ,
                                llom.fac_commission_percent ,
                                llom.brokerage_percent ,
                                llom.Written_Premium_AcquisitionCost_Return_CNV_Reporting ,
                                @vdt_accounting_date AS cutoff_reporting_period_date ,
                                @vn_accounting_period AS cutoff_reporting_period_numeric ,
                                llom.solvency_II_class_desc ,
                                llom.BROKERGROUP ,
                                llom.is_key_field_error ,
                                llom.is_renewal_complete_error ,
                                llom.is_starting_premium_missing_error ,
                                llom.starting_premium_100 ,
                                llom.expiring_premium_percent ,
                                llom.is_renewal ,
                                llom.was_renewed ,
                                llom.is_new_buiness ,
                                llom.is_PMD_renewal ,
                                llom.parent_policy_reference ,
                                llom.child_policy_reference ,
                                llom.agreement_type ,
                                llom.master_policy ,
                                llom.bordereau_frequency ,
                                llom.master_epi ,
                                llom.master_epi_orig_100 ,
                                llom.premium_income_limit ,
                                llom.binder_master_policy_currency ,
                                llom.binder_master_policy_currency_ROE ,
                                llom.binder_master_return_ROE ,
                                llom.cumulative_binder_master_net_premium_return_ROE ,
                                llom.epi_monthly_movement_orig_100 ,
                                0 AS cumulative_binder_master_net_premium_USD ,
                                llom.TypeOfExclusionQualifier ,
                                llom.TypeOfTerrorismArrangement ,
                                llom.BTRIAEXCLUDED ,
                                llom.COBBusinessPlanGrossLossRatioPercent ,
                                llom.CoverholderPIN ,
                                llom.PolicyDocumentsAttached , --AR#3014
                                llom.DocumentsAttached ,
                                llom.renewaltype ,
                                llom.reassuredname,
								llom.PremiumWarrantyDesc
                        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY llom
                                LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX llo ON llom.PolicyNumber = llo.PolicyNumber
                                                              AND llom.SectionReference = llo.SectionReference
                                                              AND llom.OriginalCurrencyCode = llo.OriginalCurrencyCode
                        WHERE   1 = 1
                                AND llom.ReportingPeriodNumeric = @previousReportingNumeric
                                AND llo.PolicyNumber IS NULL
                                AND NOT ( llom.PolicyNumber = 'P03306E15A'
                                          AND llom.ReportingPeriodNumeric = 201703
                                          AND llom.OriginalCurrencyCode = 'CHF'
                                        );

				
                IF NOT EXISTS ( SELECT  1
                                FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
                                WHERE   PolicyNumber LIKE 'P03306E15A%'
                                        AND OriginalCurrencyCode = 'CHF'
                                        AND Written_Premium_Net_Original_Reporting_Monthly_Movement <> 0
                                        AND ReportingPeriodNumeric = 201703 )
                    BEGIN

                        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
                                ( ReportingPeriodNumeric ,
                                  SectionReference ,
                                  OriginalCurrencyCode ,
                                  BusinessType ,
                                  PolicyNumber ,
                                  PolicyStatus ,
                                  SectionStatus ,
                                  InceptionDate ,
                                  ExpiryDate ,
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
                                  ActiveDate ,
                                  DeductionPct ,
                                  AccountingPeriod ,
                                  PolicyRiskLocationCountryName ,
                                  PolicyLloydsCountryCode ,
                                  TIVCCY ,
                                  TIVROE ,
                                  TIVOrig ,
                                  TIVUSD ,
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
                                  Written_Premium_Net_Original_Reporting_Monthly_Movement ,
                                  PreviousReportingPeriod ,
                                  Written_Premium_Net_USD_Reporting_Monthly_Movement ,
                                  Written_Premium_Net_Original_Reporting_YTD ,
                                  Written_Premium_Net_USD_Reporting_YTD ,
                                  ReportingYear ,
                                  Written_Premium_USD_Reporting_Monthly_Movement ,
                                  Written_Premium_Original_Reporting_Monthly_Movement ,
                                  Miscellaneous_Expenses_USD_Reporting_Monthly_Movement ,
                                  Miscellaneous_Expenses_Original_Reporting_Monthly_Movement ,
                                  Tax_USD_Reporting_Monthly_Movement ,
                                  Tax_Original_Reporting_Monthly_Movement ,
                                  Brokerage_USD_Reporting_Monthly_Movement ,
                                  Brokerage_Original_Reporting_Monthly_Movement ,
                                  Commission_USD_Reporting_Monthly_Movement ,
                                  Commission_Original_Reporting_Monthly_Movement ,
                                  Written_Premium_USD_Reporting_YTD ,
                                  Written_Premium_Original_Reporting_YTD ,
                                  Miscellaneous_Expenses_USD_Reporting_YTD ,
                                  Miscellaneous_Expenses_Original_Reporting_YTD ,
                                  Tax_USD_Reporting_YTD ,
                                  Tax_Original_Reporting_YTD ,
                                  Brokerage_USD_Reporting_YTD ,
                                  Brokerage_Original_Reporting_YTD ,
                                  Commission_USD_Reporting_YTD ,
                                  Commission_Original_Reporting_YTD ,
                                  ReportingDate ,
                                  ReportingPeriod ,
                                  SignedLinePercentReporting_Monthly_Movement ,
                                  SignedLinePercentReporting_YTD ,
                                  PolicySigningStatus ,
                                  ActualBenchmarkLossRatioPercent ,
                                  COBBusinessPlanLossRatioPercent ,
                                  OnshoreOffshoreFlag ,
                                  ICPFlag ,
                                  expiring_premium ,
                                  deduction_excess_limit_percent ,
                                  breadth_of_cover_percent ,
                                  other_factors_percent ,
                                  change_in_deductions_percent ,
                                  pure_rate_change_percent ,
                                  current_premium_to_100_percent ,
                                  aw_combined_ratio ,
                                  parent_pmd_key ,
                                  pmd_key ,
                                  has_pmd_child ,
                                  has_pmd_parent ,
                                  is_renewal_data_complete ,
                                  pmd_processing_errors_key ,
                                  renewal_premium_balancing_item_original_amount ,
                                  pmd_adjusted_policy_expiry_date ,
                                  section_reference_key ,
                                  parent_section_reference_key ,
                                  fac_percent ,
                                  treaty_percent ,
                                  fac_commission_percent ,
                                  brokerage_percent ,
                                  Written_Premium_AcquisitionCost_Return_CNV_Reporting ,
                                  cutoff_reporting_period_date ,
                                  cutoff_reporting_period_numeric ,
                                  solvency_II_class_desc ,
                                  BROKERGROUP ,
                                  is_key_field_error ,
                                  is_renewal_complete_error ,
                                  is_starting_premium_missing_error ,
                                  starting_premium_100 ,
                                  expiring_premium_percent ,
                                  is_renewal ,
                                  was_renewed ,
                                  is_new_buiness ,
                                  is_PMD_renewal ,
                                  parent_policy_reference ,
                                  child_policy_reference ,
                                  agreement_type ,
                                  master_policy ,
                                  bordereau_frequency ,
                                  master_epi ,
                                  master_epi_orig_100 ,
                                  premium_income_limit ,
                                  binder_master_policy_currency ,
                                  binder_master_policy_currency_ROE ,
                                  binder_master_return_ROE ,
                                  cumulative_binder_master_net_premium_return_ROE ,
                                  epi_monthly_movement_orig_100 ,
                                  cumulative_binder_master_net_premium_USD ,
                                  TypeOfExclusionQualifier ,
                                  TypeOfTerrorismArrangement ,
                                  BTRIAEXCLUDED ,
                                  COBBusinessPlanGrossLossRatioPercent ,
                                  CoverholderPIN ,
                                  PolicyDocumentsAttached ,
                                  DocumentsAttached,
								  PremiumWarrantyDesc
                                )
                                SELECT  201703 AS ReportingPeriodNumeric ,
                                        a.SectionReference ,
                                        a.OriginalCurrencyCode ,
                                        a.BusinessType ,
                                        a.PolicyNumber ,
                                        a.PolicyStatus ,
                                        a.SectionStatus ,
                                        a.InceptionDate ,
                                        a.ExpiryDate ,
                                        a.BrokerCompany ,
                                        a.AssuredCompany ,
                                        a.ProductGroup ,
                                        a.Department ,
                                        a.Branch ,
                                        a.LloydsLeader1Description ,
                                        a.LloydsLeader2Description ,
                                        a.PUCCode ,
                                        a.PUC ,
                                        a.Underwriter ,
                                        a.WrittenLinePercent ,
                                        a.EstimatedLinePercent ,
                                        a.SignedLinePercent ,
                                        -1 * a.Written_Premium_USD ,
                                        -1 * a.Written_Premium_Original ,
                                        -1 * a.Written_Premium_Net_USD ,
                                        -1 * a.Written_Premium_Net_Original ,
                                        -1 * a.Ceding_Commission_USD ,
                                        -1 * a.Ceding_Commission_Original ,
                                        -1 * a.Gross_Brokerage_USD ,
                                        -1 * a.Gross_Brokerage_Original ,
                                        -1 * a.Miscellaneous_Expenses_USD ,
                                        -1 * a.Miscellaneous_Expenses_Original ,
                                        -1 * a.Net_Brokerage_USD ,
                                        -1 * a.Net_Brokerage_Original ,
                                        -1 * a.Survey_Fees_USD ,
                                        -1 * a.Survey_Fees_Original ,
                                        -1 * a.Tax_USD ,
                                        -1 * a.Tax_Original ,
                                        -1 * a.Engineering_Fees_USD ,
                                        -1 * a.Engineering_Fees_Original ,
                                        -1 * a.Brokerage_USD ,
                                        -1 * a.Brokerage_Original ,
                                        -1 * a.Commission_USD ,
                                        -1 * a.Commission_Original ,
                                        -1 * a.Written_Premium_USD_100Percent ,
                                        -1
                                        * a.Written_Premium_Original_100Percent ,
                                        -1
                                        * a.Written_Premium_Net_USD_100Percent ,
                                        -1
                                        * a.Written_Premium_Net_Original_100Percent ,
                                        -1
                                        * a.Ceding_Commission_USD_100Percent ,
                                        -1
                                        * a.Ceding_Commission_Original_100Percent ,
                                        -1 * a.Gross_Brokerage_USD_100Percent ,
                                        -1
                                        * a.Gross_Brokerage_Original_100Percent ,
                                        -1
                                        * a.Miscellaneous_Expenses_USD_100Percent ,
                                        -1
                                        * a.Miscellaneous_Expenses_Original_100Percent ,
                                        -1 * a.Net_Brokerage_USD_100Percent ,
                                        -1
                                        * a.Net_Brokerage_Original_100Percent ,
                                        -1 * a.Survey_Fees_USD_100Percent ,
                                        -1 * a.Survey_Fees_Original_100Percent ,
                                        -1 * a.Tax_USD_100Percent ,
                                        -1 * a.Tax_Original_100Percent ,
                                        -1 * a.Engineering_Fees_USD_100Percent ,
                                        -1
                                        * a.Engineering_Fees_Original_100Percent ,
                                        -1 * a.Brokerage_USD_100Percent ,
                                        -1 * a.Brokerage_Original_100Percent ,
                                        -1 * a.Commission_USD_100Percent ,
                                        -1 * a.Commission_Original_100Percent ,
                                        -1 * a.Written_Premium_USD_Signed ,
                                        -1 * a.Written_Premium_Original_Signed ,
                                        -1 * a.Written_Premium_Net_USD_Signed ,
                                        -1
                                        * a.Written_Premium_Net_Original_Signed ,
                                        -1 * a.Ceding_Commission_USD_Signed ,
                                        -1
                                        * a.Ceding_Commission_Original_Signed ,
                                        -1 * a.Gross_Brokerage_USD_Signed ,
                                        -1 * a.Gross_Brokerage_Original_Signed ,
                                        -1
                                        * a.Miscellaneous_Expenses_USD_Signed ,
                                        -1
                                        * a.Miscellaneous_Expenses_Original_Signed ,
                                        -1 * a.Net_Brokerage_USD_Signed ,
                                        -1 * a.Net_Brokerage_Original_Signed ,
                                        -1 * a.Survey_Fees_USD_Signed ,
                                        -1 * a.Survey_Fees_Original_Signed ,
                                        -1 * a.Tax_USD_Signed ,
                                        -1 * a.Tax_Original_Signed ,
                                        -1 * a.Engineering_Fees_USD_Signed ,
                                        -1
                                        * a.Engineering_Fees_Original_Signed ,
                                        -1 * a.Brokerage_USD_Signed ,
                                        -1 * a.Brokerage_Original_Signed ,
                                        -1 * a.Commission_USD_Signed ,
                                        -1 * a.Commission_Original_Signed ,
                                        -1 * a.Written_Premium_USD_Reporting ,
                                        -1
                                        * a.Written_Premium_Original_Reporting ,
                                        -1
                                        * a.Written_Premium_Net_USD_Reporting ,
                                        -1
                                        * a.Written_Premium_Net_Original_Reporting ,
                                        -1 * a.Ceding_Commission_USD_Reporting ,
                                        -1
                                        * a.Ceding_Commission_Original_Reporting ,
                                        -1 * a.Gross_Brokerage_USD_Reporting ,
                                        -1
                                        * a.Gross_Brokerage_Original_Reporting ,
                                        -1
                                        * a.Miscellaneous_Expenses_USD_Reporting ,
                                        -1
                                        * a.Miscellaneous_Expenses_Original_Reporting ,
                                        -1 * a.Net_Brokerage_USD_Reporting ,
                                        -1
                                        * a.Net_Brokerage_Original_Reporting ,
                                        -1 * a.Survey_Fees_USD_Reporting ,
                                        -1 * a.Survey_Fees_Original_Reporting ,
                                        -1 * a.Tax_USD_Reporting ,
                                        -1 * a.Tax_Original_Reporting ,
                                        -1 * a.Engineering_Fees_USD_Reporting ,
                                        -1
                                        * a.Engineering_Fees_Original_Reporting ,
                                        -1 * a.Brokerage_USD_Reporting ,
                                        -1 * a.Brokerage_Original_Reporting ,
                                        -1 * a.Commission_USD_Reporting ,
                                        -1 * a.Commission_Original_Reporting ,
                                        a.AssuredRegionCode ,
                                        a.AssuredRegionName ,
                                        a.AssuredCountryCode ,
                                        a.AssuredCountryName ,
                                        a.AssuredStateCode ,
                                        a.AssuredStateName ,
                                        a.RiskLocationRegionCode ,
                                        a.RiskLocationRegionName ,
                                        a.RiskLocationCountryCode ,
                                        a.RiskLocationCountryName ,
                                        a.RiskLocationStateCode ,
                                        a.RiskLocationStateName ,
                                        a.LineOfBusinessCode ,
                                        a.LineOfBusinessName ,
                                        a.PolicyTypeCode ,
                                        a.PolicyTypeName ,
                                        a.UMR ,
                                        a.LloydsPolicyTypeCode ,
                                        a.RiskCode ,
                                        a.ProductGroupCode ,
                                        a.DepartmentCode ,
                                        a.COB ,
                                        a.LloydsLeader ,
                                        a.ReportingROE ,
                                        a.LloydsCountryCode ,
                                        a.ReturnPremiumCCY ,
                                        a.BrokerCode ,
                                        a.YOA ,
                                        a.Class ,
                                        a.SingleRiskFlag ,
                                        a.DistributionChannel ,
                                        a.SettlementCurrency ,
                                        a.SettlementExchangeDifference ,
                                        a.FILCode ,
                                        a.FILCode2 ,
                                        a.FILCode4 ,
                                        a.BenchmarkPrice ,
                                        a.SIF_OIF ,
                                        a.ReturnPremiumROE ,
                                        a.BrokerOrderPct ,
                                        a.PolicyPremiumCurrency ,
                                        a.PolicyPremiumROE ,
                                        a.Written_Premium_Policy_100Percent ,
                                        a.Written_Premium_Net_Policy_100Percent ,
                                        a.Written_Premium_Policy ,
                                        a.Written_Premium_Net_Policy ,
                                        a.Written_Premium_Policy_Signed ,
                                        a.Written_Premium_Net_Policy_Signed ,
                                        a.Written_Premium_Policy_Reporting ,
                                        a.Written_Premium_Net_Policy_Reporting ,
                                        a.PolicyLimitCurrency ,
                                        a.PolicyLimitOrig ,
                                        a.PolicyLimitUSD ,
                                        a.PolicyLimitROE ,
                                        a.PolicyExcessOrig ,
                                        a.PolicyExcessUSD ,
                                        a.PolicyExposureOrig_Reporting ,
                                        a.PolicyExposureUSD_Reporting ,
                                        a.ActualSignedLinePercent ,
                                        a.Written_Premium_Return_Reporting ,
                                        a.Written_Premium_Net_Return_Reporting ,
                                        a.Written_Premium_AcquisitionCost_Return_Reporting ,
                                        a.SignedLinePercentReporting ,
                                        a.Written_Premium_Return_Reporting_100Percent ,
                                        a.Written_Premium_Net_Return_Reporting_100Percent ,
                                        a.Written_Premium_Net_CNV_Reporting ,
                                        a.Written_Premium_CNV_Reporting ,
                                        a.Written_Premium_CNV_Reporting_100Percent ,
                                        a.CessionPercentage ,
                                        a.ReturnSettlementROE ,
                                        a.SettlementExchangeDifference_Return_Reporting ,
                                        a.SettlementExchangeDifference_CNV_Reporting ,
                                        a.ReturnSettlementCCY ,
                                        a.ActiveDate ,
                                        a.DeductionPct ,
                                        '2017/03' AS AccountingPeriod ,
                                        a.PolicyRiskLocationCountryName ,
                                        a.PolicyLloydsCountryCode ,
                                        a.TIVCCY ,
                                        a.TIVROE ,
                                        a.TIVOrig ,
                                        a.TIVUSD ,
                                        a.PredictedSettlementCCY ,
                                        a.PredictedSettlementROE ,
                                        a.T2Code ,
                                        a.T9Code ,
                                        a.TrustFundCode ,
                                        a.TrustFundName ,
                                        a.SettlementROE_Signed ,
                                        a.PolicyExposureOrig ,
                                        a.PolicyExposureUSD ,
                                        a.PolicyExposureOrig_Signed ,
                                        a.PolicyExposureUSD_Signed ,
                                        a.SegmentalClassFlag ,
                                        a.SegmentalClass ,
                                        a.SegmentalClassFlagKey ,
                                        -1
                                        * a.Written_Premium_Net_Original_Reporting_Monthly_Movement ,
                                        201702 AS PreviousReportingPeriod ,
                                        -1
                                        * a.Written_Premium_Net_USD_Reporting_Monthly_Movement ,
                                        -1
                                        * a.Written_Premium_Net_Original_Reporting_YTD ,
                                        -1
                                        * a.Written_Premium_Net_USD_Reporting_YTD ,
                                        2017 AS ReportingYear ,
                                        -1
                                        * a.Written_Premium_USD_Reporting_Monthly_Movement ,
                                        -1
                                        * a.Written_Premium_Original_Reporting_Monthly_Movement ,
                                        -1
                                        * a.Miscellaneous_Expenses_USD_Reporting_Monthly_Movement ,
                                        -1
                                        * a.Miscellaneous_Expenses_Original_Reporting_Monthly_Movement ,
                                        -1
                                        * a.Tax_USD_Reporting_Monthly_Movement ,
                                        -1
                                        * a.Tax_Original_Reporting_Monthly_Movement ,
                                        -1
                                        * a.Brokerage_USD_Reporting_Monthly_Movement ,
                                        -1
                                        * a.Brokerage_Original_Reporting_Monthly_Movement ,
                                        -1
                                        * a.Commission_USD_Reporting_Monthly_Movement ,
                                        -1
                                        * a.Commission_Original_Reporting_Monthly_Movement ,
                                        -1
                                        * a.Written_Premium_USD_Reporting_YTD ,
                                        -1
                                        * a.Written_Premium_Original_Reporting_YTD ,
                                        -1
                                        * a.Miscellaneous_Expenses_USD_Reporting_YTD ,
                                        -1
                                        * a.Miscellaneous_Expenses_Original_Reporting_YTD ,
                                        -1 * a.Tax_USD_Reporting_YTD ,
                                        -1 * a.Tax_Original_Reporting_YTD ,
                                        -1 * a.Brokerage_USD_Reporting_YTD ,
                                        -1
                                        * a.Brokerage_Original_Reporting_YTD ,
                                        -1 * a.Commission_USD_Reporting_YTD ,
                                        -1
                                        * a.Commission_Original_Reporting_YTD ,
                                        '2017-03-01' AS ReportingDate ,
                                        '2017/03' AS ReportingPeriod ,
                                        a.SignedLinePercentReporting_Monthly_Movement ,
                                        a.SignedLinePercentReporting_YTD ,
                                        a.PolicySigningStatus ,
                                        a.ActualBenchmarkLossRatioPercent ,
                                        a.COBBusinessPlanLossRatioPercent ,
                                        a.OnshoreOffshoreFlag ,
                                        a.ICPFlag ,
                                        a.expiring_premium ,
                                        a.deduction_excess_limit_percent ,
                                        a.breadth_of_cover_percent ,
                                        a.other_factors_percent ,
                                        a.change_in_deductions_percent ,
                                        a.pure_rate_change_percent ,
                                        a.current_premium_to_100_percent ,
                                        a.aw_combined_ratio ,
                                        a.parent_pmd_key ,
                                        a.pmd_key ,
                                        a.has_pmd_child ,
                                        a.has_pmd_parent ,
                                        a.is_renewal_data_complete ,
                                        a.pmd_processing_errors_key ,
                                        a.renewal_premium_balancing_item_original_amount ,
                                        a.pmd_adjusted_policy_expiry_date ,
                                        a.section_reference_key ,
                                        a.parent_section_reference_key ,
                                        a.fac_percent ,
                                        a.treaty_percent ,
                                        a.fac_commission_percent ,
                                        a.brokerage_percent ,
                                        a.Written_Premium_AcquisitionCost_Return_CNV_Reporting ,
                                        '2017-03-01' AS cutoff_reporting_period_date ,
                                        201703 AS cutoff_reporting_period_numeric ,
                                        a.solvency_II_class_desc ,
                                        a.BROKERGROUP ,
                                        a.is_key_field_error ,
                                        a.is_renewal_complete_error ,
                                        a.is_starting_premium_missing_error ,
                                        a.starting_premium_100 ,
                                        a.expiring_premium_percent ,
                                        a.is_renewal ,
                                        a.was_renewed ,
                                        a.is_new_buiness ,
                                        a.is_PMD_renewal ,
                                        a.parent_policy_reference ,
                                        a.child_policy_reference ,
                                        a.agreement_type ,
                                        a.master_policy ,
                                        a.bordereau_frequency ,
                                        a.master_epi ,
                                        a.master_epi_orig_100 ,
                                        a.premium_income_limit ,
                                        a.binder_master_policy_currency ,
                                        a.binder_master_policy_currency_ROE ,
                                        a.binder_master_return_ROE ,
                                        a.cumulative_binder_master_net_premium_return_ROE ,
                                        a.epi_monthly_movement_orig_100 ,
                                        a.cumulative_binder_master_net_premium_USD ,
                                        a.TypeOfExclusionQualifier ,
                                        a.TypeOfTerrorismArrangement ,
                                        a.BTRIAEXCLUDED ,
                                        a.COBBusinessPlanGrossLossRatioPercent ,
                                        a.CoverholderPIN ,
                                        a.PolicyDocumentsAttached ,
                                        a.DocumentsAttached,
										a.PremiumWarrantyDesc
                                FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY a
                                WHERE   a.PolicyNumber LIKE 'P03306E15A%'
                                        AND a.OriginalCurrencyCode = 'CHF'
                                        AND a.Written_Premium_Net_Original_Reporting_Monthly_Movement <> 0
                                        AND a.ReportingPeriodNumeric = 201510;

                    END;

            END;       
								
			/* End of Logic */
			
						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG();
        SET @v_last_processed_event_id = SCOPE_IDENTITY();
        SET @v_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id);
            
        /*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @v_process_end_datetime = CURRENT_TIMESTAMP;

        SET @v_user_message = 'Error: Loading LOOKUP_LLOYDS_OPENBOX_MONTHLY between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team';

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );
			
    END CATCH;	



