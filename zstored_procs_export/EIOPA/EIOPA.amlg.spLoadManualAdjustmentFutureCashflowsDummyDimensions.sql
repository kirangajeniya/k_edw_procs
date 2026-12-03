-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadManualAdjustmentFutureCashflowsDummyDimensions


CREATE PROCEDURE [amlg].[spLoadManualAdjustmentFutureCashflowsDummyDimensions]
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
		@intAuditKey INT
	)
AS
	
	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-11-25	Max Hill			Create dummy dimension members for Manual Adjustment Future Cashflows. Slightly different attributes to Manual Adjustment. eg Inception data not required
	**		2021-04-01  Colin Daley         SD-145060: As part of automating adjustment upload, use latest set of data from staging tables
	******************************************************************************/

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
	
SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP,
		@vdt_data_datetime = CURRENT_TIMESTAMP

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @stgManualAdjustmentFutureCashflowsEtlLogId int = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.ManualAdjustmentFutureCashflows stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode)

		-- Ledger Code dummy record from Manual Adjustment Future Cashflows

		INSERT INTO [amlg].[dimLedgerCode]
		(
			[InsertAuditKey],
			[L01],
			[L02],
			[L03],
			[L04],
			[L05],
			[L06],
			[L07],
			[L08],
			[L09],
			[L10],
			[L01_Description], 
			[L02_Description], 
			[L03_Description],
			[L04_Description],
			[L05_Description],
			[L06_Description],
			[L07_Description],
			[L08_Description],
			[L09_Description],
			[L10_Description],
			[JurisdictionKey],
			[HashValue]
		)
		SELECT  
			@intAuditKey,
			[L01],
			[L02],
			[L03],
			[L04],
			[L05],
			[L06],
			[L07],
			[L08],
			[L09],
			[L10],
			[L01_Description], 
			[L02_Description], 
			[L03_Description],
			[L04_Description],
			[L05_Description],
			[L06_Description],
			[L07_Description],
			[L08_Description],
			[L09_Description],
			[L10_Description],
			[JurisdictionKey],
			[HashValue]
		FROM 
		(
			SELECT  
				stg.[L01],
				stg.[L02],
				stg.[L03],
				stg.[L04],
				stg.[L05],
				stg.[L06],
				stg.[L07],
				stg.[L08],
				stg.[L09],
				stg.[L10],
				stg.[L01_Description], 
				stg.[L02_Description], 
				stg.[L03_Description],
				stg.[L04_Description],
				stg.[L05_Description],
				stg.[L06_Description],
				stg.[L07_Description],
				stg.[L08_Description],
				stg.[L09_Description],
				stg.[L10_Description],
				ISNULL(ldg.JurisdictionKey, -1) JurisdictionKey,
				CONVERT(VARCHAR(36), HASHBYTES('SHA1',
							'Manual Adjustment Future Cashflows|' +
							stg.[L01]+ '|' +
							stg.[L03]+ '|' +
							ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
								)) [HashValue]
			FROM 
			(	
				SELECT  DISTINCT ISNULL([L01], '') COLLATE DATABASE_DEFAULT [L01],
						'Manual Adjustment Future Cashflows' [L02],
						ISNULL([L03], '') COLLATE DATABASE_DEFAULT [L03],
						'Manual Adjustment Future Cashflows' [L04],
						'Manual Adjustment Future Cashflows' [L05],
						'Manual Adjustment Future Cashflows' [L06],
						'Manual Adjustment Future Cashflows' [L07],
						'Manual Adjustment Future Cashflows' [L08],
						'Manual Adjustment Future Cashflows' [L09],
						'Manual Adjustment Future Cashflows' [L10],
						COALESCE(l1.[NAME], [L01], '') COLLATE DATABASE_DEFAULT [L01_Description], 
						'Manual Adjustment Future Cashflows' [L02_Description], 
						COALESCE(l3.[NAME], [L03], '') COLLATE DATABASE_DEFAULT [L03_Description],
						'Manual Adjustment Future Cashflows' [L04_Description],
						'Manual Adjustment Future Cashflows' [L05_Description],
						'Manual Adjustment Future Cashflows' [L06_Description],
						'Manual Adjustment Future Cashflows' [L07_Description],
						'Manual Adjustment Future Cashflows' [L08_Description],
						'Manual Adjustment Future Cashflows' [L09_Description],
						'Manual Adjustment Future Cashflows' [L10_Description]
				FROM    [stg].[ManualAdjustmentFutureCashflows] mafc
				LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l1 ON l1.[ANL_CODE] = mafc.[L01] AND l1.[ANL_CAT_ID] = '01'
				LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l3 ON l3.[ANL_CODE] = mafc.[L03] AND l3.[ANL_CAT_ID] = '03'
				WHERE	mafc.[JurisdictionCode] = @vchJurisdictionCode
				AND		mafc.EtlLogId = @stgManualAdjustmentFutureCashflowsEtlLogId

			) stg
			JOIN [amlg].[dimLedger] ldg ON stg.[L01] = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
			JOIN [amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		) src
		WHERE src.[HashValue] NOT IN
		(
			SELECT	trg.[HashValue]
			FROM	[amlg].[dimLedgerCode] trg
			WHERE	trg.[HashValue] = src.[HashValue]
		)
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		-- Organisation dummy record from Manual Adjustment Future Cashflows


		INSERT INTO [amlg].[dimOrganisation] WITH (TABLOCK)
		(
			[InsertAuditKey],
			[BusinessTypeKey],
			[InsurerKey],
			[BranchKey],
			[IssuingBranchKey],
			[JurisdictionKey],
			[AffiliateBranchKey],
			[EdwLineOfBusinessKey],
			[LineOfBusinessKey],
			[MasterAffiliateFlag],
			[BranchCode],
			[AffiliateBranchCode],
			[ProductGroup],
			[Department],
			[PropertyCasualtyFlag], --[T9Code]
			[ActuarialLOB],
			[AwwFlag],
			[AffiliateDepartmentCode],
			[USBusinessTypeFlag],
			[MasterRegion],
			[AffiliateRegion],
			[LloydsClassOfBusinessCode],
			[LloydsClassOfBusiness],
			[HashValue]
		)
		SELECT	@intAuditKey,
				src.[BusinessTypeKey],
				src.[InsurerKey],
				src.[BranchKey],
				src.[IssuingBranchKey],
				jur.[JurisdictionKey],
				src.[AffiliateBranchKey],
				src.[EdwLineOfBusinessKey],
				src.[LineOfBusinessKey],
				src.[MasterAffiliateFlag],
				src.[BranchCode],
				src.[AffiliateBranchCode],
				src.[ProductGroup],
				src.[Department],
				src.[PropertyCasualtyFlag], --[T9Code]
				src.[ActuarialLOB],
				src.[AwwFlag],
				src.[AffiliateDepartmentCode],
				src.[USBusinessTypeFlag],
				src.[MasterRegion],
				src.[AffiliateRegion],
				src.[LloydsClassOfBusinessCode],
				src.[LloydsClassOfBusinessCode],
				src.[HashValue]
		FROM
		(
			SELECT	stg.[BusinessTypeKey],
					stg.[InsurerKey],
					stg.[BranchKey],
					stg.[IssuingBranchKey],
					stg.[AffiliateBranchKey],
					stg.[EdwLineOfBusinessKey],
					stg.[LineOfBusinessKey],
					stg.[MasterAffiliateFlag],
					stg.[BranchCode],
					stg.[AffiliateBranchCode],
					stg.[ProductGroup],
					stg.[Department],
					stg.[PropertyCasualtyFlag], --[T9Code]
					stg.[ActuarialLOB],
					stg.[AwwFlag],
					stg.[AffiliateDepartmentCode],
					stg.[USBusinessTypeFlag],
					stg.[MasterRegion],
					stg.[AffiliateRegion],
					stg.[LloydsClassOfBusinessCode],
					stg.[LloydsClassOfBusiness],
					stg.[HashValue]

			FROM
			(
				SELECT DISTINCT
						-1 [BusinessTypeKey],
						-1 [InsurerKey],
						-1 [BranchKey],
						-1 [IssuingBranchKey],
						-1 [AffiliateBranchKey],
						-1 [EdwLineOfBusinessKey],
						-1 [LineOfBusinessKey],
						'Manual Adjustment Future Cashflows' AS [MasterAffiliateFlag],
						'Manual Adjustment Future Cashflows' AS [BranchCode],
						'Manual Adjustment Future Cashflows' AS [AffiliateBranchCode],
						ISNULL(mafc.[ProductGroup], '') AS [ProductGroup],
						'Manual Adjustment Future Cashflows' AS [Department],
						'Manual Adjustment Future Cashflows' AS [PropertyCasualtyFlag], --[T9Code]
						ISNULL(mafc.[ActuarialLOB], '') AS [ActuarialLOB],
						'Manual Adjustment Future Cashflows' AS [AwwFlag],
						'Manual Adjustment Future Cashflows' AS [AffiliateDepartmentCode],
						'Manual Adjustment Future Cashflows' AS [USBusinessTypeFlag],
						'Manual Adjustment Future Cashflows' AS [MasterRegion],
						'Manual Adjustment Future Cashflows' AS [AffiliateRegion],
						ISNULL([LloydsClassOfBusinessCode], '') AS [LloydsClassOfBusinessCode],
						ISNULL(CONVERT(VARCHAR(250), cob.[Name] COLLATE DATABASE_DEFAULT) , '') AS [LloydsClassOfBusiness],
						CONVERT(VARCHAR(36), HASHBYTES('SHA1',
													   'Manual Adjustment Future Cashflows|'
													   + ISNULL([ProductGroup], '') + '|' +
													   + ISNULL([ActuarialLOB], '') + '|' +
													   + ISNULL([LloydsClassOfBusinessCode], '') 
													   )) [HashValue]
				FROM    [stg].[ManualAdjustmentFutureCashflows] mafc
				LEFT JOIN	[MDS].[mdm].[Class_Of_Business] cob ON CONVERT(VARCHAR(250), cob.[Code] COLLATE DATABASE_DEFAULT) = mafc.[LloydsClassOfBusinessCode]
				WHERE	mafc.[JurisdictionCode] = @vchJurisdictionCode
				AND		mafc.EtlLogId = @stgManualAdjustmentFutureCashflowsEtlLogId
			) stg
		) src
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionCode] = @vchJurisdictionCode
		WHERE src.[HashValue] NOT IN
		(
			SELECT	trg.[HashValue]
			FROM	[amlg].[dimOrganisation] trg
			WHERE	trg.[HashValue] = src.[HashValue]
		)
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		-- Policy Contract dummy record

		INSERT INTO amlg.dimPolicyContract
			(
				[InsertAuditKey],
				[IsCurrent],
				[src_Code],
				[OrganisationKey],
				[PolicyNumber],
				[SectionReference],
				[PolicySource],
				[UnderwritingYearKey],
				[PolicyTypeCode],
				[PolicyTypeName],
				[ReassuredName],
				[AssuredCompany],
				[AssuredLocationKey],
				[RiskLocationKey],
				[BrokerGroup],
				[BrokerCompany],
				[BrokerCode],
				[PolicyStatus],
				[SectionStatus],
				[IsActiveSectionStatus],
				[ActiveDate],
				[InceptionDate],
				[ExpiryDate],
				[CoverageLength],
				[MasterPolicy],
				[CoverageType],
				[BinderFlag],
				[AgreementType],
				[MasterAgreementType],
				[HashValue]
			)
		SELECT	@intAuditKey [InsertAuditKey],
				src.[IsCurrent],
				src.[HashValue],
				src.[OrganisationKey],
				src.[PolicyNumber],
				src.[SectionReference],
				src.[PolicySource],
				src.[UnderwritingYearKey],
				src.[PolicyTypeCode],
				src.[PolicyTypeName],
				src.[ReassuredName],
				src.[AssuredCompany],
				src.[AssuredLocationKey],
				src.[RiskLocationKey],
				src.[BrokerGroup],
				src.[BrokerCompany],
				src.[BrokerCode],
				src.[PolicyStatus],
				src.[SectionStatus],
				src.[IsActiveSectionStatus],
				src.[ActiveDate],
				src.[InceptionDate],
				src.[ExpiryDate],
				src.[CoverageLength],
				src.[MasterPolicy],
				src.[CoverageType],
				src.[BinderFlag],
				src.[AgreementType],
				src.[MasterAgreementType],
				src.[HashValue]
		FROM
		(SELECT	CONVERT(BIT, 1) [IsCurrent],
					ISNULL(stg.[OrganisationKey], -1) [OrganisationKey],
					stg.[PolicyNumber],
					stg.[SectionReference],
					stg.[PolicySource],
					stg.[UnderwritingYear] [UnderwritingYearKey],
					stg.[ReassuredName],
					stg.[PolicyTypeCode],
					stg.[PolicyTypeName],
					stg.[AssuredCompany],
					stg.[LocationKey] [AssuredLocationKey],
					stg.[LocationKey] [RiskLocationKey],
					stg.[BrokerGroup],
					stg.[BrokerCompany],
					stg.[BrokerCode],
					stg.[PolicyStatus],
					stg.[SectionStatus],
					0 [IsActiveSectionStatus],
					stg.[ActiveDate],
					stg.[InceptionDate],
					stg.[ExpiryDate],
					stg.[CoverageLength],
					stg.[MasterPolicy],
					stg.[CoverageType],
					stg.[BinderFlag],
					stg.[AgreementType],
					stg.[MasterAgreementType],
					CONVERT(VARCHAR(36), HASHBYTES('SHA1',
							'Manual Adjustment Future Cashflows|' +
							ISNULL(CONVERT(VARCHAR(255), stg.[UnderwritingYear]), '') + '|' +
							ISNULL(CONVERT(VARCHAR(255), stg.[LocationKey]), '') 
								)) [HashValue]
			FROM
			(
				SELECT DISTINCT
					-1 AS [OrganisationKey],
					'Manual Adjustment Future Cashflows' AS [PolicyNumber],
					'Manual Adjustment Future Cashflows' AS [SectionReference],
					'Manual Adjustment Future Cashflows' AS [PolicySource],
					ISNULL(mafc.[UnderwritingYear], 0) AS [UnderwritingYear],
					'Manual Adjustment Future Cashflows' AS [ReassuredName],
					'Manual Adjustment Future Cashflows' AS [PolicyTypeCode],
					'Manual Adjustment Future Cashflows' AS [PolicyTypeName],
					'Manual Adjustment Future Cashflows' AS [AssuredCompany],
					ISNULL(loc.[LocationKey], -1) AS [LocationKey],
					'Manual Adjustment Future Cashflows' AS [BrokerGroup],
					'Manual Adjustment Future Cashflows' AS [BrokerCompany],
					'Manual Adjustment Future Cashflows' AS [BrokerCode],
					'Manual Adjustment Future Cashflows' AS [PolicyStatus],
					'Manual Adjustment Future Cashflows' AS [SectionStatus],
					CONVERT(DATETIME, '1753-01-01') AS [ActiveDate],
					CONVERT(DATETIME, '1753-01-01') AS [InceptionDate],
					CONVERT(DATETIME, '1753-01-01') AS [ExpiryDate],
					0 AS [CoverageLength],
					0 AS [MasterPolicy],
					'Manual Adjustment Future Cashflows' AS [CoverageType],
					'N' AS [BinderFlag],
					'Manual Adjustment Future Cashflows' AS [AgreementType],
					'Manual Adjustment Future Cashflows' AS [MasterAgreementType]
				FROM stg.ManualAdjustmentFutureCashflows mafc
				LEFT JOIN [amlg].[dimLocation] loc	ON loc.[Location] = mafc.[SolvencyLocation] AND loc.[IsCurrent] = 1
				WHERE	mafc.[JurisdictionCode] = @vchJurisdictionCode
				AND		mafc.EtlLogId = @stgManualAdjustmentFutureCashflowsEtlLogId
			) stg
			) src
		WHERE src.[HashValue] NOT IN
		(
			SELECT	trg.[HashValue]
			FROM	[amlg].[dimPolicyContract] trg
			WHERE	trg.[HashValue] = src.[HashValue]
		)

		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
		
		--------------------------------------------------------------------------------------------
		
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id =  ETL.dbo.get_day_key(GETDATE()) --ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id,
			@pn_max_external_event_id  = @vn_max_event_id,
			@ps_parameter = @vchJurisdictionCode			
						
    COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

	/*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id,
		@ps_parameter = @vchJurisdictionCode
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

