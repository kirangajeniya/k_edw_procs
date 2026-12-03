-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_CA_AORTA_POLICIES


CREATE PROCEDURE [ca].[usp_load_CA_AORTA_POLICIES]
AS 	
	/*****************************************************************************
	**		Name:	 
	**		Desc:	
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		?			?					Initial Version
	**		2021-06-29	Colin Daley			Adding to ETL Controller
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

    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
	
    DECLARE @batch_group_id INT
		, @batch_id INT

	SELECT  @batch_group_id = MAX(BATCH_GROUP_ID) 
			, @batch_id = MAX(batch_id) 
	FROM AW_SRC.CA.CA_AORTA_POLICIES
					
			
    BEGIN TRY 

        BEGIN TRANSACTION 		

		;WITH vehicle_limits AS (
			SELECT ENTITY_REFERENCE
				, VEHICLE_NO
				, COVERAGE_CODE
				, LIMIT	
				, COLL_DEDUCTIBLE
				, OTC_DEDUCTIBLE
				, TRANSACTION_PREMIUM
			FROM AW_SRC.CA.CA_COVERAGE_LIMITS
			UNPIVOT (
				LIMIT FOR COVERAGE_CODE IN (COLL,CBSL,MPAY,COMP,BPIP,UMXX,UMPD,XPIP,RENT,TOWL,OTHR) 
			) u
		)

		, gp AS (
				SELECT c.ENTITY_REFERENCE
					,  SUM(c.TRANSACTION_PREMIUM) AS GROSS_PREMIUM
					FROM coverall.VW_MIS_CA_ALL_COVERAGES c
					INNER JOIN coverall.EV_MIS_QUOTE_POLICIES q
						ON c.ENTITY_REFERENCE  = q.ENTITY_REFERENCE
					WHERE COVERAGE_CODE IN ('COLL', 'LIAB', 'OTC', 'PIP', 'RENT-COLL', 'RENT-OTC', 'TOWING', 'UIM', 'UM', 'UMPD', 'MEDPAY' )				
					AND DISPLAY_POLICY_NUMBER LIKE '6000-%'
					AND ENTITY_TYPE = 'POLICY'
					GROUP BY c.ENTITY_REFERENCE
			) 

		, expired_pol AS (
			SELECT x.ENTITY_REFERENCE_STUB
				, MAX(x.RENEWAL_COUNTER) AS RENEWAL_COUNTER
				, MAX(x.VERSION_COUNTER) AS VERSION_COUNTER
				, x.ENTITY_REFERENCE_STUB
					+  AW_STG.dbo.lpad(CONVERT(VARCHAR(3), MAX(x.RENEWAL_COUNTER)),'0',3)
					+  CONVERT(VARCHAR(1), MAX(x.VERSION_COUNTER)) AS ENTITY_REFERENCE
			FROM (SELECT SUBSTRING(ENTITY_REFERENCE,1,14) AS ENTITY_REFERENCE_STUB
						, CONVERT(INT, SUBSTRING(ENTITY_REFERENCE,15,1)) AS RENEWAL_COUNTER
						, CONVERT(INT, SUBSTRING(ENTITY_REFERENCE,16,3)) AS VERSION_COUNTER
						, DISPLAY_POLICY_NUMBER
					FROM AW_SRC.CA.EV_MIS_QUOTE_POLICIES
					WHERE DISPLAY_POLICY_NUMBER LIKE '6000-%'
						AND ENTITY_TYPE = 'POLICY'
						AND ENTITY_REFERENCE LIKE 'PAUCA000000130%') x
			GROUP BY x.ENTITY_REFERENCE_STUB
				, x.DISPLAY_POLICY_NUMBER
		)

		INSERT INTO ca.CA_AORTA_POLICIES
		        (	gid ,
					batch_id ,
					batch_group_id ,
					entity_reference ,
					insert_datetime ,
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
					SurplusLinesName     ,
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
					AggregateDeductible 
		        )		

		SELECT  DISTINCT quote.GID ,
				quote.BATCH_ID AS aorta_batch_id ,
				quote.BATCH_GROUP_ID AS aorta_batch_group_id ,
				quote.entity_reference ,
				GETDATE() AS insert_datetime ,
				quote.DISPLAY_POLICY_NUMBER AS PolicyNumber ,
				CASE quote.PRODUCT_CODE
					WHEN 'CA' THEN 'Casualty AL'
					WHEN 'GL' THEN 'Casualty GL'
					ELSE quote.PRODUCT_CODE
					END AS ProductCode ,
				subs.DATE_CREATED AS SubmissionEnteredDate ,
				0 AS PriorPendingLitigation ,
				NULL AS PriorPendingLitigationDate ,
				quote.EFFECTIVE_DATE AS PolicyEffectiveDate ,
				quote.EXPIRATION_DATE AS PolicyExpirationDate ,
				NULL AS PolicyRetroDate ,
				'Primary' AS CoverageLayer ,
				NULL AS AttachmentPoint ,
				NULL AS StackedOverPolicyNumber ,
				NULL AS StackedOverSubmissionNumber ,
				CASE quote.COMPANY_CODE 
					WHEN 'AC' THEN 'AWAC'
					WHEN 'IC' THEN 'AWIC'
					WHEN 'NA' THEN 'AWNAC'
					WHEN 'DN' THEN 'DNA'
					WHEN 'AU' THEN 'AWAU'
					WHEN 'DS' THEN 'DSI'
				END AS IssuingCompany ,
				CASE 
					WHEN SUBSTRING(quote.ENTITY_REFERENCE,15,1) != '0'
						AND quote.TRANSACTION_ACTION ='renewPolicy' THEN expired_pol.ENTITY_REFERENCE
					ELSE NULL
				END AS ExpiringPolicyNumber ,
				0 AS PremiumFinanced ,
				1 AS BillingFrequency ,
				2 AS BillingMethod ,
				0 AS AuditablePolicy ,
				insureds.ID AS InsuredId ,
				insureds.BUSINESS_NAME AS InsuredName ,
				insured_addresses.LINE_1 AS InsuredAddressLine1 ,
				insured_addresses.LINE_2 AS InsuredAddressLine2 ,
				NULL AS InsuredAddressLine3 ,
				insured_addresses.CITY AS InsuredCity ,
				insured_addresses.STATE_CODE AS InsuredSubdivision ,
				insured_addresses.ZIP_CODE AS InsuredPostalCode ,
				insured_addresses.COUNTY AS InsuredCounty ,
				insured_addresses.COUNTRY_CODE AS InsuredCountry ,
				0 AS InsuredPublicIndicator ,
				insureds.NAICS_CODE AS InsuredNAICS ,
				insureds.SIC_CODE AS InsuredSIC ,
				NULL AS InsuredDandBNumber ,
				insured_contacts.WEB_SITE AS InsuredWebSite ,
				insured_contacts.E_MAIL AS InsuredEmail ,
				NULL AS SurplusLinesName     ,
				NULL AS SurplusLinesAddressLine1 ,
				NULL AS SurplusLinesAddressLine2 ,
				NULL AS SurplusLinesAddressLine3 ,
				NULL AS SurplusLinesCity ,
				NULL AS SurplusLinesSubdivision ,
				NULL AS SurplusLinesPostalCode ,
				NULL AS SurplusLinesCounty ,
				NULL AS SurplusLinesCountry ,
				NULL AS SurplusLinesAgentName ,
				NULL AS SurplusLinesLicenseNumber ,
				NULL AS SurplusLinesNJTRX ,
				NULL AS SurplusLinesNHEMP ,
				prd.C_DRAGON_ID AS ProducerId ,
				NULL AS ProducerContactId ,
				quote.C_PRODUCT_SEG AS ProductSegment ,				
				SUBSTRING(UNDERWRITER_NAME
					, CASE CHARINDEX(' ', UNDERWRITER_NAME, 0) 
						WHEN 0 THEN 1
						ELSE CHARINDEX(' ', UNDERWRITER_NAME, 0) + 1
						END 
					, LEN(UNDERWRITER_NAME)) AS UnderwriterLastName,
				SUBSTRING(UNDERWRITER_NAME, 1, CHARINDEX(' ', UNDERWRITER_NAME, 0)) AS UnderwriterFirstName,
				quote.C_BRANCH_NAME AS Branch ,
				subs.C_BUSINESS_TYPE AS BusinessType ,
				NULL AS SpecialIndustryType ,
				NULL AS SpecialIndustryClass ,
				quote.S_KEY AS TransactionId ,
				CASE quote.TRANSACTION_ACTION
					WHEN 'cancelAudit' THEN 99
					WHEN 'cancellation' THEN 55
					WHEN 'changeExpiration' THEN 40
					WHEN 'changeNameAddress' THEN 40
					WHEN 'changeProducer' THEN 40
					WHEN 'convertQuote' THEN 20
					WHEN 'createPolicy' THEN 20
					WHEN 'endorsePolicy' THEN 40
					WHEN 'finalAudit' THEN 40
					WHEN 'quoteEndorseConvert' THEN 99				
					WHEN 'reinstatement' THEN 60
					WHEN 'reinstatementAudit' THEN 60
					WHEN 'renewPolicy' THEN 30
					WHEN 'reverseEndorsement' THEN 40
					WHEN 'rewrite' THEN 70
				END AS TransactionType ,
				COALESCE(quote.TRANS_EFFECTIVE_DATE, '9999-12-31') AS TransactionEffectiveDate ,
				COALESCE(quote.TRANS_EFFECTIVE_DATE, '9999-12-31') AS TransactionProcessedDate ,
				COALESCE(quote.TRANS_EFFECTIVE_DATE, '9999-12-31') AS TransactionIssueDate ,
				CASE 
					WHEN quote.TRANSACTION_ACTION = 'cancellation' 
						THEN quote.TRANS_EFFECTIVE_DATE 
					ELSE NULL
					END AS TransactionCancellationDate ,
				CASE quote.TRANSACTION_ACTION
					WHEN 'cancellation' THEN quote.CANCEL_TYPE		
					ELSE NULL			
				END AS TransactionCancellationType ,
				'USD' AS GrossPremiumCurrency , -- Default to USD
				COALESCE(gp.GROSS_PREMIUM, 0) AS GrossPremiumAmount ,
				limits.COVERAGE_CODE AS coveragetype ,
				'USA' AS PremiumCountry ,
				insured_addresses.STATE_CODE AS PremiumSubdivision ,
				NULL AS PremiumPostalCode ,
				'USD' AS PremiumAllocationCurrency ,
				limits.TRANSACTION_PREMIUM AS PremiumAllocationAmount ,
				CASE 
					WHEN limits.TRANSACTION_PREMIUM IS NULL OR quote.COMM_FULL_TERM_PREM IS NULL THEN 0
					WHEN limits.TRANSACTION_PREMIUM = 0 THEN 0					
					ELSE ((quote.COMM_FULL_TERM_PREM/limits.TRANSACTION_PREMIUM) * 100) 
				END AS PrgmAdmCommissionPercentage ,
				COALESCE(quote.COMM_FULL_TERM_PREM, 0) AS PrgmAdmCommissionAmount ,
				quote.TOTAL_SURCHARGE AS PremiumAllocationSurcharges ,
				quote.TOTAL_FTERM_TAXES AS PremiumAllocationMiscTaxes ,
				NULL AS PremiumAllocationPolicyFees ,
				NULL AS PremiumAllocationMiscFees ,
				0 AS DefenseInside ,
				1 AS Occurrence ,
				limits.LIMIT AS PerClaimLimit ,
				NULL AS AggregateLimit ,
				limits.COLL_DEDUCTIBLE AS PerClaimDeductible ,
				NULL AS AggregateDeductible 
		FROM AW_SRC.CA.EV_MIS_QUOTE_POLICIES quote			
			INNER JOIN AW_SRC.CA.VW_MIS_INSUREDS insureds
				ON insureds.ENTITY_REFERENCE = quote.ENTITY_REFERENCE
			INNER JOIN AW_SRC.CA.VW_MIS_ADDRESSES insured_addresses
				ON insured_addresses.FK_COLUMN_VALUE = insureds.GID
				AND insured_addresses.FK_COLUMN_NAME = 'INSURED_ADDRESS'
			LEFT JOIN AW_SRC.CA.VW_MIS_C_SUBMISSION subs
				ON subs.entity_reference = quote.submission_id
			INNER JOIN AW_SRC.CA.VW_MIS_VEHICLES veh
				ON veh.ENTITY_REFERENCE = quote.ENTITY_REFERENCE
			LEFT JOIN AW_SRC.CA.VW_MIS_PRODUCERS prd
				ON prd.entity_reference = quote.ENTITY_REFERENCE
			LEFT JOIN AW_SRC.CA.VW_MIS_CONTACTS insured_contacts
				ON insured_contacts.FK_COLUMN_VALUE = insureds.GID
				AND insured_contacts.FK_COLUMN_NAME = 'INSURED'	
			INNER JOIN gp
					ON quote.ENTITY_REFERENCE = gp.ENTITY_REFERENCE
			LEFT JOIN expired_pol 
				ON expired_pol.ENTITY_REFERENCE_STUB = SUBSTRING(quote.ENTITY_REFERENCE,1,14)
				AND expired_pol.RENEWAL_COUNTER = CONVERT(INT, SUBSTRING(quote.ENTITY_REFERENCE,15,1)) - 1
			INNER JOIN vehicle_limits limits
				ON limits.ENTITY_REFERENCE = quote.ENTITY_REFERENCE
				AND limits.VEHICLE_NO = veh.VEHICLE_NO
		WHERE 1 = 1
			AND quote.TRANSACTION_ACTION IN ('cancelAudit'	, 'cancellation'	, 'changeExpiration','changeNameAddress' ,
										'changeProducer', 'convertQuote'		, 'createPolicy'	, 'endorsePolicy' ,
										'finalAudit'	, 'quoteEndorseConvert' , 'reinstatement'	, 'reinstatementAudit' ,
										'renewPolicy'	, 'reverseEndorsement'	, 'rewrite')
		AND (quote.BATCH_GROUP_ID > @batch_group_id
			OR quote.BATCH_GROUP_ID = @batch_group_id			
			AND quote.BATCH_ID > @batch_id)



	
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION;
            END       

    END CATCH	

	
	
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