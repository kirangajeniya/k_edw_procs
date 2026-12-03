-- Database: EIOPA
-- Schema: amlg
-- Procedure: spSnapshotFinancials

--EXEC [amlg].[spSnapshotFinancials] 'lloyds', 20190331, 0
CREATE PROCEDURE [amlg].[spSnapshotFinancials]
	(
		@vchJurisdictionCode VARCHAR(255),
		@intDateKey INT,
		@bitAdjustments BIT = 0
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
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
	
BEGIN TRY 
	--BEGIN TRANSACTION 
		SELECT	@vn_error = 0,
				@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
				@vn_rows_processed = 0,
				@vdt_process_start_datetime = CURRENT_TIMESTAMP,
				@vdt_data_datetime = CONVERT(DATETIME,CONVERT(VARCHAR(8),@intDateKey),112)
		--------------------------------------------------------------------------------------------

		DECLARE @intEDWPreviousVersion INT,
				@intAdjustmentsPreviousVersion INT,
				@intEDWAuditKey INT,
				@intAdjustmentsAuditKey INT,
				@intEDW SMALLINT,
				@vchProcName VARCHAR(255) = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)

		IF @bitAdjustments = 0 --Snapshot all EDW data
		BEGIN
			EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intEDWAuditKey OUTPUT, @vchProcName=@vchProcName
		END
		EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intAdjustmentsAuditKey OUTPUT, @vchProcName=@vchProcName

		SELECT	@intEdw = [DataSourceKey]
		FROM	[amlg].[dimDataSource]
		WHERE	[DataSourceName] = 'EDW'

		SELECT	@intEDWPreviousVersion = MAX(CASE WHEN @bitAdjustments = 0 AND snap.[DataSourceKey] = @intEdw THEN snap.[InsertAuditKey] END),
				@intAdjustmentsPreviousVersion = MAX(CASE WHEN snap.[DataSourceKey] != @intEdw THEN snap.[InsertAuditKey] END)
		FROM	[amlg].[snapFinancials] snap
		JOIN	[amlg].[dimAudit] aud ON snap.[InsertAuditKey] = aud.[AuditKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = snap.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		WHERE	snap.[AccountingDateKey] = @intDateKey
		AND		aud.[IsLatest] = 1


		INSERT INTO [amlg].[snapFinancials]
			(
				[InsertAuditKey]
				,[AccountingDateKey]
				,[DataSourceKey]
				,[PolicyContractKey]
				,[YearKey]
				,[ClaimDetailKey]
				,[OriginalCurrencyKey]
				,[OrganisationKey]
				,[LedgerCodeKey]
				,[SolvencyClassKey]
				,[ParticipantKey]
				,[SolvencyLocationKey]
				,[SCRLocationKey]
				,[RiskCodeKey]
				,[InternalCessionPercent]
				,[GrossWrittenPremiumUSD]
				,[NetWrittenPremiumUSD]
				,[ReinstatementPremiumUSD]
				,[ExternalCedeGrossWrittenPremiumUSD]
				,[InternalCedeGrossWrittenPremiumUSD]
				,[BrokerageUSD]
				,[CommissionUSD]
				,[BrokerageAndCommissionUSD]
				,[AcquisitionCostUSD]
				,[ExternalCedeAcquisitionCostUSD]
				,[ExternalCedeBrokerageUSD]
				,[ExternalCedeCommissionUSD]
				,[CedingCommissionUSD]
				,[ExternalCedeBrokerageAndCommissionUSD]
				,[InternalCedeCedingCommissionUSD]
				,[ICPCedingCommissionIncomeUSD]
				,[InternalCedeAcquisitionCostUSD]
				,[TaxUSD]
				,[ExternalCedeTaxUSD]
				,[MiscellaneousExpensesUSD]
			)
			SELECT
				CASE [DataSourceKey] WHEN @intEDW THEN @intEDWAuditKey ELSE @intAdjustmentsAuditKey END [InsertAuditKey],
				@intDateKey [AccountingDateKey],
				fct.[DataSourceKey],
				fct.[PolicyContractKey],
				fct.[YearKey],
				-1 [ClaimDetailKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				fct.[SolvencyClassKey],
				fct.[ParticipantKey],
				fct.[SolvencyLocationKey],
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent],
				CONVERT(DECIMAL(18,4), SUM([GrossWrittenPremiumUSD])) [GrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), SUM([NetWrittenPremiumUSD])) [NetWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), SUM([ReinstatementPremiumUSD])) [ReinstatementPremiumUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeGrossWrittenPremiumUSD])) [ExternalCedeGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeGrossWrittenPremiumUSD])) [InternalCedeGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), SUM([BrokerageUSD])) [BrokerageUSD],
				CONVERT(DECIMAL(18,4), SUM([CommissionUSD])) [CommissionUSD],
				CONVERT(DECIMAL(18,4), SUM(ISNULL([BrokerageUSD],0)+ISNULL([CommissionUSD],0))) [BrokerageAndCommissionUSD],
				CONVERT(DECIMAL(18,4), SUM([AcquisitionCostUSD])) [AcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeAcquisitionCostUSD])) [ExternalCedeAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeBrokerageUSD])) [ExternalCedeBrokerageUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeCommissionUSD])) [ExternalCedeCommissionUSD],
				CONVERT(DECIMAL(18,4), SUM([CedingCommissionUSD])) [CedingCommissionUSD],
				CONVERT(DECIMAL(18,4), SUM(ISNULL([ExternalCedeBrokerageUSD],0) + ISNULL([ExternalCedeCommissionUSD],0) + ISNULL([CedingCommissionUSD],0))) [ExternalCedeBrokerageAndCommissionUSD],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeCedingCommissionUSD])) [InternalCedeCedingCommissionUSD],
				CONVERT(DECIMAL(18,4), SUM([ICPCedingCommissionIncomeUSD])) [ICPCedingCommissionIncomeUSD],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeAcquisitionCostUSD])) [InternalCedeAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), SUM([TaxUSD])) [TaxUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeTaxUSD])) [ExternalCedeTaxUSD],
				CONVERT(DECIMAL(18,4), SUM([MiscellaneousExpensesUSD])) [MiscellaneousExpensesUSD]
			FROM	[amlg].[fctUnderwriting] fct
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = fct.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	fct.[AccountingDateKey] <= @intDateKey
			AND		(fct.[DataSourceKey] != @intEDW OR @bitAdjustments = 0)
			GROUP BY 
				fct.[DataSourceKey],
				fct.[PolicyContractKey],
				fct.[YearKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				fct.[SolvencyClassKey],
				fct.[ParticipantKey],
				fct.[SolvencyLocationKey],
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent]
			HAVING ISNULL(SUM([GrossWrittenPremiumUSD]), 0) != 0
				OR ISNULL(SUM([NetWrittenPremiumUSD]), 0) != 0
				OR ISNULL(SUM([ReinstatementPremiumUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeGrossWrittenPremiumUSD]), 0) != 0
				OR ISNULL(SUM([InternalCedeGrossWrittenPremiumUSD]), 0) != 0
				OR ISNULL(SUM([BrokerageUSD]), 0) != 0
				OR ISNULL(SUM([CommissionUSD]), 0) != 0
				OR ISNULL(SUM([AcquisitionCostUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeAcquisitionCostUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeBrokerageUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeCommissionUSD]), 0) != 0
				OR ISNULL(SUM([CedingCommissionUSD]), 0) != 0
				OR ISNULL(SUM([InternalCedeCedingCommissionUSD]), 0) != 0
				OR ISNULL(SUM([ICPCedingCommissionIncomeUSD]), 0) != 0
				OR ISNULL(SUM([InternalCedeAcquisitionCostUSD]), 0) != 0
				OR ISNULL(SUM([TaxUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeTaxUSD]), 0) != 0
				OR ISNULL(SUM([MiscellaneousExpensesUSD]), 0) != 0

	
		INSERT INTO [amlg].[snapFinancials]
			(
				[InsertAuditKey]
				,[AccountingDateKey]
				,[DataSourceKey]
				,[PolicyContractKey]
				,[YearKey]
				,[ClaimDetailKey]
				,[OriginalCurrencyKey]
				,[OrganisationKey]
				,[LedgerCodeKey]
				,[SolvencyClassKey]
				,[ParticipantKey]
				,[SolvencyLocationKey]
				,[SCRLocationKey]
				,[RiskCodeKey]
				,[InternalCessionPercent]
				,[ClaimsPaidExcLAEUSD]
				,[ExternalCedeClaimsPaidExcLAEUSD]
				,[InternalCedeClaimsPaidExcLAEUSD]
				,[OutstandingClaimsExcLAEOrig]
				,[ExternalCedeOutstandingClaimsExcLAEOrig]
				,[InternalCedeOutstandingClaimsExcLAEOrig]
				,[OutstandingClaimsExcLAEUSD]
				,[ExternalCedeOutstandingClaimsExcLAEUSD]
				,[InternalCedeOutstandingClaimsExcLAEUSD]
				,[LAEPaidUSD]
				,[ExternalCedeLAEPaidUSD]
				,[InternalCedeLAEPaidUSD]
				,[OutstandingLAEOrig]
				,[ExternalCedeOutstandingLAEOrig]
				,[InternalCedeOutstandingLAEOrig]
				,[OutstandingLAEUSD]
				,[ExternalCedeOutstandingLAEUSD]
				,[InternalCedeOutstandingLAEUSD]
				,[ClaimsHandlingChargeUSD]
				,[ClaimsHandlingChargeOrig]
			)
			SELECT
				CASE [DataSourceKey] WHEN @intEDW THEN @intEDWAuditKey ELSE @intAdjustmentsAuditKey END [InsertAuditKey],
				@intDateKey [AccountingDateKey],		
				fct.[DataSourceKey],
				fct.[PolicyContractKey],
				fct.[YearKey],
				fct.[ClaimDetailKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				fct.[SolvencyClassKey],
				fct.[ParticipantKey],
				fct.[SolvencyLocationKey],
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent],
				CONVERT(DECIMAL(18,4), SUM([ClaimsPaidExcLAEUSD])) [ClaimsPaidExcLAEUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeClaimsPaidExcLAEUSD])) [ExternalCedeClaimsPaidExcLAEUSD],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeClaimsPaidExcLAEUSD])) [InternalCedeClaimsPaidExcLAEUSD],
				CONVERT(DECIMAL(18,4), SUM([OutstandingClaimsExcLAEOrig])) [OutstandingClaimsExcLAEOrig],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeOutstandingClaimsExcLAEOrig])) [ExternalCedeOutstandingClaimsExcLAEOrig],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeOutstandingClaimsExcLAEOrig])) [InternalCedeOutstandingClaimsExcLAEOrig],
				CONVERT(DECIMAL(18,4), SUM([OutstandingClaimsExcLAEUSD])) [OutstandingClaimsExcLAEUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeOutstandingClaimsExcLAEUSD])) [ExternalCedeOutstandingClaimsExcLAEUSD],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeOutstandingClaimsExcLAEUSD])) [InternalCedeOutstandingClaimsExcLAEUSD],
				CONVERT(DECIMAL(18,4), SUM([LAEPaidUSD])) [LAEPaidUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeLAEPaidUSD])) [ExternalCedeLAEPaidUSD],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeLAEPaidUSD])) [InternalCedeLAEPaidUSD],
				CONVERT(DECIMAL(18,4), SUM([OutstandingLAEOrig])) [OutstandingLAEOrig],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeOutstandingLAEOrig])) [ExternalCedeOutstandingLAEOrig],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeOutstandingLAEOrig])) [InternalCedeOutstandingLAEOrig],
				CONVERT(DECIMAL(18,4), SUM([OutstandingLAEUSD])) [OutstandingLAEUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeOutstandingLAEUSD])) [ExternalCedeOutstandingLAEUSD],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeOutstandingLAEUSD])) [InternalCedeOutstandingLAEUSD],
				CONVERT(DECIMAL(18,4), SUM([ClaimsHandlingChargeUSD])) [ClaimsHandlingChargeUSD],
				CONVERT(DECIMAL(18,4), SUM([ClaimsHandlingChargeOrig])) [ClaimsHandlingChargeOrig]
			FROM	[amlg].[fctClaim] fct
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = fct.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	fct.[AccountingDateKey] <= @intDateKey
			AND		(fct.[DataSourceKey] != @intEDW OR @bitAdjustments = 0)
			GROUP BY 
				fct.[DataSourceKey],
				fct.[PolicyContractKey],
				fct.[YearKey],
				fct.[ClaimDetailKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				fct.[SolvencyClassKey],
				fct.[ParticipantKey],
				fct.[SolvencyLocationKey],
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent]
			HAVING ISNULL(SUM([ClaimsPaidExcLAEUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeClaimsPaidExcLAEUSD]), 0) != 0
				OR ISNULL(SUM([InternalCedeClaimsPaidExcLAEUSD]), 0) != 0
				OR ISNULL(SUM([OutstandingClaimsExcLAEOrig]), 0) != 0
				OR ISNULL(SUM([ExternalCedeOutstandingClaimsExcLAEOrig]), 0) != 0
				OR ISNULL(SUM([InternalCedeOutstandingClaimsExcLAEOrig]), 0) != 0
				OR ISNULL(SUM([ClaimsHandlingChargeOrig]), 0) != 0
				OR ISNULL(SUM([OutstandingClaimsExcLAEUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeOutstandingClaimsExcLAEUSD]), 0) != 0
				OR ISNULL(SUM([InternalCedeOutstandingClaimsExcLAEUSD]), 0) != 0
				OR ISNULL(SUM([LAEPaidUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeLAEPaidUSD]), 0) != 0
				OR ISNULL(SUM([InternalCedeLAEPaidUSD]), 0) != 0
				OR ISNULL(SUM([OutstandingLAEOrig]), 0) != 0
				OR ISNULL(SUM([ExternalCedeOutstandingLAEOrig]), 0) != 0
				OR ISNULL(SUM([InternalCedeOutstandingLAEOrig]), 0) != 0
				OR ISNULL(SUM([OutstandingLAEUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeOutstandingLAEUSD]), 0) != 0
				OR ISNULL(SUM([InternalCedeOutstandingLAEUSD]), 0) != 0
				OR ISNULL(SUM([ClaimsHandlingChargeUSD]), 0) != 0

	
		INSERT INTO [amlg].[snapFinancials]
			(
				[InsertAuditKey]
				,[AccountingDateKey]
				,[DataSourceKey]
				,[PolicyContractKey]
				,[YearKey]
				,[ClaimDetailKey]
				,[OriginalCurrencyKey]
				,[OrganisationKey]
				,[LedgerCodeKey]
				,[SolvencyClassKey]
				,[ParticipantKey]
				,[SolvencyLocationKey]
				,[SCRLocationKey]
				,[RiskCodeKey]
				,[InternalCessionPercent]
				,[EarnedGrossWrittenPremiumOrig]
				,[UnearnedGrossWrittenPremiumOrig]
				,[ExternalCedeUnearnedGrossWrittenPremiumOrig]
				,[InternalCedeUnearnedGrossWrittenPremiumOrig]
				,[DeferredAcquisitionCostOrig]
				,[ExternalCedeDeferredAcquisitionCostOrig]
				,[DeferredAcquisitionCostCedingCommissionOrig]
				,[DeferredAcquisitionCostICPCedingCommissionIncomeOrig]
				,[EarnedGrossWrittenPremiumUSD]
				,[UnearnedGrossWrittenPremiumUSD]
				,[ExternalCedeUnearnedGrossWrittenPremiumUSD]
				,[ExternalCedeEarnedGrossWrittenPremiumUSD]
				,[InternalCedeUnearnedGrossWrittenPremiumUSD]
				,[InternalCedeEarnedGrossWrittenPremiumUSD]
				,[IncurredAcquisitionCostUSD]
				,[DeferredAcquisitionCostUSD]
				,[ExternalCedeDeferredAcquisitionCostUSD]
				,[ExternalCedeIncurredAcquisitionCostUSD]
				,[DeferredAcquisitionCostCedingCommissionUSD]
				,[IncurredAcquisitionCostCedingCommissionUSD]
				,[DeferredAcquisitionCostICPCedingCommissionIncomeUSD]
				,[IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			)
			SELECT
				CASE [DataSourceKey] WHEN @intEDW THEN @intEDWAuditKey ELSE @intAdjustmentsAuditKey END [InsertAuditKey],
				@intDateKey [AccountingDateKey],
				fct.[DataSourceKey],
				fct.[PolicyContractKey],
				fct.[YearKey],
				-1 [ClaimDetailKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				fct.[SolvencyClassKey],
				fct.[ParticipantKey],
				fct.[SolvencyLocationKey],
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent],
				CONVERT(DECIMAL(18,4), SUM([EarnedGrossWrittenPremiumOrig])) [EarnedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), SUM([UnearnedGrossWrittenPremiumOrig])) [UnearnedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig])) [ExternalCedeUnearnedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeUnearnedGrossWrittenPremiumOrig])) [InternalCedeUnearnedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), SUM([DeferredAcquisitionCostOrig])) [DeferredAcquisitionCostOrig],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeDeferredAcquisitionCostOrig])) [ExternalCedeDeferredAcquisitionCostOrig],
				CONVERT(DECIMAL(18,4), SUM([DeferredAcquisitionCostCedingCommissionOrig])) [DeferredAcquisitionCostCedingCommissionOrig],
				CONVERT(DECIMAL(18,4), SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig])) [DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				CONVERT(DECIMAL(18,4), SUM([EarnedGrossWrittenPremiumUSD])) [EarnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), SUM([UnearnedGrossWrittenPremiumUSD])) [UnearnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD])) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeEarnedGrossWrittenPremiumUSD])) [ExternalCedeEarnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeUnearnedGrossWrittenPremiumUSD])) [InternalCedeUnearnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeEarnedGrossWrittenPremiumUSD])) [InternalCedeEarnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), SUM([IncurredAcquisitionCostUSD])) [IncurredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), SUM([DeferredAcquisitionCostUSD])) [DeferredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeDeferredAcquisitionCostUSD])) [ExternalCedeDeferredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeIncurredAcquisitionCostUSD])) [ExternalCedeIncurredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), SUM([DeferredAcquisitionCostCedingCommissionUSD])) [DeferredAcquisitionCostCedingCommissionUSD],
				CONVERT(DECIMAL(18,4), SUM([IncurredAcquisitionCostCedingCommissionUSD])) [IncurredAcquisitionCostCedingCommissionUSD],
				CONVERT(DECIMAL(18,4), SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD])) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				CONVERT(DECIMAL(18,4), SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD])) [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			FROM	[amlg].[fctEarnings] fct
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = fct.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	fct.[AccountingDateKey] <= @intDateKey
			AND		(fct.[DataSourceKey] != @intEDW OR @bitAdjustments = 0)
			GROUP BY 
				fct.[DataSourceKey],
				fct.[PolicyContractKey],
				fct.[YearKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				fct.[SolvencyClassKey],
				fct.[ParticipantKey],
				fct.[SolvencyLocationKey],
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent]
			HAVING ISNULL(SUM([EarnedGrossWrittenPremiumOrig]), 0) != 0
				OR ISNULL(SUM([UnearnedGrossWrittenPremiumOrig]), 0) != 0
				OR ISNULL(SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig]), 0) != 0
				OR ISNULL(SUM([InternalCedeUnearnedGrossWrittenPremiumOrig]), 0) != 0
				OR ISNULL(SUM([DeferredAcquisitionCostOrig]), 0) != 0
				OR ISNULL(SUM([ExternalCedeDeferredAcquisitionCostOrig]), 0) != 0
				OR ISNULL(SUM([DeferredAcquisitionCostCedingCommissionOrig]), 0) != 0
				OR ISNULL(SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig]), 0) != 0
				OR ISNULL(SUM([EarnedGrossWrittenPremiumUSD]), 0) != 0
				OR ISNULL(SUM([UnearnedGrossWrittenPremiumUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeEarnedGrossWrittenPremiumUSD]), 0) != 0
				OR ISNULL(SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]), 0) != 0
				OR ISNULL(SUM([InternalCedeEarnedGrossWrittenPremiumUSD]), 0) != 0
				OR ISNULL(SUM([IncurredAcquisitionCostUSD]), 0) != 0
				OR ISNULL(SUM([DeferredAcquisitionCostUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeDeferredAcquisitionCostUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeIncurredAcquisitionCostUSD]), 0) != 0
				OR ISNULL(SUM([DeferredAcquisitionCostCedingCommissionUSD]), 0) != 0
				OR ISNULL(SUM([IncurredAcquisitionCostCedingCommissionUSD]), 0) != 0
				OR ISNULL(SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD]), 0) != 0
				OR ISNULL(SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD]), 0) != 0
	
		INSERT INTO [amlg].[snapFinancials]
			(
				[InsertAuditKey]
				,[AccountingDateKey]
				,[DataSourceKey]
				,[PolicyContractKey]
				,[YearKey]
				,[ClaimDetailKey]
				,[OriginalCurrencyKey]
				,[OrganisationKey]
				,[LedgerCodeKey]
				,[SolvencyClassKey]
				,[ParticipantKey]
				,[SolvencyLocationKey]
				,[SCRLocationKey]
				,[RiskCodeKey]
				,[InternalCessionPercent]
				,[GrossIBNRMajorLossUSD]
				,[GrossIBNRExcMajorLossUSD]
				,[GrossIBNRUSD]
				,[GrossIBNROrig]
				,[ExternalCedeIBNRMajorLossUSD]
				,[ExternalCedeIBNRExcMajorLossUSD]
				,[ExternalCedeIBNRUSD]
				,[ExternalCedeIBNROrig]
				,[InternalCedeIBNRMajorLossUSD]
				,[InternalCedeIBNRExcMajorLossUSD]
				,[InternalCedeIBNRUSD]
				,[ULAEReserveUSD]
				,[ULAEReserveOrig]
				,[InternalCedeULAEReserveUSD]
			)
			SELECT
				CASE [DataSourceKey] WHEN @intEDW THEN @intEDWAuditKey ELSE @intAdjustmentsAuditKey END [InsertAuditKey],
				@intDateKey [AccountingDateKey],
				fct.[DataSourceKey],
				fct.[PolicyContractKey],
				fct.[YearKey],
				-1 [ClaimDetailKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				fct.[SolvencyClassKey],
				fct.[ParticipantKey],
				fct.[SolvencyLocationKey],
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent],
				CONVERT(DECIMAL(18,4), SUM([GrossIBNRMajorLossUSD])) [GrossIBNRMajorLossUSD],
				CONVERT(DECIMAL(18,4), SUM([GrossIBNRExcMajorLossUSD])) [GrossIBNRExcMajorLossUSD],
				CONVERT(DECIMAL(18,4), SUM([GrossIBNRUSD])) [GrossIBNRUSD],
				CONVERT(DECIMAL(18,4), SUM([GrossIBNROrig])) [GrossIBNROrig],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeIBNRMajorLossUSD])) [ExternalCedeIBNRMajorLossUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeIBNRExcMajorLossUSD])) [ExternalCedeIBNRExcMajorLossUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeIBNRUSD])) [ExternalCedeIBNRUSD],
				CONVERT(DECIMAL(18,4), SUM([ExternalCedeIBNROrig])) [ExternalCedeIBNROrig],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeIBNRMajorLossUSD])) [InternalCedeIBNRMajorLossUSD],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeIBNRExcMajorLossUSD])) [InternalCedeIBNRExcMajorLossUSD],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeIBNRUSD])) [InternalCedeIBNRUSD],
				CONVERT(DECIMAL(18,4), SUM([ULAEReserveUSD])) [ULAEReserveUSD],
				CONVERT(DECIMAL(18,4), SUM([ULAEReserveOrig])) [ULAEReserveOrig],
				CONVERT(DECIMAL(18,4), SUM([InternalCedeULAEReserveUSD])) [InternalCedeULAEReserveUSD]
		
			FROM	[amlg].[fctIBNR] fct
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = fct.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	fct.[AccountingDateKey] <= @intDateKey
			AND		(fct.[DataSourceKey] != @intEDW OR @bitAdjustments = 0)
    
			GROUP BY 
				fct.[DataSourceKey],
				fct.[PolicyContractKey],
				fct.[YearKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				fct.[SolvencyClassKey],
				fct.[ParticipantKey],
				fct.[SolvencyLocationKey],
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent]
			HAVING ISNULL(SUM([GrossIBNRMajorLossUSD]), 0) != 0
				OR ISNULL(SUM([GrossIBNRExcMajorLossUSD]), 0) != 0
				OR ISNULL(SUM([GrossIBNRUSD]), 0) != 0
				OR ISNULL(SUM([GrossIBNROrig]), 0) != 0
				OR ISNULL(SUM([ExternalCedeIBNRMajorLossUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeIBNRExcMajorLossUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeIBNRUSD]), 0) != 0
				OR ISNULL(SUM([ExternalCedeIBNROrig]), 0) != 0
				OR ISNULL(SUM([InternalCedeIBNRMajorLossUSD]), 0) != 0
				OR ISNULL(SUM([InternalCedeIBNRExcMajorLossUSD]), 0) != 0
				OR ISNULL(SUM([InternalCedeIBNRUSD]), 0) != 0
				OR ISNULL(SUM([ULAEReserveUSD]), 0) != 0
				OR ISNULL(SUM([ULAEReserveOrig]), 0) != 0
				OR ISNULL(SUM([InternalCedeULAEReserveUSD]), 0) != 0
	
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		IF NOT @intEDWPreviousVersion IS NULL
		BEGIN
			UPDATE	[amlg].[dimAudit]
			SET		[IsLatest] = 0
			WHERE	[AuditKey] = @intEDWPreviousVersion
		END
		IF NOT @intAdjustmentsPreviousVersion IS NULL
		BEGIN
			UPDATE	[amlg].[dimAudit]
			SET		[IsLatest] = 0
			WHERE	[AuditKey] = @intAdjustmentsPreviousVersion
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
						
    --COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    /*IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END*/

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

    SET @vs_user_message = 'Error: Loading destination_table_name between '
        + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
        + CAST(@vn_max_event_id AS VARCHAR) + '.'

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

