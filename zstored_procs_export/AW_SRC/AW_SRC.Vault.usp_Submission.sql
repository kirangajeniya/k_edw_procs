-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Submission



CREATE  PROC [vault].[usp_Submission]  @FileId BIGINT
AS


	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
	@v_checkpoint BIGINT ,
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
	
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) 

	SET @v_error = 0
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY
	BEGIN TRANSACTION
 
 
 
 
 
-----------------------------Vault submission-------------------------------------------------------


 IF OBJECT_ID('tempdb..#ENTY') IS NOT NULL
BEGIN
DROP TABLE #ENTY
END

 IF OBJECT_ID('tempdb..#SUB') IS NOT NULL
BEGIN
DROP TABLE #SUB
END
 
     SELECT 
			 X.n.value('(@osid)[1]', 'varchar(250)') CDXFCDXFEntity_OSID
			,X.n.value('(EntityDisplayName)[1]', 'varchar(250)') AS SurplusLinesAgentName  -----multiple name ?
			,X.n.value('(BrokerNumber)[1]', 'varchar(250)') AS ProducerID
			,X.n.value('(EntityLastName)[1]', 'varchar(250)') AS UnderwriterLastName
			,X.n.value('(EntityFirstName)[1]', 'varchar(250)') AS UnderwriterFirstName
			,X.n.value('(GenericTransactionID)[1]', 'varchar(250)') GenericTransactionID
			,X.n.value('(EntityBusinessName)[1]', 'varchar(250)') IssuingCompany
			,X.n.value('(EntityRole/text)[1]', 'varchar(250)') EntityRole
           INTO #ENTY
		   FROM  ##Vault_Message t WITH (NOLOCK) 
     CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFEntity') AS X(n)
           WHERE X.n.value('(EntityRole/text)[1]', 'varchar(250)') IN ( 'Underwriter - Manager', 'Writing Company' )
             AND type = 'Vault EDW PolicyTrx''s - Cron'
             AND pickupdate IS NULL 
			 AND t.FileId =@FileId
	 SELECT X.n.value('(CDXFTransaction/GenericTransactionID)[1]', 'varchar(250)') GenericTransactionID,
       X.n.value('(CDXFTransaction/CDXFPolicyTransaction/MasterPolicyID)[1]', 'varchar(250)') AS SubmissionID,                           ---  
       X.n.value(
                    '(CDXFTransaction/CDXFEntity[EntityRole/text=''Primary Entity/Customer'']/EntityUTemplateID)[1]',
                    'varchar(250)'
                ) AS AccountID,
       X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyNumber)[1]', 'varchar(250)') PolicyNumber,
       X.n.value(
                    '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyProduct/text)[1]',
                    'varchar(250)'
                ) Productcode,
       CONVERT(
                  DATETIME,
                  STUFF(
                           STUFF(
                                    STUFF(
                                             X.n.value(
                                                          '(CDXFTransaction/CDXFPolicyTransaction/QuoteCreatedDate)[1]',
                                                          'varchar(15)'
                                                      ),
                                             13,
                                             0,
                                             ':'
                                         ),
                                    11,
                                    0,
                                    ':'
                                ),
                           9,
                           0,
                           ' '
                       )
              ) AS SubmissionEnteredDate,
       CONVERT(VARCHAR(250), '   ') PriorPendingLitigation,                                                                              ---  
       CAST(NULL AS DATETIME) AS PriorPendingLitigationDate,                                                                             ---   
       CONVERT(
                  DATETIME,
                  STUFF(
                           STUFF(
                                    STUFF(
                                             X.n.value(
                                                          '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyEffectiveDate)[1]',
                                                          'varchar(15)'
                                                      ),
                                             13,
                                             0,
                                             ':'
                                         ),
                                    11,
                                    0,
                                    ':'
                                ),
                           9,
                           0,
                           ' '
                       )
              ) PolicyEffectiveDate,
       CONVERT(
                  DATETIME,
                  STUFF(
                           STUFF(
                                    STUFF(
                                             X.n.value(
                                                          '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyExpirationDate)[1]',
                                                          'varchar(15)'
                                                      ),
                                             13,
                                             0,
                                             ':'
                                         ),
                                    11,
                                    0,
                                    ':'
                                ),
                           9,
                           0,
                           ' '
                       )
              ) PolicyExpirationDate,
       NULL AS PolicyRetroDate,
       X.n.value(
                    '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyCoverageType)[1]',
                    'varchar(250)'
                ) AS CoverageLayer,                                                                                                      ---  
       X.n.value(
                    '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyMinExcessPrimaryCoverage)[1]',
                    'varchar(250)'
                ) AS AttachmentPoint,                                                                                                    ---  
       X.n.value(
                    '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyExcessPrimaryPolicyNmber)[1]',
                    'varchar(250)'
                ) AS StackedOverSubmissionNumber,                                                                                        ---  
       NULL AS ExpiringPolicyNumber,                                                                                                     ---  
       NULL AS PremiumFinanced,                                                                                                          ---  
       X.n.value('(CDXFTransaction/CDXFPaymentPlan/PaymentPlanName)[1]', 'varchar(250)') BillingFrequency,                               ---  
       X.n.value(
                    '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyBillingMethod/text)[1]',
                    'varchar(250)'
                ) AS BillingMethod,
       X.n.value(
                    '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyAuditableIndicator)[1]',
                    'varchar(250)'
                ) AuditablePolicy,                                                                                                       ---  
       X.n.value(
                    '(CDXFTransaction/CDXFEntity[EntityRole/text=''Primary Entity/Customer'']/EntityUTemplateID)[1]',
                    'varchar(250)'
                ) AS InsuredId,                                                                                                          -- need to look into
       CONVERT(VARCHAR(250), '   ') AS InsuredPublicIndicator,                                                                           ---          
       X.n.value(
                    '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyProduct/text)[1]',
                    'varchar(250)'
                ) SurplusLinesName,
       X.n.value('(CDXFTransaction/CDXFDeliveryMethod/AddressLine1)[1]', 'varchar(250)') AS SurplusLinesAddressLine1,
       X.n.value('(CDXFTransaction/CDXFDeliveryMethod/AddressLine2)[1]', 'varchar(250)') AS SurplusLinesAddressLine2,
       X.n.value('(CDXFTransaction/CDXFDeliveryMethod/AddressApartment)[1]', 'varchar(250)') AS SurplusLinesAddressLine3,                ----  
       X.n.value('(CDXFTransaction/CDXFDeliveryMethod/AddressCity)[1]', 'varchar(250)') AS SurplusLinesCity,
       X.n.value('(CDXFTransaction/CDXFDeliveryMethod/AddressStateProvince/text)[1]', 'varchar(250)') AS SurplusLinesSubdivision,        ---   
       X.n.value('(CDXFTransaction/CDXFDeliveryMethod/AddressPostalCode)[1]', 'varchar(250)') AS SurplusLinesPostalCode,
       X.n.value('(CDXFTransaction/CDXFDeliveryMethod/AddressCounty)[1]', 'varchar(250)') AS SurplusLinesCounty,
       X.n.value('(CDXFTransaction/CDXFDeliveryMethod/AddressCountry/text)[1]', 'varchar(250)') AS SurplusLinesCountry,
       X.n.value(
                    '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/BrokerLicenseNumber)[1]',
                    'varchar(250)'
                ) AS SurplusLinesLicenseNumber,                                                                                          ---  
       NULL SurplusLinesNJTRX,                                                                                                           ---  
       NULL AS SurplusLinesNHEMP,                                                                                                        ---  
        X.n.value('(CDXFTransaction/CDXFPolicyTransaction/ProducingAgencyContactRef)[1]', 'varchar(350)') AS ProducerContactID,                                       ---  
       X.n.value(
                    '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyProduct/text)[1]',
                    'varchar(250)'
                ) AS ProductSegment,
				X.n.value('(CDXFTransaction/CDXFPolicyTransaction/PolicyStatus/text)[1]', 'varchar(250)') AS PolicyStatus,
       X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/BranchName)[1]', 'varchar(250)') AS Branch,         ---  
       X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/BusinessType)[1]', 'varchar(250)') AS BusinessType, ---  
       NULL AS SpecialIndustryType,                                                                                                      ---  
       NULL AS SpecialIndustryClass,                                                                                                     ---  
       CONVERT(
                  DATETIME,
                  STUFF(
                           STUFF(
                                    STUFF(
                                             X.n.value(
                                                          '(CDXFTransaction/CDXFPolicyTransaction/PolicyTranEffectiveDate)[1]',
                                                          'varchar(15)'
                                                      ),
                                             13,
                                             0,
                                             ':'
                                         ),
                                    11,
                                    0,
                                    ':'
                                ),
                           9,
                           0,
                           ' '
                       )
              ) AS TransactionCancellationDate,
       X.n.value('(CDXFTransaction/CDXFPolicyTransaction/PolicyCancellationPremiumAdjustment)[1]', 'varchar(250)') AS TransactionCancellationType,
       X.n.value(
                    '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyCommissionPercentage)[1]',
                    'varchar(250)'
                ) AS PrgmAdmCommissionPercentage,                                                                                        ---  
       ISNULL(CONVERT(VARCHAR(250), '   '), '') AS DefenseInside,                                                                        ---  
       CONVERT(VARCHAR(250), '   ') AS Occurrence,                                                                                       ---  
       CAST(NULL AS NUMERIC) AS PerClaimLimit,                                                                                           ---  
       CAST(NULL AS NUMERIC) AS AggregateLimit,                                                                                          ---  
       CAST(NULL AS NUMERIC) AS PerClaimDeductible,                                                                                      ---  
       CAST(NULL AS NUMERIC) AS AggregateDeductible,                                                                                     --- 
       CAST(X.n.value('(CDXFTransaction/CDXFEntity[EntityRole/text=''Producer'']/BrokerNumber)[1]', 'varchar(250)') AS INT) ProducerId,
       X.n.value(
                    '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/VaultProgramType/text)[1]',
                    'varchar(250)'
                ) AS AssumedIndicator,
       CONVERT(VARCHAR(250), '   ') AS CedantCarrier,                                                                                    ---  
       CONVERT(VARCHAR(250), '   ') AS DeregulationIndicator,                                                                            ---  
       X.n.value(
                    '(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/VaultProgramType/text)[1]',
                    'varchar(250)'
                ) AS AdmittedIndicator,                                                                                                  ---  
       NULL AS AffiliatedPolicyEffectiveDate,                                                                                            ---  
       NULL AS AffiliatedPolicyExpirationDate,                                                                                           ---  
       NULL AS NYFTZClass,                                                                                                               ---  
       NULL AS NYFTZStatCode,                                                                                                            ---  
       X.n.value(
                    '(//CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyReinsurance/ReinsuranceDesignation/text)[1]',
                    'varchar(250)'
                ) AS ReinsuranceDesignation,                                                                                             ---  
       CONVERT(
                  DATETIME,
                  STUFF(
                           STUFF(
                                    STUFF(X.n.value('(..//CDXFEntity/Lastupdateddate)[1]', 'varchar(15)'), 13, 0, ':'),
                                    11,
                                    0,
                                    ':'
                                ),
                           9,
                           0,
                           ' '
                       )
              ) AS LastUpdatedDate,                                                                                                      ---  
       GETDATE() AS Inserted_date,
       t.FileId,
       t.FileName,
       t.Data.value('(//BATCH_ID)[1]', 'varchar(50)') EDW_BATCH_ID,
       X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/RenewalSuffix)[1]', 'varchar(250)') Renewal_Suffix
INTO #SUB
FROM ##Vault_Message t WITH (NOLOCK) 
    CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet') AS X(n)
WHERE Type = 'Vault EDW PolicyTrx''s - Cron'
      AND PickupDate IS NULL
      AND t.FileId = @FileId;

INSERT INTO AW_SRC.VAULT.Submission
(
    [FileId],
    [FileName],
    GenericTransactionID,
    [Row_Status],
    SubmissionID,
    AccountID,
    PolicyNumber,
    Productcode,
    SubmissionEnteredDate,
    PolicyEffectiveDate,
    PolicyExpirationDate,
    PolicyRetroDate,
    CoverageLayer,
    AttachmentPoint,
    StackedOverSubmissionNumber,
    IssuingCompany,
    ExpiringPolicyNumber,
    PremiumFinanced,
    BillingFrequency,
    BillingMethod,
    AuditablePolicy,
    InsuredId,
    SurplusLinesName,
    SurplusLinesAddressLine1,
    SurplusLinesAddressLine2,
    SurplusLinesAddressLine3,
    SurplusLinesCity,
    SurplusLinesSubdivision,
    SurplusLinesPostalCode,
    SurplusLinesCounty,
    SurplusLinesCountry,
    SurplusLinesAgentName,
    SurplusLinesLicenseNumber,
    SurplusLinesNJTRX,
    SurplusLinesNHEMP,
    sub.ProducerId,
    ProducerContactID,
    ProductSegment,
    UnderwriterLastName,
    UnderwriterFirstName,
    Branch,
    BusinessType,
    SpecialIndustryType,
    SpecialIndustryClass,
    TransactionCancellationDate,
    TransactionCancellationType,
    PrgmAdmCommissionPercentage,
    DefenseInside,
    Occurrence,
    PerClaimLimit,
    AggregateLimit,
    PerClaimDeductible,
    AggregateDeductible,
    AssumedIndicator,
    AdmittedIndicator,
    AffiliatedPolicyEffectiveDate,
    AffiliatedPolicyExpirationDate,
    ReinsuranceDesignation,
    LastUpdatedDate,
    Inserted_Date,
    EDW_BatchID,
    PolicyTypeCode,
    PolicyStatusCode,
    BoundDate,
    PolicyStatus,
    Product_Description,
    Renewal_Suffix
)
SELECT SUB.FileId,
       SUB.FILeName,
       SUB.GenericTransactionID,
       'Processed',
       SubmissionID,
       AccountID,
       PolicyNumber,
       CASE 
	       WHEN Productcode='Excess Liability' THEN 'Vault Excess Liability'
	       ELSE ProductCode
	       END,
       SubmissionEnteredDate,
       PolicyEffectiveDate,
       PolicyExpirationDate,
       NULL AS PolicyRetroDate,
       CoverageLayer,
       AttachmentPoint,
       StackedOverSubmissionNumber,
       EU.IssuingCompany,
       ExpiringPolicyNumber,
       PremiumFinanced,
       BillingFrequency,
       BillingMethod,
       AuditablePolicy,
       InsuredId,
       SurplusLinesName,
       SurplusLinesAddressLine1,
       SurplusLinesAddressLine2,
       SurplusLinesAddressLine3,
       SurplusLinesCity,
       SurplusLinesSubdivision,
       SurplusLinesPostalCode,
       SurplusLinesCounty,
       SurplusLinesCountry,
       EW.SurplusLinesAgentName,
       SurplusLinesLicenseNumber,
       SurplusLinesNJTRX,
       SurplusLinesNHEMP,
       SUB.ProducerID,
       ProducerContactID,
       ProductSegment,
       EW.UnderwriterLastName,
       EW.UnderwriterFirstName,
       Branch,
       BusinessType,
       SpecialIndustryType,
       SpecialIndustryClass,
       TransactionCancellationDate,
       TransactionCancellationType,
       PrgmAdmCommissionPercentage,
       DefenseInside,
       Occurrence,
       PerClaimLimit,
       AggregateLimit,
       PerClaimDeductible,
       AggregateDeductible,
       AssumedIndicator,
       AdmittedIndicator,
       AffiliatedPolicyEffectiveDate,
       AffiliatedPolicyExpirationDate,
       ReinsuranceDesignation,
       LastUpdatedDate,
       SUB.Inserted_date,
       SUB.EDW_BATCH_ID,
       NULL AS PolicyTypeCode,
       NULL AS PolicyStatusCode,
       CAST(NULL AS DATETIME) AS BoundDate,
       SUB.PolicyStatus,
       NULL AS Product_Description,
       Renewal_Suffix
FROM #SUB AS SUB
    INNER JOIN
    (SELECT * FROM #ENTY WHERE EntityRole = 'Writing Company') EU
        ON EU.GenericTransactionID = SUB.GenericTransactionID
    LEFT OUTER JOIN
    (SELECT * FROM #ENTY WHERE EntityRole = 'Underwriter - Manager') EW
        ON EW.GenericTransactionID = SUB.GenericTransactionID;

      

	    ----Polulating PolicyExpiration date only for cancelled recordsonly  
     UPDATE vault.Submission
	  SET TransactionCancellationDate=NULL
	  where PolicyStatus='Active'
	  and FileId = @FileId


      

	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	SET @v_process_end_datetime = CURRENT_TIMESTAMP

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter=''

		COMMIT TRANSACTION
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

		SET @v_process_end_datetime = CURRENT_TIMESTAMP
		SET @v_error = ERROR_NUMBER()
		SET @v_error_severity = ERROR_SEVERITY() ;
		SET @v_error_state = ERROR_STATE() ;

	SET @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ ISNULL(CAST(@v_from AS VARCHAR), 'NULL') + ' and '
		+ ISNULL(CAST(@v_to AS VARCHAR), 'NULL') + ' .'

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter=''
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH




