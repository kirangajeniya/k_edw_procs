-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_VIPR_Bordereaux_LloydsClaim


-- exec [EDW_PREPROD].[dbo].[usp_load_VIPR_Bordereaux_LloydsClaim]
CREATE PROCEDURE [dbo].[usp_load_VIPR_Bordereaux_LloydsClaim]
AS 
	/*****************************************************************************
	**		Name:	dbo.usp_load_VIPR_Bordereaux_LloydsClaim
	**		Desc:	Truncates and loads table with data from AW_SRC
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2020\02\01	Colin Daley			Initial version.
	**		2023\02\08	Sonal Pathak		SD-223885 Loading "User_SignedLinePercent" field from VIPR_Bordereaux_Premium_Combined table
	**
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
	
	TRUNCATE TABLE dbo.VIPR_Bordereaux_LloydsClaim;

	WITH CTE_SignedLine AS
	(
		SELECT PolicyIdentifier, User_SignedLinePercent, 
				ROW_NUMBER() OVER (PARTITION BY PolicyIdentifier ORDER BY (SELECT 1)) AS RowVal
		FROM [AW_SRC].[VIPR_Warehouse].[Bordereaux_Premium_Combined]
	)
	INSERT INTO dbo.VIPR_Bordereaux_LloydsClaim
           ([ETLLoadID]
		    ,[Internal_Reference]
			,[Binder_UMR]
			,[Certificate_Reference]
			,[Claim_Reference]
			,[Risk_Code]
			,[Risk_Location_Country]
			,[Insured_Details_Country]
			,[Upload_Date]
			,[Original_Currency]
			,[Date_Of_Loss_From]
			,[Date_Claim_Made]
			,[Location_Of_Loss_Country]
			,[Claimant_Name]
			,[Claim_Status]
			,[Paid_This_Month_Indemnity]
			,[Paid_This_Month_Fees]
			,[Reserve_Indemnity]
			,[Reserve_Fees]
			,[Loss_Description]
			,[Audit_AcceptedBy]
			,[Audit_Notes]
			,[Audit_SpecialAcceptance]
			,[BordereauxPeriod]
			,[BordereauxPeriodEnd]
			,[Catastrophe_Name]
			,[Denial]
			,[Lloyds_Cat_Code]
			,[Refer_To_Underwriters]
			,[Date_Claim_Opened]
			,[Contract_Expiry]
			,[Contract_Inception]
			,[Coverholder_Name]
			,[Policy_Or_Group_Ref]
			,[Section_No]
			,[UMR]
			,[Created_Date]
			,[Year_Of_Account]
			,[Reason_For_Denial]
			,[Full_Name_Or_Company_Name]
			,[Line_type]
			,[Postcode/Zip_Code_Or_Similar]
			,[NumberOfErrors]
			,[NumberOfWarnings]
			,[Policyhasbeenrestated]
			,[Policyidentifier]
			,[Risk_Expiry_Date]
			,[Risk_Inception_Date]
			,[Sum_Insured_Amount]
			,[Previously_Paid_Fees]
			,[Previously_Paid_Indemnity]
			,[Total_Incurred]
			,[Total_Incurred_Fees]
			,[Total_Incurred_Indemnity]
			,[User_Production_Month]
			,[User_SignedLinePercent]
			)

	SELECT LC.[ETLLoadID]
			,LC.[InternalReference] AS [Internal_Reference]
			,LC.[Binder_UMR] AS [Binder_UMR]
			,LC.[References_CertificateReference] AS [Certificate_Reference]
			,LC.[References_ClaimReference] AS [Claim_Reference]
			,LC.[ContractDetails_RiskCode] AS [Risk_Code]
			,LC.[LocationOfRisk_Country] AS [Risk_Location_Country]
			,LC.[InsuredDetails_Country] AS [Insured_Details_Country]
			,LC.[UploadDate] AS [Upload_Date]
			,LC.[ContractDetails_OriginalCurrency] AS [Original_Currency]
			,LC.[ClaimDetails_DateOfLossFrom] AS [Date_Of_Loss_From]
			,LC.[ClaimDetails_DateClaimMade] AS [Date_Claim_Made]
			,LC.[LocationOfLoss_Country] AS [Location_Of_Loss_Country]
			,LC.[ClaimDetails_ClaimantName] AS [Claimant_Name]
			,LC.[ClaimDetails_ClaimStatus] AS [Claim_Status]
			,LC.[TransactionDetailsOriginalCurrency_PaidThisMonth_Indemnity] AS [Paid_This_Month_Indemnity]
			,LC.[TransactionDetailsOriginalCurrency_PaidThisMonth_Fees] AS [Paid_This_Month_Fees]
			,LC.[TransactionDetailsOriginalCurrency_Reserve_Indemnity] AS [Reserve_Indemnity]
			,LC.[TransactionDetailsOriginalCurrency_Reserve_Fees] AS [Reserve_Fees]
			,LC.[ClaimDetails_LossDescription] AS [Loss_Description]
			,LC.[Audit_AcceptedBy] AS [Audit_AcceptedBy]
			,LC.[Audit_Notes] AS [Audit_Notes]
			,LC.[Audit_SpecialAcceptance] AS [Audit_SpecialAcceptance]
			,LC.[BordereauxPeriod] AS [BordereauxPeriod]
			,CAST(LC.[BordereauxPeriodEnd] AS datetime) AS [BordereauxPeriodEnd]
			,LC.[ClaimDetails_CatastropheName] AS [Catastrophe_Name]
			,LC.[ClaimDetails_Denial] AS [Denial]
			,LC.[ClaimDetails_LloydsCatCode] AS [Lloyds_Cat_Code]
			,LC.[ClaimDetails_ReferToUnderwriters] AS [Refer_To_Underwriters]
			,LC.[ClaimStatusChanges_DateClaimOpened] AS [Date_Claim_Opened]
			,LC.[ContractDetails_ContractExpiry] AS [Contract_Expiry]
			,LC.[ContractDetails_ContractInception] AS [Contract_Inception]
			,LC.[ContractDetails_CoverholderName] AS [Coverholder_Name]
			,LC.[ContractDetails_PolicyOrGroupRef] AS [Policy_Or_Group_Ref]
			,LC.[ContractDetails_SectionNo] AS [Section_No]
			,LC.[ContractDetails_UniqueMarketReferenceUMR] AS [UMR]
			,LC.[CreatedDate] AS [Created_Date]
			,CAST(LC.[Data_YearOfAccount] AS int) AS [Year_Of_Account]
			,LC.[FurtherDetails_ReasonForDenial] AS [Reason_For_Denial]
			,LC.[InsuredDetails_FullNameOrCompanyName] AS [Full_Name_Or_Company_Name]
			,LC.[Linetype] AS [Line_type]
			,LC.[LocationOfLoss_PostcodeZipCodeOrSimilar] AS [Postcode/Zip_Code_Or_Similar]
			,LC.[NumberOfErrors] AS [NumberOfErrors]
			,LC.[NumberOfWarnings] AS [NumberOfWarnings]
			,LC.[Policyhasbeenrestated] AS [Policyhasbeenrestated]
			,LC.[Policyidentifier] AS [Policyidentifier]
			,CAST(LC.[RiskDetails_RiskExpiryDate] AS datetime) AS [Risk_Expiry_Date]
			,CAST(LC.[RiskDetails_RiskInceptionDate] AS datetime) AS [Risk_Inception_Date]
			,CAST(LC.[RiskDetails_SumsInsuredAmount] AS [decimal](30, 10)) AS [Sum_Insured_Amount]
			,CAST(LC.[TransactionDetailsOriginalCurrency_PreviouslyPaid_Fees] AS [decimal](30, 10)) AS [Previously_Paid_Fees]
			,CAST(LC.[TransactionDetailsOriginalCurrency_PreviouslyPaid_Indemnity] AS [decimal](30, 10)) AS [Previously_Paid_Indemnity]
			,CAST(LC.[TransactionDetailsOriginalCurrency_TotalIncurred] AS [decimal](30, 10)) AS [Total_Incurred]
			,CAST(LC.[TransactionDetailsOriginalCurrency_TotalIncurred_Fees] AS [decimal](30, 10)) AS [Total_Incurred_Fees]
			,CAST(LC.[TransactionDetailsOriginalCurrency_TotalIncurred_Indemnity] AS [decimal](30, 10)) AS [Total_Incurred_Indemnity]
			,CAST(LC.[User_ProductionMonth] AS datetime) AS [User_Production_Month]
			,ISNULL(CASE WHEN ISNUMERIC(SG.User_SignedLinePercent) = 0 THEN '100.0000000000' ELSE SG.User_SignedLinePercent END, '100.0000000000') AS [User_SignedLinePercent]
	  FROM [AW_SRC].[VIPR_Warehouse].[Bordereaux_LloydsClaim] as LC
	  LEFT JOIN CTE_SignedLine AS SG
	  ON LC.PolicyIdentifier = SG.PolicyIdentifier AND SG.RowVal = 1
	  
	  ;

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