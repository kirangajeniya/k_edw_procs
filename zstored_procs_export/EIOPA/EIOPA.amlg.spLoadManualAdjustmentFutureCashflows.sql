-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadManualAdjustmentFutureCashflows


CREATE PROCEDURE [amlg].[spLoadManualAdjustmentFutureCashflows]
	(
		@vchJurisdictionCode VARCHAR(255),
		@intDateKey INT
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-11-25	Max Hill			Update BBNI and FutureInceptedPremium snapshots with entries from ManualAdjustmentFutureCashflows file
	**		2021-04-01  Colin Daley         SD-145060: As part of automating adjustment upload, use latest set of data from staging tables
	**		2022-09-07	Colin Daley			SD-203740: changing committedAcquisitionCost mapping to also populate Brokerage in snapBoundButNotIncepted
	** 20220928 kebroderick SD-203740 Force hotfix deploy #HOTFIX#
	**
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

		DECLARE @intDataSourceKey INT = 12

		DECLARE @intPreviousVersion INT,
				@intAuditKey INT,
				@vchPeriod VARCHAR(255),
				@intRateDateKey INT,
				@stgManualAdjustmentFutureCashflowsEtlLogId int = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.ManualAdjustmentFutureCashflows stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode)
		
		SELECT	@vchPeriod = REPLACE([MonthCode], 'M', '/'),
				@intRateDateKey = CONVERT(INT, CONVERT(VARCHAR(250), [MonthPeriodStart], 112))
		FROM	[amlg].[dimDate]
		WHERE	[DateKey] = @intDateKey
		
		TRUNCATE TABLE [tmpdb].[ManualAdjustmentFutureCashflows]

		INSERT INTO	[tmpdb].[ManualAdjustmentFutureCashflows]
			(
				[InsertDatetime],
				[DataSourceKey],
				[InternalCessionPercent],
				[YearKey],
				[OriginalCurrencyKey],
				[SolvencyClassKey],
				[AccountingDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[pcHashValue],
				[lcHashValue],
				[orgHashValue],
				[EarnedGrossWrittenPremiumNotYetDueUSD],
				[IncurredAcquisitionCostNotYetDueUSD],
				[UnearnedGrossWrittenPremiumNotYetDueUSD],
				[DeferredAcquisitionCostNotYetDueUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				[InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				[OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],
				[OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],
				[OutwardsReinsuranceInternalCedeUnearnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceInternalCedeEarnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceDeferredAcquisitionCostCedingCommissionNotYetDueUSD],
				[OutwardsReinsuranceIncurredAcquisitionCostCedingCommissionNotYetDueUSD],
				[OutwardsReinsuranceDeferredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],
				[OutwardsReinsuranceIncurredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],
				[CommittedGrossWrittenPremiumUSD],
				[CommittedExternalCedeGrossWrittenPremiumUSD],
				[CommittedInternalCedeGrossWrittenPremiumUSD],
				[CommittedAcquisitionCostUSD],
				[CommittedExternalCedeAcquisitionCostUSD],
				[CommittedInternalCedeCedingCommissionUSD],
				[CommittedICPCedingCommissionIncomeUSD]
			)
		SELECT	GETDATE() [InsertDatetime],
				@intDataSourceKey [DataSourceKey],
				mafc.[InternalCessionPercent],
				mafc.[UnderwritingYear] [YearKey],
				ccyOrig.[CurrencyKey] AS [OriginalCurrencyKey],
				sc.[SolvencyClassKey],
				@intDateKey [AccountingDateKey],
				prt.[ParticipantKey],
				loc.[LocationKey] [SolvencyLocationKey],
				loc.[LocationKey] [SCRLocationKey],
				ISNULL([rcc].[RiskCodeKey],-1) AS [RiskCodeKey],
				pcHashValue = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														'Manual Adjustment Future Cashflows|' +
														ISNULL(CONVERT(VARCHAR(255), mafc.[UnderwritingYear]), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), loc.[LocationKey]), '')
															)),
				lcHashValue = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														'Manual Adjustment Future Cashflows|' +
														mafc.[L01]+ '|' +
														mafc.[L03]+ '|' +
														ISNULL(CONVERT(VARCHAR(255), jur.JurisdictionKey), '') 
														)),
				orgHashValue = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														'Manual Adjustment Future Cashflows|'
														+ ISNULL(mafc.[ProductGroup], '') + '|' +
														+ ISNULL(mafc.[ActuarialLOB], '') + '|' +
													    + ISNULL([LloydsClassOfBusinessCode], '') 
														)),
				[EarnedGrossWrittenPremiumNotYetDueUSD],
				[IncurredAcquisitionCostNotYetDueUSD],
				[UnearnedGrossWrittenPremiumNotYetDueUSD],
				[DeferredAcquisitionCostNotYetDueUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				[InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				[OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],
				[OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],
				[OutwardsReinsuranceInternalCedeUnearnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceInternalCedeEarnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceDeferredAcquisitionCostCedingCommissionNotYetDueUSD],
				[OutwardsReinsuranceIncurredAcquisitionCostCedingCommissionNotYetDueUSD],
				[OutwardsReinsuranceDeferredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],
				[OutwardsReinsuranceIncurredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],
				[CommittedGrossWrittenPremiumUSD],
				[CommittedExternalCedeGrossWrittenPremiumUSD],
				[CommittedInternalCedeGrossWrittenPremiumUSD],
				[CommittedAcquisitionCostUSD],
				[CommittedExternalCedeAcquisitionCostUSD],
				[CommittedInternalCedeCedingCommissionUSD],
				[CommittedICPCedingCommissionIncomeUSD]
		FROM	[stg].[ManualAdjustmentFutureCashflows] mafc
		JOIN	[amlg].[dimLocation] loc ON loc.[Location] = mafc.[SolvencyLocation] AND loc.[IsCurrent] = 1
		JOIN	[amlg].[dimSolvencyClass] sc ON sc.[src_Code] = mafc.[SolvencyClassCode] AND sc.[IsCurrent] = 1
		JOIN	[amlg].[dimParticipant] prt ON prt.[ParticipantCode] = mafc.[ParticipantCode] AND prt.[IsCurrent] = 1
		JOIN	[amlg].[dimCurrency] ccyOrig ON ccyOrig.[CurrencyCode] = mafc.[OriginalCurrency] AND ccyOrig.[IsCurrent] = 1
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionCode] = @vchJurisdictionCode
		LEFT JOIN [amlg].[dimRiskCode] rcc on mafc.[RiskCode] = rcc.[RiskCode] AND rcc.[IsCurrent] = 1
		WHERE	mafc.[JurisdictionCode] = @vchJurisdictionCode 
		AND		mafc.[Period] = @vchPeriod
		AND		mafc.EtlLogId = @stgManualAdjustmentFutureCashflowsEtlLogId

		UPDATE	mafc
		SET		[PolicyContractKey] = pc.[PolicyContractKey],
				[OrganisationKey] = org.[OrganisationKey],
				[LedgerCodeKey] = lc.[LedgerCodeKey]
		FROM	[tmpdb].[ManualAdjustmentFutureCashflows] mafc
		JOIN	[amlg].[dimPolicyContract] pc ON pc.[HashValue] = mafc.[pcHashValue] AND pc.[IsCurrent] = 1
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[HashValue] = mafc.[lcHashValue]
		JOIN	[amlg].[dimOrganisation] org ON org.[HashValue] = mafc.[orgHashValue]
		
		
		EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intAuditKey OUTPUT

		SELECT	@intPreviousVersion = MAX(snap.[InsertAuditKey])
		FROM	[amlg].[snapFutureInceptedPremium] snap
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = snap.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[amlg].[dimAudit] aud ON snap.[InsertAuditKey] = aud.[AuditKey]
		WHERE	snap.[AccountingDateKey] = @intDateKey
		AND		aud.[IsLatest] = 1
		AND		snap.[DataSourceKey] = @intDataSourceKey

		INSERT INTO [amlg].[snapFutureInceptedPremium]
		(
			[InsertAuditKey],
			[DataSourceKey],
			[PolicyContractKey],
			[YearKey],
			[OriginalCurrencyKey],
			[OrganisationKey],
			[LedgerCodeKey],
			[SolvencyClassKey],
			[AccountingDateKey],
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent],
			[GrossWrittenPremiumNotYetDueUSD],
			[AcquisitionCostNotYetDueUSD],
			[NetWrittenPremiumNotYetDueUSD],
			[EarnedGrossWrittenPremiumNotYetDueUSD],
			[IncurredAcquisitionCostNotYetDueUSD],
			[UnearnedGrossWrittenPremiumNotYetDueUSD],
			[DeferredAcquisitionCostNotYetDueUSD],
			[ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
			[InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
			[OutwardsReinsurancePremiumNotYetDueUSD],
			[OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
			[OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
			[OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
			[OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],
			[OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],
			[OutwardsReinsuranceInternalCedePremiumNotYetDueUSD],
			[OutwardsReinsuranceInternalCedeUnearnedPremiumNotYetDueUSD],
			[OutwardsReinsuranceInternalCedeEarnedPremiumNotYetDueUSD],
			[OutwardsReinsuranceInternalCedeCedingCommissionNotYetDueUSD],
			[OutwardsReinsuranceDeferredAcquisitionCostCedingCommissionNotYetDueUSD],
			[OutwardsReinsuranceIncurredAcquisitionCostCedingCommissionNotYetDueUSD],
			[OutwardsReinsuranceICPCedingCommissionIncomeNotYetDueUSD],
			[OutwardsReinsuranceDeferredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],
			[OutwardsReinsuranceIncurredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD]
		)
		SELECT	@intAuditKey [InsertAuditKey],
				[DataSourceKey],
				[PolicyContractKey],
				[YearKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				[AccountingDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent],
				ISNULL([EarnedGrossWrittenPremiumNotYetDueUSD],0) - ISNULL([UnearnedGrossWrittenPremiumNotYetDueUSD],0) [GrossWrittenPremiumNotYetDueUSD],
				ISNULL([IncurredAcquisitionCostNotYetDueUSD],0) - ISNULL([DeferredAcquisitionCostNotYetDueUSD],0) [AcquisitionCostNotYetDueUSD],
				ISNULL([EarnedGrossWrittenPremiumNotYetDueUSD],0) - ISNULL([UnearnedGrossWrittenPremiumNotYetDueUSD],0) + ISNULL([IncurredAcquisitionCostNotYetDueUSD],0) - ISNULL([DeferredAcquisitionCostNotYetDueUSD],0) [NetWrittenPremiumNotYetDueUSD],
				[EarnedGrossWrittenPremiumNotYetDueUSD],
				[IncurredAcquisitionCostNotYetDueUSD],
				-[UnearnedGrossWrittenPremiumNotYetDueUSD], --Signage of [UnearnedGrossWrittenPremiumNotYetDueUSD] has been flipped since 2012 and users consider too high risk to fix
				-[DeferredAcquisitionCostNotYetDueUSD],--Signage of [DeferredAcquisitionCostNotYetDueUSD] has been flipped since 2012 and users consider too high risk to fix
				[ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				[InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				ISNULL([OutwardsReinsuranceEarnedPremiumNotYetDueUSD],0) - ISNULL([OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],0) [OutwardsReinsurancePremiumNotYetDueUSD],
				[OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
				ISNULL([OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],0) - ISNULL([OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],0) 	[OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
				[OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],
				[OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],
				ISNULL([OutwardsReinsuranceInternalCedeEarnedPremiumNotYetDueUSD],0) - ISNULL([OutwardsReinsuranceInternalCedeUnearnedPremiumNotYetDueUSD],0) 	[OutwardsReinsuranceInternalCedePremiumNotYetDueUSD],
				[OutwardsReinsuranceInternalCedeUnearnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceInternalCedeEarnedPremiumNotYetDueUSD],
				ISNULL([OutwardsReinsuranceIncurredAcquisitionCostCedingCommissionNotYetDueUSD],0) - ISNULL([OutwardsReinsuranceDeferredAcquisitionCostCedingCommissionNotYetDueUSD],0) 	[OutwardsReinsuranceInternalCedeCedingCommissionNotYetDueUSD],
				[OutwardsReinsuranceDeferredAcquisitionCostCedingCommissionNotYetDueUSD],
				[OutwardsReinsuranceIncurredAcquisitionCostCedingCommissionNotYetDueUSD],
				ISNULL([OutwardsReinsuranceIncurredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],0) - ISNULL([OutwardsReinsuranceDeferredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],0) 	[OutwardsReinsuranceICPCedingCommissionIncomeNotYetDueUSD],
				[OutwardsReinsuranceDeferredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],
				[OutwardsReinsuranceIncurredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD]
		FROM	[tmpdb].[ManualAdjustmentFutureCashflows] mafc
		WHERE NOT 
			(
					ISNULL([EarnedGrossWrittenPremiumNotYetDueUSD],0) = 0
				AND ISNULL([IncurredAcquisitionCostNotYetDueUSD],0) = 0
				AND ISNULL([UnearnedGrossWrittenPremiumNotYetDueUSD],0) = 0
				AND ISNULL([DeferredAcquisitionCostNotYetDueUSD],0) = 0
				AND ISNULL([ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],0) = 0
				AND ISNULL([InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],0) = 0
				AND ISNULL([OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],0) = 0
				AND ISNULL([OutwardsReinsuranceEarnedPremiumNotYetDueUSD],0) = 0
				AND ISNULL([OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],0) = 0
				AND ISNULL([OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],0) = 0
				AND ISNULL([OutwardsReinsuranceInternalCedeUnearnedPremiumNotYetDueUSD],0) = 0
				AND ISNULL([OutwardsReinsuranceInternalCedeEarnedPremiumNotYetDueUSD],0) = 0
				AND ISNULL([OutwardsReinsuranceDeferredAcquisitionCostCedingCommissionNotYetDueUSD],0) = 0
				AND ISNULL([OutwardsReinsuranceIncurredAcquisitionCostCedingCommissionNotYetDueUSD],0) = 0
				AND ISNULL([OutwardsReinsuranceDeferredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],0) = 0
				AND ISNULL([OutwardsReinsuranceIncurredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],0) = 0
			)
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		IF NOT @intPreviousVersion IS NULL
		BEGIN
			UPDATE	[amlg].[dimAudit]
			SET		[IsLatest] = 0
			WHERE	[AuditKey] = @intPreviousVersion
		END
		
		EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intAuditKey OUTPUT

		SELECT	@intPreviousVersion = MAX(snap.[InsertAuditKey])
		FROM	[amlg].[snapBoundButNotIncepted] snap
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = snap.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[amlg].[dimAudit] aud ON snap.[InsertAuditKey] = aud.[AuditKey]
		WHERE	snap.[AccountingDateKey] = @intDateKey
		AND		aud.[IsLatest] = 1
		AND		snap.[DataSourceKey] = @intDataSourceKey

		INSERT INTO [amlg].[snapBoundButNotIncepted]
		(
			[InsertAuditKey],
			[DataSourceKey],
			[PolicyContractKey],
			[YearKey],
			[OriginalCurrencyKey],
			[OrganisationKey],
			[LedgerCodeKey],
			[SolvencyClassKey],
			[AccountingDateKey],
			[EdwDateKey],
			[SettlementDueDateKey],
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent],
			[GrossWrittenPremiumOrig],
			[AcquisitionCostOrig],
			[BrokerageOrig], 
			[GrossWrittenPremiumUSD],
			[ExternalCedeGrossWrittenPremiumUSD],
			[InternalCedeGrossWrittenPremiumUSD],
			[AcquisitionCostUSD],
			[BrokerageUSD], 
			[ExternalCedeAcquisitionCostUSD],
			[InternalCedeCedingCommissionUSD],
			[ICPCedingCommissionIncomeUSD]
		)
		SELECT	@intAuditKey [InsertAuditKey],
				mafc.[DataSourceKey],
				mafc.[PolicyContractKey],
				mafc.[YearKey],
				mafc.[OriginalCurrencyKey],
				mafc.[OrganisationKey],
				mafc.[LedgerCodeKey],
				mafc.[SolvencyClassKey],
				mafc.[AccountingDateKey],
				mafc.[AccountingDateKey],
				mafc.[AccountingDateKey],
				mafc.[ParticipantKey],
				mafc.[SolvencyLocationKey],
				mafc.[SCRLocationKey],
				mafc.[RiskCodeKey],
				mafc.[InternalCessionPercent],
				CONVERT(DECIMAL(18,4), mafc.[CommittedGrossWrittenPremiumUSD]/xr.[ExchangeRate]) [CommittedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), mafc.[CommittedAcquisitionCostUSD]/xr.[ExchangeRate]), 
				CONVERT(DECIMAL(18,4), mafc.[CommittedAcquisitionCostUSD]/xr.[ExchangeRate]) AS [BrokerageOrig], --SD-203740
				mafc.[CommittedGrossWrittenPremiumUSD],
				mafc.[CommittedExternalCedeGrossWrittenPremiumUSD],
				mafc.[CommittedInternalCedeGrossWrittenPremiumUSD],
				mafc.[CommittedAcquisitionCostUSD],
				mafc.[CommittedAcquisitionCostUSD] AS [BrokerageUSD], --SD-203740
				mafc.[CommittedExternalCedeAcquisitionCostUSD],
				mafc.[CommittedInternalCedeCedingCommissionUSD],
				mafc.[CommittedICPCedingCommissionIncomeUSD]
		FROM	[tmpdb].[ManualAdjustmentFutureCashflows] mafc
		LEFT JOIN [amlg].[fctExchangeRate] xr ON xr.[CurrencyKey] = mafc.[OriginalCurrencyKey]
											AND xr.[AccountingDateKey] = @intRateDateKey
		WHERE NOT 
			(
					ISNULL([CommittedGrossWrittenPremiumUSD],0) = 0
				AND ISNULL([CommittedExternalCedeGrossWrittenPremiumUSD],0) = 0
				AND ISNULL([CommittedInternalCedeGrossWrittenPremiumUSD],0) = 0
				AND ISNULL([CommittedAcquisitionCostUSD],0) = 0
				AND ISNULL([CommittedExternalCedeAcquisitionCostUSD],0) = 0
				AND ISNULL([CommittedInternalCedeCedingCommissionUSD],0) = 0
				AND ISNULL([CommittedICPCedingCommissionIncomeUSD],0) = 0
			)
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
		
		
		IF NOT @intPreviousVersion IS NULL
		BEGIN
			UPDATE	[amlg].[dimAudit]
			SET		[IsLatest] = 0
			WHERE	[AuditKey] = @intPreviousVersion
		END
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

