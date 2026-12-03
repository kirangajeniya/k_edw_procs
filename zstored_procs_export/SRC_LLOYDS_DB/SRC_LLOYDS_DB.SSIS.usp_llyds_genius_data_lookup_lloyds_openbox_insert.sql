-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_genius_data_lookup_lloyds_openbox_insert


CREATE PROCEDURE SSIS.usp_llyds_genius_data_lookup_lloyds_openbox_insert
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_llyds_genius_data_lookup_lloyds_openbox_insert
	**		Desc:	Insert Genius data from staging to LOOKUP_LLOYDS_OPENBOX
	**		Tables:  
	**			dbo.tbl_staging_lookup_lloyds_genius
	**			EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
	**	 		Table will eventually populate the Lloyds Lookup OB table	
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		08/08/2011	Rohit Motiani	Initial Version
	**		08/16/2011	Rohit Motiani	Added IF EXISTS before delete with additional comments
	**
	******************************************************************************/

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

        BEGIN TRANSACTION 
        
        
        	IF EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
						WHERE PolicyNumber COLLATE SQL_Latin1_General_CP1_CI_AS IN (SELECT PolicyNumber FROM edw_Staging.dbo.tbl_staging_lookup_lloyds_genius))--check to see if genius records exist
			
			BEGIN		
		
			DELETE FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
			WHERE PolicyNumber COLLATE SQL_Latin1_General_CP1_CI_AS IN (SELECT PolicyNumber FROM edw_Staging.dbo.tbl_staging_lookup_lloyds_genius)---clear all records loaded by the staging table
			
			END
			
			INSERT INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
				(BusinessType
				,PolicyNumber
				,PolicyStatus
				,PolicySectionDetailCode
				,SectionReference
				,SectionStatus
				,InceptionDate
				,ExpiryDate
				,ActiveDate
				,BrokerCompany
				,AssuredCompany
				,ProductGroup
				,Department
				,Branch
				,LloydsLeader1Description
				,LloydsLeader2Description
				,PUCCode
				,PUC
				,Underwriter
				,WrittenLinePercent
				,EstimatedLinePercent
				,SignedLinePercent
				,OriginalCurrencyCode
				,Written_Premium_USD
				,Written_Premium_Original
				,Written_Premium_Net_USD
				,Written_Premium_Net_Original
				,Ceding_Commission_USD
				,Ceding_Commission_Original
				,Gross_Brokerage_USD
				,Gross_Brokerage_Original
				,Miscellaneous_Expenses_USD
				,Miscellaneous_Expenses_Original
				,Net_Brokerage_USD
				,Net_Brokerage_Original
				,Survey_Fees_USD
				,Survey_Fees_Original
				,Tax_USD
				,Tax_Original
				,Engineering_Fees_USD
				,Engineering_Fees_Original
				,Brokerage_USD
				,Brokerage_Original
				,Commission_USD
				,Commission_Original
				,Written_Premium_USD_100Percent
				,Written_Premium_Original_100Percent
				,Written_Premium_Net_USD_100Percent
				,Written_Premium_Net_Original_100Percent
				,Ceding_Commission_USD_100Percent
				,Ceding_Commission_Original_100Percent
				,Gross_Brokerage_USD_100Percent
				,Gross_Brokerage_Original_100Percent
				,Miscellaneous_Expenses_USD_100Percent
				,Miscellaneous_Expenses_Original_100Percent
				,Net_Brokerage_USD_100Percent
				,Net_Brokerage_Original_100Percent
				,Survey_Fees_USD_100Percent
				,Survey_Fees_Original_100Percent
				,Tax_USD_100Percent
				,Tax_Original_100Percent
				,Engineering_Fees_USD_100Percent
				,Engineering_Fees_Original_100Percent
				,Brokerage_USD_100Percent
				,Brokerage_Original_100Percent
				,Commission_USD_100Percent
				,Commission_Original_100Percent
				,Written_Premium_USD_Signed
				,Written_Premium_Original_Signed
				,Written_Premium_Net_USD_Signed
				,Written_Premium_Net_Original_Signed
				,Ceding_Commission_USD_Signed
				,Ceding_Commission_Original_Signed
				,Gross_Brokerage_USD_Signed
				,Gross_Brokerage_Original_Signed
				,Miscellaneous_Expenses_USD_Signed
				,Miscellaneous_Expenses_Original_Signed
				,Net_Brokerage_USD_Signed
				,Net_Brokerage_Original_Signed
				,Survey_Fees_USD_Signed
				,Survey_Fees_Original_Signed
				,Tax_USD_Signed
				,Tax_Original_Signed
				,Engineering_Fees_USD_Signed
				,Engineering_Fees_Original_Signed
				,Brokerage_USD_Signed
				,Brokerage_Original_Signed
				,Commission_USD_Signed
				,Commission_Original_Signed
				,Written_Premium_USD_Reporting
				,Written_Premium_Original_Reporting
				,Written_Premium_Net_USD_Reporting
				,Written_Premium_Net_Original_Reporting
				,Ceding_Commission_USD_Reporting
				,Ceding_Commission_Original_Reporting
				,Gross_Brokerage_USD_Reporting
				,Gross_Brokerage_Original_Reporting
				,Miscellaneous_Expenses_USD_Reporting
				,Miscellaneous_Expenses_Original_Reporting
				,Net_Brokerage_USD_Reporting
				,Net_Brokerage_Original_Reporting
				,Survey_Fees_USD_Reporting
				,Survey_Fees_Original_Reporting
				,Tax_USD_Reporting
				,Tax_Original_Reporting
				,Engineering_Fees_USD_Reporting
				,Engineering_Fees_Original_Reporting
				,Brokerage_USD_Reporting
				,Brokerage_Original_Reporting
				,Commission_USD_Reporting
				,Commission_Original_Reporting
				,AssuredRegionCode
				,AssuredRegionName
				,AssuredCountryCode
				,AssuredCountryName
				,AssuredStateCode
				,AssuredStateName
				,RiskLocationRegionCode
				,RiskLocationRegionName
				,RiskLocationCountryCode
				,RiskLocationCountryName
				,RiskLocationStateCode
				,RiskLocationStateName
				,LineOfBusinessCode
				,LineOfBusinessName
				,PolicyTypeCode
				,PolicyTypeName
				,UMR
				,LloydsPolicyTypeCode
				,RiskCode
				,ProductGroupCode
				,DepartmentCode
				,COB
				,LloydsLeader
				,ReportingROE
				,LloydsCountryCode
				,ReturnPremiumCCY
				,BrokerCode
				,YOA
				,Class
				,SingleRiskFlag
				,DistributionChannel
				,SettlementCurrency
				,SettlementExchangeDifference
				,FILCode
				,FILCode2
				,FILCode4
				,BenchmarkPrice
				,SIF_OIF
				,ReturnPremiumROE
				,BrokerOrderPct
				,PolicyPremiumCurrency
				,PolicyPremiumROE
				,Written_Premium_Policy_100Percent
				,Written_Premium_Net_Policy_100Percent
				,Written_Premium_Policy
				,Written_Premium_Net_Policy
				,Written_Premium_Policy_Signed
				,Written_Premium_Net_Policy_Signed
				,Written_Premium_Policy_Reporting
				,Written_Premium_Net_Policy_Reporting
				,PolicyLimitCurrency
				,PolicyLimitOrig
				,PolicyLimitUSD
				,PolicyLimitROE
				,PolicyExcessOrig
				,PolicyExcessUSD
				,PolicyExposureOrig_Reporting
				,PolicyExposureUSD_Reporting
				,ActualSignedLinePercent
				,TIVCCY
				,TIVROE
				,TIVOrig
				,TIVUSD
				,Written_Premium_Return_Reporting
				,Written_Premium_Net_Return_Reporting
				,Written_Premium_AcquisitionCost_Return_Reporting
				,SignedLinePercentReporting
				,Written_Premium_Return_Reporting_100Percent
				,Written_Premium_Net_Return_Reporting_100Percent
				,Written_Premium_Net_CNV_Reporting
				,Written_Premium_CNV_Reporting
				,Written_Premium_CNV_Reporting_100Percent
				,CessionPercentage
				,ReturnSettlementROE
				,SettlementExchangeDifference_Return_Reporting
				,SettlementExchangeDifference_CNV_Reporting
				,ReturnSettlementCCY
				,DeductionPct
				,AccountingPeriod
				,PolicyRiskLocationCountryName
				,PolicyLloydsCountryCode
				,PredictedSettlementCCY
				,PredictedSettlementROE
				,T2Code
				,T9Code
				,TrustFundCode
				,TrustFundName
				,SettlementROE_Signed
				,PolicyExposureOrig
				,PolicyExposureUSD
				,PolicyExposureOrig_Signed
				,PolicyExposureUSD_Signed
				,SegmentalClassFlag
				,SegmentalClass
				,SegmentalClassFlagKey
				,PolicySigningStatus
				,PremiumWarrantyFlag
				,PremiumWarrantyCode
				,PremiumWarrantyDesc
				,ActualBenchmarkLossRatioPercent
				,COBBusinessPlanLossRatioPercent
				,CashNetSettlement)



				SELECT
				BusinessType
				,PolicyNumber
				,PolicyStatus
				,PolicySectionDetailCode
				,SectionReference
				,SectionStatus
				,InceptionDate
				,ExpiryDate
				,ActiveDate
				,BrokerCompany
				,AssuredCompany
				,ProductGroup
				,Department
				,Branch
				,LloydsLeader1Description
				,LloydsLeader2Description
				,PUCCode
				,PUC
				,Underwriter
				,WrittenLinePercent
				,EstimatedLinePercent
				,SignedLinePercent
				,OriginalCurrencyCode
				,Written_Premium_USD
				,Written_Premium_Original
				,Written_Premium_Net_USD
				,Written_Premium_Net_Original
				,Ceding_Commission_USD
				,Ceding_Commission_Original
				,Gross_Brokerage_USD
				,Gross_Brokerage_Original
				,Miscellaneous_Expenses_USD
				,Miscellaneous_Expenses_Original
				,Net_Brokerage_USD
				,Net_Brokerage_Original
				,Survey_Fees_USD
				,Survey_Fees_Original
				,Tax_USD
				,Tax_Original
				,Engineering_Fees_USD
				,Engineering_Fees_Original
				,Brokerage_USD
				,Brokerage_Original
				,Commission_USD
				,Commission_Original
				,Written_Premium_USD_100Percent
				,Written_Premium_Original_100Percent
				,Written_Premium_Net_USD_100Percent
				,Written_Premium_Net_Original_100Percent
				,Ceding_Commission_USD_100Percent
				,Ceding_Commission_Original_100Percent
				,Gross_Brokerage_USD_100Percent
				,Gross_Brokerage_Original_100Percent
				,Miscellaneous_Expenses_USD_100Percent
				,Miscellaneous_Expenses_Original_100Percent
				,Net_Brokerage_USD_100Percent
				,Net_Brokerage_Original_100Percent
				,Survey_Fees_USD_100Percent
				,Survey_Fees_Original_100Percent
				,Tax_USD_100Percent
				,Tax_Original_100Percent
				,Engineering_Fees_USD_100Percent
				,Engineering_Fees_Original_100Percent
				,Brokerage_USD_100Percent
				,Brokerage_Original_100Percent
				,Commission_USD_100Percent
				,Commission_Original_100Percent
				,Written_Premium_USD_Signed
				,Written_Premium_Original_Signed
				,Written_Premium_USD_Net_Signed
				,Written_Premium_Original_Net_Signed
				,Ceding_Commission_USD_Signed
				,Ceding_Commission_Original_Signed
				,Gross_Brokerage_USD_Signed
				,Gross_Brokerage_Original_Signed
				,Miscellaneous_Expenses_USD_Signed
				,Miscellaneous_Expenses_Original_Signed
				,Net_Brokerage_USD_Signed
				,Net_Brokerage_Original_Signed
				,Survey_Fees_USD_Signed
				,Survey_Fees_Original_Signed
				,Tax_USD_Signed
				,Tax_Original_Signed
				,Engineering_Fees_USD_Signed
				,Engineering_Fees_Original_Signed
				,Brokerage_USD_Signed
				,Brokerage_Original_Signed
				,Commission_USD_Signed
				,Commission_Original_Signed
				,Written_Premium_USD_Reporting
				,Written_Premium_Original_Reporting
				,Written_Premium_Net_USD_Reporting
				,Written_Premium_Net_Original_Reporting
				,Ceding_Commission_USD_Reporting
				,Ceding_Commission_Original_Reporting
				,Gross_Brokerage_USD_Reporting
				,Gross_Brokerage_Original_Reporting
				,Miscellaneous_Expenses_USD_Reporting
				,Miscellaneous_Expenses_Original_Reporting
				,Net_Brokerage_USD_Reporting
				,Net_Brokerage_Original_Reporting
				,Survey_Fees_USD_Reporting
				,Survey_Fees_Original_Reporting
				,Tax_USD_Reporting
				,Tax_Original_Reporting
				,Engineering_Fees_USD_Reporting
				,Engineering_Fees_Original_Reporting
				,Brokerage_USD_Reporting
				,Brokerage_Original_Reporting
				,Commission_USD_Reporting
				,Commission_Original_Reporting
				,AssuredRegionCode
				,AssuredRegionName
				,AssuredCountryCode
				,AssuredCountryName
				,AssuredStateCode
				,AssuredStateName
				,RiskLocationRegionCode
				,RiskLocationRegionName
				,RiskLocationCountryCode
				,RiskLocationCountryName
				,RiskLocationStateCode
				,RiskLocationStateName
				,LineOfBusinessCode
				,LineOfBusinessName
				,PolicyTypeCode
				,PolicyTypeName
				,UMR
				,LloydsPolicyTypeCode
				,RiskCode
				,ProductGroupCode
				,DepartmentCode
				,COB
				,LloydsLeader
				,ReportingROE
				,LloydsCountryCode
				,ReturnPremiumCCY
				,BrokerCode
				,YOA
				,Class
				,SingleRiskFlag
				,DistributionChannel
				,SettlementCurrency
				,SettlementExchangeDifference
				,FILCode
				,FILCode2
				,FILCode4
				,BenchmarkPrice
				,SIF_OIF
				,ReturnPremiumROE
				,BrokerOrderPct
				,PolicyPremiumCurrency
				,PolicyPremiumROE
				,Written_Premium_Policy_100Percent
				,Written_Premium_Net_Policy_100Percent
				,Written_Premium_Policy
				,Written_Premium_Net_Policy
				,Written_Premium_Policy_Signed
				,Written_Premium_Net_Policy_Signed
				,Written_Premium_Policy_Reporting
				,Written_Premium_Net_Policy_Reporting
				,PolicyLimitCurrency
				,PolicyLimitOrig
				,PolicyLimitUSD
				,PolicyLimitROE
				,PolicyExcessOrig
				,PolicyExcessUSD
				,PolicyExposureOrig_Reporting
				,PolicyExposureUSD_Reporting
				,ActualSignedLinePercent
				,TIVCCY
				,TIVROE
				,TIVOrig
				,TIVUSD
				,Written_Premium_Return_Reporting
				,Written_Premium_Net_Return_Reporting
				,Written_Premium_AcquisitionCost_Return_Reporting
				,SignedLinePercentReporting
				,Written_Premium_Return_Reporting_100Percent
				,Written_Premium_Net_Return_Reporting_100Percent
				,Written_Premium_Net_CNV_Reporting
				,Written_Premium_CNV_Reporting
				,Written_Premium_CNV_Reporting_100Percent
				,CessionPercentage
				,ReturnSettlementROE
				,SettlementExchangeDifference_Return_Reporting
				,SettlementExchangeDifference_CNV_Reporting
				,ReturnSettlementCCY
				,DeductionPct
				,AccountingPeriod
				,PolicyRiskLocationCountryName
				,PolicyLloydsCountryCode
				,PredictedSettlementCCY
				,PredictedSettlementROE
				,T2Code
				,T9Code
				,TrustFundCode
				,TrustFundName
				,SettlementROE_Signed
				,PolicyExposureOrig
				,PolicyExposureUSD
				,PolicyExposureOrig_Signed
				,PolicyExposureUSD_Signed
				,SegmentalClassFlag
				,SegmentalClass
				,SegmentalClassFlagKey
				,PolicySigningStatus
				,PremiumWarrantyFlag
				,PremiumWarrantyCode
				,PremiumWarrantyDesc
				,ActualBenchmarkLossRatioPercent
				,COBBusinessPlanLossRatioPercent
				,CashNetSettlement
				FROM edw_Staging.dbo.tbl_staging_lookup_lloyds_genius


						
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

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

