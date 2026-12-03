-- Database: AW_STG
-- Schema: coverall
-- Procedure: usp_load_coverall_aorta_policies


CREATE PROCEDURE coverall.usp_load_coverall_aorta_policies
AS 
    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50),
		@v_work_to_do bit = 0,
		@v_batch_key int 

 --   SET @v_error = 0
 --   SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
 --       + OBJECT_NAME(@@PROCID)
 --   SET @v_rows_processed = 0
 --   SET @v_process_start_datetime = CURRENT_TIMESTAMP

	--SELECT @v_work_to_do = work_to_do , @v_data_datetime = data_datetime FROm etl.dbo.check_dependencies(@v_process_name, 'COVERALL')

	--EXEC etl.dbo.get_batch_key @v_process_name, 'COVERALL', @ps_batch_key = @v_batch_key OUTPUT


    BEGIN TRY 

        BEGIN TRANSACTION 		

		;WITH cte_cov AS (
			SELECT c.ENTITY_REFERENCE
				, c.COVERAGE_CODE
				, CONVERT(VARCHAR(38),
					CASE c.COVERAGE_CODE
						WHEN 'LIAB' THEN MAX(CONVERT(NUMERIC(38), c.LIMIT)) 
						ELSE NULL
					END) AS LIMIT
				, CONVERT(VARCHAR(38), 
					CASE c.COVERAGE_CODE
						WHEN 'LIAB' THEN MAX(c.DEDUCTIBLE)
						ELSE NULL
					END) AS DEDUCTIBLE
				, CONVERT(VARCHAR(38), SUM(c.TRANSACTION_PREMIUM)) AS TRANSACTION_PREMIUM
			FROM AW_SRC.coverall.VW_MIS_CA_ALL_COVERAGES c
				INNER JOIN AW_STG.coverall.quotes q
					ON c.ENTITY_REFERENCE = q.ENTITY_REFERENCE
			WHERE COVERAGE_CODE IN ('COLL', 'LIAB', 'OTC', 'PIP', 'RENT-COLL', 'RENT-OTC', 'TOWING', 'UIM', 'UM', 'UMPD', 'MEDPAY' )
			GROUP BY c.ENTITY_REFERENCE
				, c.COVERAGE_CODE
		)

		INSERT INTO coverall.aorta_policies
		        (	batch_id ,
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

		SELECT  q.BATCH_ID AS aorta_batch_id ,
				quote.DISPLAY_POLICY_NUMBER AS PolicyNumber ,
				quote.PRODUCT_CODE AS ProductCode ,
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
				quote.COMPANY_NAME AS IssuingCompany ,
				'???TODO???' AS ExpiringPolicyNumber ,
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
				quote.SKEY AS TransactionId ,
				CASE quote.TRANSACTION_ACTION
					WHEN 'cancelAudit' THEN 99
					WHEN 'cancellation' THEN 55
					WHEN 'changeExpiration' THEN 40
					WHEN 'changeNameAddress' THEN 40
					WHEN 'changeProducer' THEN 40
					WHEN 'convertQuote' THEN 99
					WHEN 'createPolicy' THEN 20
					WHEN 'endorsePolicy' THEN 40
					WHEN 'finalAudit' THEN 40
					WHEN 'quoteEndorseConvert' THEN 99				
					WHEN 'reinstatement' THEN 60
					WHEN 'reinstatementAudit' THEN 99
					WHEN 'renewPolicy' THEN 30
					WHEN 'reverseEndorsement' THEN 40
					WHEN 'rewrite' THEN 70
				END AS TransactionType ,
				COALESCE(quote.TRANS_EFFECTIVE_DATE, '9999-12-31') AS TransactionEffectiveDate ,
				COALESCE(quote.TRANS_EFFECTIVE_DATE, '9999-12-31') AS TransactionProcessedDate ,
				COALESCE(quote.TRANS_EFFECTIVE_DATE, '9999-12-31') AS TransactionIssueDate ,
				quote.CANCEL_DATE AS TransactionCancellationDate ,
				CASE quote.TRANSACTION_ACTION
					WHEN 'cancellation' THEN quote.CANCEL_TYPE		
					ELSE NULL			
				END AS TransactionCancellationType ,
				'USD' AS GrossPremiumCurrency , -- Default to USD
				COALESCE(cte_cov.TRANSACTION_PREMIUM, 0) AS GrossPremiumAmount ,
				CASE cte_cov.COVERAGE_CODE
					WHEN 'COLL' THEN 'AUPDCOLL'
					WHEN 'LIAB' THEN 'AULIABILITY'
					WHEN 'OTC' THEN 'AUPDCOMP'
					WHEN 'PIP' THEN 'AUPIPP'
					WHEN 'RENT-COLL' THEN 'AULIABILITY'
					WHEN 'RENT-OTC' THEN 'AULIABILITY'
					WHEN 'TOWING' THEN 'AUPDCOLL'
					WHEN 'UIM' THEN 'AUUIMP'
					WHEN 'UM' THEN 'AUUIMP'
					WHEN 'UMPD' THEN 'AUUIMP'					
					WHEN 'MEDPAY' THEN 'AUMEDPAY'
				END AS coveragetype ,
				'USA' AS PremiumCountry ,
				insured_addresses.STATE_CODE AS PremiumSubdivision ,
				NULL AS PremiumPostalCode ,
				'USD' AS PremiumAllocationCurrency ,
				COALESCE(quote.WRITTEN_PREMIUM,0) AS PremiumAllocationAmount ,
				COALESCE((quote.COMM_FULL_TERM_PREM/quote.WRITTEN_PREMIUM) * 100, 0) AS PrgmAdmCommissionPercentage ,
				COALESCE(quote.COMM_FULL_TERM_PREM, 0) AS PrgmAdmCommissionAmount ,
				quote.TOTAL_SURCHARGE AS PremiumAllocationSurcharges ,
				quote.TOTAL_FTERM_TAXES AS PremiumAllocationMiscTaxes ,
				NULL AS PremiumAllocationPolicyFees ,
				NULL AS PremiumAllocationMiscFees ,
				0 AS DefenseInside ,
				1 AS Occurrence ,
				cte_cov.LIMIT AS PerClaimLimit ,
				NULL AS AggregateLimit ,
				cte_cov.DEDUCTIBLE AS PerClaimDeductible ,
				NULL AS AggregateDeductible 
		FROM AW_SRC.coverall.EV_MIS_QUOTE_POLICIES quote
			INNER JOIN AW_STG.coverall.quotes q
				ON q.SKEY = quote.SKEY
			INNER JOIN AW_SRC.coverall.VW_MIS_INSUREDS insureds
				ON insureds.ENTITY_REFERENCE = quote.ENTITY_REFERENCE
			INNER JOIN AW_SRC.coverall.VW_MIS_ADDRESSES insured_addresses
				ON insured_addresses.FK_COLUMN_VALUE = insureds.GID
				AND insured_addresses.FK_COLUMN_NAME = 'INSURED_ADDRESS'
			INNER JOIN AW_SRC.coverall.VW_MIS_C_SUBMISSION subs
				ON subs.entity_reference = quote.submission_id
			INNER JOIN cte_cov 
				ON q.ENTITY_REFERENCE = cte_cov.ENTITY_REFERENCE
		WHERE 1 = 1
			AND quote.TRANSACTION_ACTION IN ('cancelAudit'	, 'cancellation'	, 'changeExpiration','changeNameAddress' ,
										'changeProducer', 'convertQuote'		, 'createPolicy'	, 'endorsePolicy' ,
										'finalAudit'	, 'quoteEndorseConvert' , 'reinstatement'	, 'reinstatementAudit' ,
										'renewPolicy'	, 'reverseEndorsement'	, 'rewrite')
			

	/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)                                   

		/*Update etl_controller:*/
                       
        --EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
        --    @pn_rows_processed = @v_rows_processed,
        --    @pdt_data_datetime = @v_data_datetime,
        --    @pdt_process_start_datetime = @v_process_start_datetime,
        --    @pdt_process_end_datetime = @v_process_end_datetime,
        --    @pn_error_number = @v_error, @ps_comment = NULL,
        --    @pn_max_processed_event_id = @v_max_event_id,
        --    @ps_parameter = 'COVERALL'										
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading genius_insight.stage_raw_policy_section_details'

		/*Update etl_controller:*/

  --      EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
  --          @pn_rows_processed = @v_rows_processed,
  --          @pdt_process_start_datetime = @v_process_start_datetime,
  --          @pdt_data_datetime = @v_data_datetime,
  --          @pdt_process_end_datetime = @v_process_end_datetime,
  --          @pn_error_number = @v_error, @ps_comment = @v_user_message,
  --          @pn_max_processed_event_id = @v_max_event_id,
  --          @ps_parameter = 'COVERALL'				
            
		--/*Log error in error_log table */

  --      EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
  --          @object_name = @v_object_name, @user_message = @v_user_message,
  --          @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

