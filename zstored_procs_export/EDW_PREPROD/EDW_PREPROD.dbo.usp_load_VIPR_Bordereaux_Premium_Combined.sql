-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_VIPR_Bordereaux_Premium_Combined

-- EXEC [dbo].[usp_load_VIPR_Bordereaux_Premium_Combined]
CREATE PROCEDURE dbo.usp_load_VIPR_Bordereaux_Premium_Combined
AS

    /*****************************************************************************
    **        Name:    dbo.usp_load_VIPR_Bordereaux_Premium_Combined
    **        Desc:    Truncates and loads table with data from AW_SRC
    **
    **        Date:          Author:            Description:
    **        ----------    -----------------  ---------------------------------------
    **        2020\02\01    Colin Daley        Initial version.
    **        2022\04\07    Robert Mc Gonigle  Changed Signed_Line_Percent column to handle '#NULL' string.
    **        Apr/03/2023   Subodh Kulkarni    SD-217021 - Need to fix policy# 'AWCDO1600/1079553' with 'O'. It should be with '0' i.e 'AWCD01600/1079553' 
    **        2023-05-05    colin daley        SES-33 add uploadid for ELTO project
    **        2024-09-24    Seva Posviatenko   SD-283874 - Added new data elements to VIPR
    **        2024-11-14    Seva Posviatenko   POD-53 - Added new data elements to VIPR for project GOLD 
    **        2024-12-17    Seva Posviatenko   POD-53 - Updated definitions of the 4 columns for project GOLD 
    ******************************************************************************/
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SET NOCOUNT ON;

-- SET ANSI_WARNINGS OFF 
DECLARE @vs_process_name VARCHAR(100),
    @vn_last_processed_event_id BIGINT,
    @vn_max_event_id BIGINT,
    @vdt_process_start_datetime DATETIME,
    @vdt_process_end_datetime DATETIME,
    @vn_rows_processed BIGINT,
    @vdt_data_datetime DATETIME,
    @vs_user_message VARCHAR(8000),
    @vn_error INT,
    @vn_error_severity INT,
    @vn_error_state INT,
    @vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY
    BEGIN TRANSACTION;
    
    TRUNCATE TABLE dbo.VIPR_Bordereaux_Premium_Combined;

    INSERT INTO dbo.VIPR_Bordereaux_Premium_Combined
           (
            [ETLLoadID],
            [Binder_UMR],
            [Unique_Market_Reference],
            [Bordereaux_Period],
            [Bordereaux_Period_End],
            [Brokerage_Amount],
            [Brokerage_Percent],
            [Class_Of_Business],
            [Risk_Code],
            [Section],
            [Coverholder_Name],
            [Deductible_Amount],
            [Deductible_Basis],
            [Deductible_Currency],
            [Final_Net_Premium],
            [Settlement_Currency_Final_Net_Premium_],
            [Rate_of_Exchange_Net_Premium],
            [Settlement_Currency_Code_Net_Premium],
            [Insured_Address],
            [Policyholder_Type],
            [Revenue_or_Turnover],
            [Total_Number_of_Employees],
            [Reason_For_Cancellation],
            [Insured_Postcode_or_Zip_Code],
            [Insured_Country],
            [Insured_State_or_Province],
            [Insured_First_Name],
            [Insured_Full_Name_or_Company_Name],
            [Internal_Reference],
            [Line_Type],
            [Year_of_Account],
            [Location_of_Risk_Country],
            [Location_of_Risk_State_or_Province],
            [Location_of_Risk_Address],
            [Location_of_Risk_County],
            [Location_of_Risk_Postcode_or_Zip_Code],
            [Other_Fees_Amount],
            [Other_Fees_Description],
            [Policy_Identifier],
            [Policy_Issuance_Date],
            [Certificate_Ref],
            [Reporting_Period_End_Date],
            [Reporting_Period_Start_Date],
            [Risk_Expiry_Date],
            [Risk_Inception_Date],
            [Sum_Insured_Amount],
            [Sum_Insured_Currency],
            [Tax_1_Administered_by],
            [Tax_1_Amount_of_Taxable_Premium],
            [Tax_1_Jurisdiction],
            [Tax_1_Payable_by],
            [Tax_1_Percent],
            [Tax_1_Amount],
            [Tax_1_Type],
            [Tax_2_Administered_by],
            [Tax_2_Amount_of_Taxable_Premium],
            [Tax_2_Jurisdiction],
            [Tax_2_Payable_by],
            [Tax_2_Percent],
            [Tax_2_Amount],
            [Tax_2_Type],
            [Tax_3_Administered_by],
            [Tax_3_Amount_of_Taxable_Premium],
            [Tax_3_Jurisdiction],
            [Tax_3_Payable_by],
            [Tax_3_Percent],
            [Tax_3_Amount],
            [Tax_3_Type],
            [Tax_4_Administered_by],
            [Tax_4_Amount_of_Taxable_Premium],
            [Tax_4_Jurisdiction],
            [Tax_4_Payable_by],
            [Tax_4_Percent],
            [Tax_4_Amount],
            [Tax_4_Type],
            [Effective_Date_of_Endorsement],
            [Expiry_Date_of_Endorsement],
            [Commission_Amount],
            [Commission_Percent],
            [Gross_Premium_Paid_This_Time],
            [Net_Premium_To_London],
            [Original_Currency_Code],
            [Terrorism_Premium],
            [Total_Taxes_and_Levies],
            [Settlement_Currency_Gross_Premium_Paid_This_Time],
            [Settlement_Currency_Rate_of_Exchange],
            [Settlement_Currency_Code],
            [Transaction_Type_OP_Etc],
            [Type_of_Insurance],
            [Upload_Date],
            [Declaration_Reference],
            [ERN_Reference],
            [ERN_Required],
            [Internal_Section_Type],
            [Master_Policy_Reference],
            [No_of_Single_Lives],
            [Signed_Line_Percent],
            [uploadid],
            [User_BusinessInterruptionDeclaredValues],
            [User_ContentsDeclaredValues],
            [User_BuildingDeclaredValues],
            [User_RentDeclaredValues],
            [User_Stock],
            [User_BusinessInterruptionPeriod],
	        [UserFields_BankLoanReferenceNumber],
	        [UserFields_InterestRateIndicator],
	        [UserFields_LoanAmortizationMethod],
	        [GOLD_Gross_area_of_property],
	        [GOLD_Net_area_of_property],
	        [UserFields_ApprovedLoanTenorInMonths],
	        [UserFields_LoanDrawdownDate],
	        [UserFields_DebtToIncomeRatio],
	        [UserFields_ApprovedLoanAmount],
	        [UserFields_CurrentOutstandingLoanBalance],
	        [UserFields_HiborLoanIndicator],
	        [UserFields_InvestmentPropertyIndicator],
	        [UserFields_NetPurchasePrice],
	        [UserFields_TotalDebtToIncomeRatio],
	        [UserFields_Borrower1Name],
	        [UserFields_Borrower2Name],
	        [UserFields_Borrower3Name],
	        [UserFields_Borrower4Name],
	        [UserFields_Borrower5Name],
	        [UserFields_Guarantor1Name],
	        [UserFields_Guarantor2Name],
	        [UserFields_Guarantor3Name],
	        [UserFields_DevelopmentName],
	        [UserFields_Address1],
	        [UserFields_Address2],
	        [UserFields_Address3],
	        [GOLD_Year_of_Property],
	        [UserFields_TotalSalary],
	        [UserFields_TotalDebtOfAllObligors],
	        [UserFields_Borrower1EmploymentType],
	        [UserFields_Borrower2EmploymentType],
	        [UserFields_Borrower3EmploymentType],
	        [UserFields_Borrower4EmploymentType],
	        [UserFields_Borrower5EmploymentType],
	        [UserFields_Guarantor1EmploymentType],
	        [GOLD_Guarantor2EmploymentType],
	        [GOLD_Guarantor3EmploymentType],
	        [GOLD_Borrower1DOB],
	        [GOLD_Borrower2DOB],
	        [GOLD_Borrower3DOB],
	        [GOLD_Borrower4DOB],
	        [GOLD_Borrower5DOB],
	        [GOLD_Guarantor1DOB],
	        [GOLD_Guarantor2DOB],
	        [GOLD_Guarantor3DOB],
	        [GOLD_MIPLTVThreshold],
	        [GOLD_DateOfSigningOfS&P],
	        [UserFields_MIPPremiumPaymentMethod],
	        [UserFields_RegionOfProperty],
	        [UserFields_PropertyValuationDate],
	        [UserFields_LTVAtOrigination],
	        [UserFields_NetInterestRateChargedOnLoan],
	        [UserFields_PurchasePriceStatedOnS&P],
	        [UserFields_MarketValueQuotedByValuer],
	        [UserFields_MaxLTV],
	        [UserFields_MIPPremiumAmountPaid],
	        [UserFields_ActualPremiumDiscountPercentage],
	        [UserFields_Cash_OutIndicator],
	        [GOLD_FloorLTV],
	        [GOLD_NameOfBank],
	        [GOLD_InsuranceInForce],
	        [GOLD_RiskInForce],
	        [GOLD_MI_NUMBER],
	        [GOLD_New_Coverage],
	        [GOLD_Levy],
	        [GOLD_Non_Delegated],
	        [GOLD_MIPVersion],
	        [GOLD_Original_Loan],
	        [GOLD_OriginalDDDate],
	        [GOLD_NewLoanNo],
	        [GOLD_ReasonForChange]
)

    SELECT  [ETLLoadID],
            [Binder_UMR] AS [Binder_UMR],
            [BinderReferenceAtLeastOneToBeShown_UniqueMarketReferenceUMR] AS [Unique_Market_Reference],
            CAST([BordereauxPeriod] AS DATETIME) AS [Bordereaux_Period],
            CAST([BordereauxPeriodEnd] AS DATETIME) AS [Bordereaux_Period_End],
            [Brokerage_BrokerageAmountOriginalCurrency] AS [Brokerage_Amount],
            [Brokerage_BrokeragePercentOfGrossPremium] AS [Brokerage_Percent],
            [ClassOfBusinessAtLeastOneToBeShown_ClassOfBusiness] AS [Class_Of_Business],
            [ClassOfBusinessAtLeastOneToBeShown_RiskCode] AS [Risk_Code],
            [Section] AS [Section],
            [Coverholder_CoverholderName] AS [Coverholder_Name],
            [Deductible_Amount] AS [Deductible_Amount],
            [Deductible_Basis] AS [Deductible_Basis],
            [Deductible_Currency] AS [Deductible_Currency],
            [FinalNetPremium_FinalNetPremiumOriginalCurrency] AS [Final_Net_Premium],
            [FinalNetPremium_FinalNetPremiumSettlementCurrency] AS [Settlement_Currency_Final_Net_Premium_],
            [FinalNetPremium_RateOfExchange] AS [Rate_of_Exchange_Net_Premium],
            [FinalNetPremium_SettlementCurrency] AS [Settlement_Currency_Code_Net_Premium],
            [InsuredOrReinsured_FurtherDetails_Address] AS [Insured_Address],
            [InsuredOrReinsured_FurtherDetails_Part2_Insured_PolicyholderType] AS [Policyholder_Type],
            [InsuredOrReinsured_FurtherDetails_Part2_Insured_RevenueOrTurnover] AS [Revenue_or_Turnover],
            [InsuredOrReinsured_FurtherDetails_Part2_Insured_TotalNumberOfEmployees] AS [Total_Number_of_Employees],
            [InsuredOrReinsured_FurtherDetails_Part2_ReasonForCancellation] AS [Reason_For_Cancellation],
            [InsuredOrReinsured_FurtherDetails_PostcodeZipCodeOrSimilar] AS [Insured_Postcode_or_Zip_Code],
            [InsuredOrReinsuredIfReinsurance_Country] AS [Insured_Country],
            [InsuredOrReinsuredIfReinsurance_CountrySub_Division_StateProvinceTerritoryCantonEtc] AS [Insured_State_or_Province],
            [InsuredOrReinsuredIfReinsurance_FirstName] AS [Insured_First_Name],
            [InsuredOrReinsuredIfReinsurance_FullNameLastNameOrCompanyName] AS [Insured_Full_Name_or_Company_Name],
            [Internalreference] AS [Internal_Reference],
            [Linetype] AS [Line_Type],
            [LloydsRef_YearOfAccount] AS [Year_of_Account],
            [LocationOfRisk_Country] AS [Location_of_Risk_Country],
            [LocationOfRisk_CountrySub_Division_StateProvinceTerritoryCantonEtc] AS [Location_of_Risk_State_or_Province],
            [LocationOfRisk_FurtherDetails_Address] AS [Location_of_Risk_Address],
            [LocationOfRisk_FurtherDetails_County] AS [Location_of_Risk_County],
            [LocationOfRisk_FurtherDetails_PostcodeZipCodeOrSimilar] AS [Location_of_Risk_Postcode_or_Zip_Code],
            [OtherFeesOrDeductions_Amount] AS [Other_Fees_Amount],
            [OtherFeesOrDeductions_Description] AS [Other_Fees_Description],
            [PolicyIdentifier] AS [Policy_Identifier],
            [PolicyIssuance_PolicyIssuanceDate] AS [Policy_Issuance_Date],
            [Ref_CertificateRef] AS [Certificate_Ref],
            [ReportingPeriod_ReportingPeriodEndDate] AS [Reporting_Period_End_Date],
            [ReportingPeriod_ReportingPeriodStartDate] AS [Reporting_Period_Start_Date],
            [RiskDetails_RiskExpiryDate] AS [Risk_Expiry_Date],
            [RiskDetails_RiskInceptionDate] AS [Risk_Inception_Date],
            [SumInsured_Amount] AS [Sum_Insured_Amount],
            [SumInsured_Currency] AS [Sum_Insured_Currency],
            [TaxOrLevyOrParaFiscalCharge1_AdministeredBy] AS [Tax_1_Administered_by],
            [TaxOrLevyOrParaFiscalCharge1_AmountOfTaxablePremium] AS [Tax_1_Amount_of_Taxable_Premium],
            [TaxOrLevyOrParaFiscalCharge1_Jurisdiction_CountryStateProvinceTerritory] AS [Tax_1_Jurisdiction],
            [TaxOrLevyOrParaFiscalCharge1_PayableBy] AS [Tax_1_Payable_by],
            [TaxOrLevyOrParaFiscalCharge1_Percent] AS [Tax_1_Percent],
            [TaxOrLevyOrParaFiscalCharge1_TaxAmount] AS [Tax_1_Amount],
            [TaxOrLevyOrParaFiscalCharge1_TaxType] AS [Tax_1_Type],
            [TaxOrLevyOrParaFiscalCharge2_AdministeredBy] AS [Tax_2_Administered_by],
            [TaxOrLevyOrParaFiscalCharge2_AmountOfTaxablePremium] AS [Tax_2_Amount_of_Taxable_Premium],
            [TaxOrLevyOrParaFiscalCharge2_Jurisdiction_CountryStateProvinceTerritory] AS [Tax_2_Jurisdiction],
            [TaxOrLevyOrParaFiscalCharge2_PayableBy] AS [Tax_2_Payable_by],
            [TaxOrLevyOrParaFiscalCharge2_Percent] AS [Tax_2_Percent],
            [TaxOrLevyOrParaFiscalCharge2_TaxAmount] AS [Tax_2_Amount],
            [TaxOrLevyOrParaFiscalCharge2_TaxType] AS [Tax_2_Type],
            [TaxOrLevyOrParaFiscalCharge3_AdministeredBy] AS [Tax_3_Administered_by],
            [TaxOrLevyOrParaFiscalCharge3_AmountOfTaxablePremium] AS [Tax_3_Amount_of_Taxable_Premium],
            [TaxOrLevyOrParaFiscalCharge3_Jurisdiction_CountryStateProvinceTerritory] AS [Tax_3_Jurisdiction],
            [TaxOrLevyOrParaFiscalCharge3_PayableBy] AS [Tax_3_Payable_by],
            [TaxOrLevyOrParaFiscalCharge3_Percent] AS [Tax_3_Percent],
            [TaxOrLevyOrParaFiscalCharge3_TaxAmount] AS [Tax_3_Amount],
            [TaxOrLevyOrParaFiscalCharge3_TaxType] AS [Tax_3_Type],
            [TaxOrLevyOrParaFiscalCharge4_AdministeredBy] AS [Tax_4_Administered_by],
            [TaxOrLevyOrParaFiscalCharge4_AmountOfTaxablePremium] AS [Tax_4_Amount_of_Taxable_Premium],
            [TaxOrLevyOrParaFiscalCharge4_Jurisdiction_CountryStateProvinceTerritory] AS [Tax_4_Jurisdiction],
            [TaxOrLevyOrParaFiscalCharge4_PayableBy] AS [Tax_4_Payable_by],
            [TaxOrLevyOrParaFiscalCharge4_Percent] AS [Tax_4_Percent],
            [TaxOrLevyOrParaFiscalCharge4_TaxAmount] AS [Tax_4_Amount],
            [TaxOrLevyOrParaFiscalCharge4_TaxType] AS [Tax_4_Type],
            [Transaction_EffectiveDateOfEndorsementEtc] AS [Effective_Date_of_Endorsement],
            [Transaction_ExpiryDateOfEndorsementEtc] AS [Expiry_Date_of_Endorsement],
            [Transaction_OriginalCurrency_CommissionAmount] AS [Commission_Amount],
            [Transaction_OriginalCurrency_CommissionPercent] AS [Commission_Percent],
            [Transaction_OriginalCurrency_GrossPremiumPaidThisTime] AS [Gross_Premium_Paid_This_Time],
            [Transaction_OriginalCurrency_NetPremiumToLondon] AS [Net_Premium_To_London],
            [Transaction_OriginalCurrency_OriginalCurrency] AS [Original_Currency_Code],
            [Transaction_OriginalCurrency_TerrorismPremium] AS [Terrorism_Premium],
            [Transaction_OriginalCurrency_TotalTaxesAndLevies] AS [Total_Taxes_and_Levies],
            [Transaction_SettlementCurrency_GrossPremiumPaidThisTime] AS [Settlement_Currency_Gross_Premium_Paid_This_Time],
            [Transaction_SettlementCurrency_RateOfExchange] AS [Settlement_Currency_Rate_of_Exchange],
            [Transaction_SettlementCurrency_SettlementCurrency] AS [Settlement_Currency_Code],
            [Transaction_TransactionType_OriginalPremiumEtc] AS [Transaction_Type_OP_Etc],
            [Typeofinsurance] AS [Type_of_Insurance],
            [UploadDate] AS [Upload_Date],
            [User_DeclarationReference] AS [Declaration_Reference],
            [User_ERNReference] AS [ERN_Reference],
            [User_ERNRequired] AS [ERN_Required],
            [User_InternalSectionType] AS [Internal_Section_Type],
            --SD-217021 - Need to fix MasterpolicyRef# 'AWCDO1600/1079553' with 'O' It should be with '0' i.e 'AWCD01600/1079553'
            --[User_MasterPolicyReference] AS [Master_Policy_Reference],
            (CASE [User_MasterPolicyReference] WHEN 'AWCDO1600/1079553' THEN 'AWCD01600/1079553' ELSE [User_MasterPolicyReference] END)  AS [Master_Policy_Reference],
            [User_NoOfSingleLives] AS [No_of_Single_Lives],
            --CAST(NULLIF([User_SignedLinePercent],'#DIV0') AS [decimal](30, 10)) AS [Signed_Line_Percent]
            CAST((CASE WHEN User_SignedLinePercent IN ('#DIV0', '#NULL') THEN NULL ELSE User_SignedLinePercent END) AS [decimal](30, 10)) AS [Signed_Line_Percent],
            uploadid,
            [User_BusinessInterruptionDeclaredValues],
            [User_ContentsDeclaredValues],
            [User_BuildingDeclaredValues],
            [User_RentDeclaredValues],
            [User_Stock],
            [User_BusinessInterruptionPeriod],
	        [UserFields_BankLoanReferenceNumber],
	        [UserFields_InterestRateIndicator],
	        [UserFields_LoanAmortizationMethod],
	        [GOLD_Gross_area_of_property],
	        [GOLD_Net_area_of_property],
	        [UserFields_ApprovedLoanTenorInMonths],
	        [UserFields_LoanDrawdownDate],
	        [UserFields_DebtToIncomeRatio],
	        [UserFields_ApprovedLoanAmount],
	        [UserFields_CurrentOutstandingLoanBalance],
	        [UserFields_HiborLoanIndicator],
	        [UserFields_InvestmentPropertyIndicator],
	        [UserFields_NetPurchasePrice],
	        [UserFields_TotalDebtToIncomeRatio],
	        [UserFields_Borrower1Name],
	        [UserFields_Borrower2Name],
	        [UserFields_Borrower3Name],
	        [UserFields_Borrower4Name],
	        [UserFields_Borrower5Name],
	        [UserFields_Guarantor1Name],
	        [UserFields_Guarantor2Name],
	        [UserFields_Guarantor3Name],
	        [UserFields_DevelopmentName],
	        [UserFields_Address1],
	        [UserFields_Address2],
	        [UserFields_Address3],
	        [GOLD_Year_of_Property],
	        [UserFields_TotalSalary],
	        [UserFields_TotalDebtOfAllObligors],
	        [UserFields_Borrower1EmploymentType],
	        [UserFields_Borrower2EmploymentType],
	        [UserFields_Borrower3EmploymentType],
	        [UserFields_Borrower4EmploymentType],
	        [UserFields_Borrower5EmploymentType],
	        [UserFields_Guarantor1EmploymentType],
	        [GOLD_Guarantor2EmploymentType],
	        [GOLD_Guarantor3EmploymentType],
	        [GOLD_Borrower1DOB],
	        [GOLD_Borrower2DOB],
	        [GOLD_Borrower3DOB],
	        [GOLD_Borrower4DOB],
	        [GOLD_Borrower5DOB],
	        [GOLD_Guarantor1DOB],
	        [GOLD_Guarantor2DOB],
	        [GOLD_Guarantor3DOB],
	        [GOLD_MIPLTVThreshold],
	        [GOLD_DateOfSigningOfS&P],
	        [UserFields_MIPPremiumPaymentMethod],
	        [UserFields_RegionOfProperty],
	        [UserFields_PropertyValuationDate],
	        [UserFields_LTVAtOrigination],
	        [UserFields_NetInterestRateChargedOnLoan],
	        [UserFields_PurchasePriceStatedOnS&P],
	        [UserFields_MarketValueQuotedByValuer],
	        [UserFields_MaxLTV],
	        [UserFields_MIPPremiumAmountPaid],
	        [UserFields_ActualPremiumDiscountPercentage],
	        [UserFields_Cash_OutIndicator],
	        [GOLD_FloorLTV],
	        [GOLD_NameOfBank],
	        [GOLD_InsuranceInForce],
	        [GOLD_RiskInForce],
	        [GOLD_MI_NUMBER],
	        [GOLD_New_Coverage],
	        [GOLD_Levy],
	        [GOLD_Non_Delegated],
	        [GOLD_MIPVersion],
	        [GOLD_Original_Loan],
	        [GOLD_OriginalDDDate],
	        [GOLD_NewLoanNo],
	        [GOLD_ReasonForChange]
    FROM [AW_SRC].[VIPR_Warehouse].[Bordereaux_Premium_Combined];

    /*Gather info for etl_controller*/
    SET @vn_rows_processed = ROWCOUNT_BIG();
    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime = (
            SELECT sql_date
            FROM ETL.dbo.day
            WHERE today = 1
            );

    /*Update etl_controller:*/
    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error,
        @ps_comment = NULL,
        @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;
END TRY

BEGIN CATCH
    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SET @vs_user_message = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/
    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error,
        @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */
    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name,
        @user_message = @vs_user_message,
        @status = 0,
        @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/
    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR (
            @vs_user_message,
            @vn_error_severity,
            @vn_error_state
            );
END CATCH;
