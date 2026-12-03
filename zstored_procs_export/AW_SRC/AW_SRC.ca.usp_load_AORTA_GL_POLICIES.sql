-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_AORTA_GL_POLICIES


CREATE PROCEDURE [ca].[usp_load_AORTA_GL_POLICIES]
AS

	/*****************************************************************************
	**		Name:	 [ca].[usp_load_AORTA_GL_POLICIES]
	**		Desc:	
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		?			?					Initial Version
	**		2021-08-04	Colin Daley			Adding to ETL Controller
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

    DECLARE @batchId INT
    DECLARE @batchGroupId INT
    DECLARE @dt DATETIME

    SET @dt = GETDATE()
    SELECT  @batchGroupId = CONVERT(INT, CONVERT(VARCHAR(10), @dt, 112))
    SELECT  @batchId = CONVERT(INT, REPLACE(CONVERT(CHAR(8), @dt, 108), ':',
                                            ''))

    INSERT  INTO ca.AORTA_POLICIES
            ( batch_id ,
              batch_group_id ,
              insert_datetime ,
              gid ,
              entity_reference ,
              DateCreated ,
              DateModified ,
              PolicyNumber ,
              ProductCode ,
              SubmissionEnteredDate ,
              PriorPendingLitigation ,
              PriorPendingLitigationDate ,
              PolicyEffectiveDate ,
              PolicyExpirationDate ,
              PolicyRetroDate ,
              CoverageLayer ,
              AttachmentPoint ,
              StackedOverPolicyNumber ,
              StackedOverSubmissionNumber ,
              IssuingCompany ,
              ExpiringPolicyNumber ,
              PremiumFinanced ,
              BillingFrequency ,
              BillingMethod ,
              AuditablePolicy ,
              InsuredId ,
              InsuredName ,
              InsuredAddressLine1 ,
              InsuredAddressLine2 ,
              InsuredAddressLine3 ,
              InsuredCity ,
              InsuredSubdivision ,
              InsuredPostalCode ,
              InsuredCounty ,
              InsuredCountry ,
              InsuredPublicIndicator ,
              InsuredNAICS ,
              InsuredSIC ,
              InsuredDandBNumber ,
              InsuredWebSite ,
              InsuredEmail ,
              InsuredFax ,
              InsuredPhone ,
              InsuredFEIN ,
              SurplusLinesName ,
              SurplusLinesAddressLine1 ,
              SurplusLinesAddressLine2 ,
              SurplusLinesAddressLine3 ,
              SurplusLinesCity ,
              SurplusLinesSubdivision ,
              SurplusLinesPostalCode ,
              SurplusLinesCounty ,
              SurplusLinesCountry ,
              SurplusLinesAgentName ,
              SurplusLinesLicenseNumber ,
              SurplusLinesNJTRX ,
              SurplusLinesNHEMP ,
              ProducerId ,
              ProducerContactId ,
              ProductSegment ,
              UnderwriterLastName ,
              UnderwriterFirstName ,
              Branch ,
              BusinessType ,
              SpecialIndustryType ,
              SpecialIndustryClass ,
              TransactionId ,
              TransactionType ,
              TransactionEffectiveDate ,
              TransactionProcessedDate ,
              TransactionIssueDate ,
              TransactionCancellationDate ,
              TransactionCancellationType ,
              GrossPremiumCurrency ,
              GrossPremiumAmount ,
              CoverageType ,
              PremiumCountry ,
              PremiumSubdivision ,
              PremiumPostalCode ,
              PremiumAllocationCurrency ,
              PremiumAllocationAmount ,
              PrgmAdmCommissionPercentage ,
              PrgmAdmCommissionAmount ,
              PremiumAllocationSurcharges ,
              PremiumAllocationMiscTaxes ,
              PremiumAllocationPolicyFees ,
              PremiumAllocationMiscFees ,
              DefenseInside ,
              Occurrence ,
              PerClaimLimit ,
              AggregateLimit ,
              PerClaimDeductible ,
              AggregateDeductible ,
              AssumedIndicator ,
              CedantCarrier ,
              DeregulationIndicator ,
              AdmittedIndicator ,
              AffiliatedPolicyEffectiveDate ,
              AffiliatedPolicyExpirationDate ,
              NYFTZClass ,
              NYFTZStatCode ,
              ReinsuranceDesignation ,
              SubStatusDate ,
              ExtraCoverageField01 ,
              ExtraCoverageField02 ,
              ExtraCoverageField03 ,
              ExtraCoverageField04 ,
              ExtraCoverageField05 ,
              ExtraCoverageField06 ,
              ExtraCoverageField07 ,
              ExtraCoverageField08 ,
              ExtraCoverageField09 ,
              ExtraCoverageField10 ,
              ExtraCoverageField11 ,
              ExtraCoverageField12 ,
              ExtraCoverageField13 ,
              ExtraCoverageField14 ,
              ExtraCoverageField15 ,
              ExtraCoverageField16 ,
              ExtraCoverageField17 ,
              ExtraCoverageField18 ,
              ExtraCoverageField19 ,
              ExtraCoverageField20 ,
              ExtraCoverageField21 ,
              ExtraCoverageField22 ,
              ExtraCoverageField23 ,
              ExtraCoverageField24 ,
              ExtraCoverageField25 ,
              ExtraCoverageField26 ,
              ExtraCoverageField27 ,
              ExtraCoverageField28 ,
              ExtraCoverageField29 ,
              ExtraCoverageField30 ,
              ExtraCoverageField31 ,
              ExtraCoverageField32 ,
              ExtraCoverageField33 ,
              ExtraCoverageField34 ,
              ExtraCoverageField35 ,
              ExtraCoverageField36 ,
              ExtraCoverageField37 ,
              ExtraCoverageField38 ,
              ExtraCoverageField39 ,
              ExtraCoverageField40 ,
              ExtraCoverageField41 ,
              ExtraCoverageField42 ,
              ExtraCoverageField43 ,
              ExtraCoverageField44 ,
              ExtraCoverageField45 ,
              ExtraCoverageField46 ,
              ExtraCoverageField47 ,
              ExtraCoverageField48 ,
              ExtraCoverageField49 ,
              ExtraCoverageField50 ,
			  ProgramType,
              HashValue
			  
            )
            SELECT  @batchId ,
                    @batchGroupId ,
                    GETDATE() ,
                    ap.gid ,
                    EntityReference ,
                    DateCreated ,
                    DateModified ,
                    PolicyNumber ,
                    ProductCode ,
                    SubmissionEnteredDate ,
                    PriorPendingLitigation ,
                    PriorPendingLitigationDate ,
                    PolicyEffectiveDate ,
                    PolicyExpirationDate ,
                    PolicyRetroDate ,
                    CoverageLayer ,
                    AttachmentPoint ,
                    StackedOverPolicyNumber ,
                    StackedOverSubmissionNumber ,
                    IssuingCompany ,
                    ExpiringPolicyNumber ,
                    PremiumFinanced ,
                    BillingFrequency ,
                    BillingMethod ,
                    AuditablePolicy ,
                    InsuredId ,
                    InsuredName ,
                    InsuredAddressLine1 ,
                    InsuredAddressLine2 ,
                    InsuredAddressLine3 ,
                    InsuredCity ,
                    InsuredSubdivision ,
                    InsuredPostalCode ,
                    InsuredCounty ,
                    InsuredCountry ,
                    InsuredPublicIndicator ,
                    InsuredNAICS ,
                    InsuredSIC ,
                    InsuredDandBNumber ,
                    InsuredWebSite ,
                    InsuredEmail ,
                    InsuredFax ,
                    InsuredPhone ,
                    InsuredFEIN ,
                    SurplusLinesName ,
                    SurplusLinesAddressLine1 ,
                    SurplusLinesAddressLine2 ,
                    SurplusLinesAddressLine3 ,
                    SurplusLinesCity ,
                    SurplusLinesSubdivision ,
                    SurplusLinesPostalCode ,
                    SurplusLinesCounty ,
                    SurplusLinesCountry ,
                    SurplusLinesAgentName ,
                    SurplusLinesLicenseNumber ,
                    SurplusLinesNJTRX ,
                    SurplusLinesNHEMP ,
                    ProducerId ,
                    ProducerContactId ,
                    ProductSegment ,
                    UnderwriterLastName ,
                    UnderwriterFirstName ,
                    Branch ,
                    BusinessType ,
                    SpecialIndustryType ,
                    SpecialIndustryClass ,
                    TransactionId ,
                    TransactionType ,
                    TransactionEffectiveDate ,
                    TransactionProcessedDate ,
                    TransactionIssueDate ,
                    TransactionCancellationDate ,
                    TransactionCancellationType ,
                    GrossPremiumCurrency ,
                    GrossPremiumAmount ,
                    CoverageType ,
                    PremiumCountry ,
                    PremiumSubdivision ,
                    PremiumPostalCode ,
                    PremiumAllocationCurrency ,
                    PremiumAllocationAmount ,
                    PrgmAdmCommissionPercentage ,
                    PrgmAdmCommissionAmount ,
                    PremiumAllocationSurcharges ,
                    PremiumAllocationMiscTaxes ,
                    PremiumAllocationPolicyFees ,
                    PremiumAllocationMiscFees ,
                    DefenseInside ,
                    Occurrence ,
                    PerClaimLimit ,
                    AggregateLimit ,
                    PerClaimDeductible ,
                    AggregateDeductible ,
                    AssumedIndicator ,
                    CedantCarrier ,
                    DeregulationIndicator ,
                    AdmittedIndicator ,
                    AffiliatedPolicyEffectiveDate ,
                    AffiliatedPolicyExpirationDate ,
                    NYFTZClass ,
                    NYFTZStatCode ,
                    ReinsuranceDesignation ,
                    SubStatusDate ,
                    ExtraCoverageField01 ,
                    ExtraCoverageField02 ,
                    ExtraCoverageField03 ,
                    ExtraCoverageField04 ,
                    ExtraCoverageField05 ,
                    ExtraCoverageField06 ,
                    ExtraCoverageField07 ,
                    ExtraCoverageField08 ,
                    ExtraCoverageField09 ,
                    ExtraCoverageField10 ,
                    ExtraCoverageField11 ,
                    ExtraCoverageField12 ,
                    ExtraCoverageField13 ,
                    ExtraCoverageField14 ,
                    ExtraCoverageField15 ,
                    ExtraCoverageField16 ,
                    ExtraCoverageField17 ,
                    ExtraCoverageField18 ,
                    ExtraCoverageField19 ,
                    ExtraCoverageField20 ,
                    ExtraCoverageField21 ,
                    ExtraCoverageField22 ,
                    ExtraCoverageField23 ,
                    ExtraCoverageField24 ,
                    ExtraCoverageField25 ,
                    ExtraCoverageField26 ,
                    ExtraCoverageField27 ,
                    ExtraCoverageField28 ,
                    ExtraCoverageField29 ,
                    ExtraCoverageField30 ,
                    ExtraCoverageField31 ,
                    ExtraCoverageField32 ,
                    ExtraCoverageField33 ,
                    ExtraCoverageField34 ,
                    ExtraCoverageField35 ,
                    ExtraCoverageField36 ,
                    ExtraCoverageField37 ,
                    ExtraCoverageField38 ,
                    ExtraCoverageField39 ,
                    ExtraCoverageField40 ,
                    ExtraCoverageField41 ,
                    ExtraCoverageField42 ,
                    ExtraCoverageField43 ,
                    ExtraCoverageField44 ,
                    ExtraCoverageField45 ,
                    ExtraCoverageField46 ,
                    ExtraCoverageField47 ,
                    ExtraCoverageField48 ,
                    ExtraCoverageField49 ,
                    ExtraCoverageField50 ,
					ProgramType ,
                    SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                              ( CAST(ISNULL(ap.PolicyNumber,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(ap.gid,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(CoverageType,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(ap.DateCreated,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(ap.DateModified,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(CONVERT(VARCHAR(64), ap.PremiumAllocationAmount),
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(CONVERT(VARCHAR(64), ap.PerClaimLimit),
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL(CONVERT(VARCHAR(64), ap.PerClaimDeductible),
                                                              0) AS VARCHAR(10)) ))),
                              3, 32) AS HashValue
            FROM    ca.STG_AORTA_GL_POLICIES ap
                    LEFT JOIN ( SELECT  PolicyNumber AS [PolicyNo] ,
                                        gid ,
                                        COALESCE(MAX(DateModified),
                                                 CAST(CAST(GETDATE() - 1 AS DATE) AS DATETIME)) AS d ,
                                        [HashValue]
                                FROM    ca.AORTA_POLICIES
                                GROUP BY [PolicyNumber] ,
                                        [HashValue] ,
                                        gid
                              ) AS l ON l.[PolicyNo] = ap.PolicyNumber
                                        AND l.gid = ap.gid
            WHERE   l.[PolicyNo] IS NULL
                    AND ap.PolicyNumber NOT IN (
                    SELECT  ExclusionIdentifier
                    FROM    ca.AORTA_POLICY_EXCLUSIONS
                    WHERE   ExclusionType = 'P' )
                    AND ap.EntityReference NOT IN (
                    SELECT  ExclusionIdentifier
                    FROM    ca.AORTA_POLICY_EXCLUSIONS
                    WHERE   ExclusionType = 'T' )
					AND ap.PolicyNumber LIKE '6004-%'

    UPDATE  p1
    SET     p1.GrossPremiumAmount = p2.PremiumAllocationAmount
    FROM    AW_SRC.ca.AORTA_POLICIES p1
            INNER JOIN ( SELECT TransactionId ,
                                SUM(PremiumAllocationAmount) AS PremiumAllocationAmount
                         FROM   AW_SRC.ca.AORTA_POLICIES
                         WHERE  TransactionType IN ( 70, 55 )
                                AND GrossPremiumAmount = 0
                         GROUP BY TransactionId
                         HAVING SUM(PremiumAllocationAmount) <> 0
                       ) p2 ON p2.TransactionId = p1.TransactionId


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