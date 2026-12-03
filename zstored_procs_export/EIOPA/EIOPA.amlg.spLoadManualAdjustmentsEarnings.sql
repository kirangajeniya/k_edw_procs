-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadManualAdjustmentsEarnings


CREATE PROCEDURE [amlg].[spLoadManualAdjustmentsEarnings]
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME,
		@bitMaintainHistory BIT = 1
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
		@vdt_data_datetime = @dtPeriodEnd

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @StartDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodStart, 112)),
				@EndDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodEnd, 112)),
				@TodayDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), GETDATE(), 112)),
				@DataSourceKey INT = 6,
				@stgManualAdjustmentEtlLogId int = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.ManualAdjustment stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode)

		SELECT	@intAuditKey InsertAuditKey,
				@DataSourceKey DataSourceKey,
				ma.[AdjustmentDescription],
				ma.[InternalCessionPercent],
				ma.[UnderwritingYear] [YearKey],
				ccyOrig.[CurrencyKey] [OriginalCurrencyKey],
				sc.[SolvencyClassKey],
				accdt.[DateKey] [AccountingDateKey],
				@TodayDateKey [EdwDateKey],
				prt.[ParticipantKey],
				loc.[LocationKey] [SolvencyLocationKey],
				loc.[LocationKey] [SCRLocationKey],
				ISNULL([rcc].[RiskCodeKey],-1) AS [RiskCodeKey],

				CONVERT(DECIMAL(18,4), ((ISNULL(ma.[GrossWrittenPremiumUSD],0)+ISNULL(ma.[UnearnedGrossWrittenPremiumCurrentUSD],0))/xr.[ExchangeRate])*at.d_c) [EarnedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), (ma.[UnearnedGrossWrittenPremiumCurrentUSD]/xr.[ExchangeRate])*at.d_c) [UnearnedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), ((ISNULL(ma.[BrokerageUSD],0)+ISNULL(ma.[CommissionUSD],0)+ISNULL(ma.[MiscellaneousExpensesUSD],0)+ISNULL(ma.[TaxUSD],0))+ISNULL(ma.[DeferredAcquisitionCostUSD],0))/xr.[ExchangeRate]*at.d_c) [IncurredAcquisitionCostOrig],
				CONVERT(DECIMAL(18,4), (ma.[DeferredAcquisitionCostCurrentUSD]/xr.[ExchangeRate])*at.d_c) [DeferredAcquisitionCostOrig],
				CONVERT(DECIMAL(18,4), (ma.[ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD]/xr.[ExchangeRate])*at.d_c) [ExternalCedeUnearnedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), (ma.[InternalCedeUnearnedGrossWrittenPremiumUSD]/xr.[ExchangeRate])*at.d_c) [InternalCedeUnearnedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), (ma.[ExternalCedeDeferredAcquisitionCostCurrentUSD]/xr.[ExchangeRate])*at.d_c) [ExternalCedeDeferredAcquisitionCostOrig],
				CONVERT(DECIMAL(18,4), ((ISNULL(ma.[DeferredAcquisitionCostCedingCommissionUSD],0)+ISNULL(ma.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0))/xr.[ExchangeRate])*at.d_c) [InternalCedeDeferredAcquisitionCostOrig],
				CONVERT(DECIMAL(18,4), (ma.[DeferredAcquisitionCostCedingCommissionUSD]/xr.[ExchangeRate])*at.d_c) [DeferredAcquisitionCostCedingCommissionOrig],
				CONVERT(DECIMAL(18,4), (ma.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD]/xr.[ExchangeRate])*at.d_c) [DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				CONVERT(DECIMAL(18,4), (ISNULL(ma.[GrossWrittenPremiumUSD],0)+ISNULL(ma.[UnearnedGrossWrittenPremiumUSD],0))*at.d_c) [EarnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), ma.[UnearnedGrossWrittenPremiumUSD]*at.d_c) [UnearnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), ((ISNULL(ma.[BrokerageUSD],0)+ISNULL(ma.[CommissionUSD],0)+ISNULL(ma.[MiscellaneousExpensesUSD],0)+ISNULL(ma.[TaxUSD],0))+ISNULL(ma.[DeferredAcquisitionCostUSD],0))*at.d_c) [IncurredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), ma.[DeferredAcquisitionCostUSD]*at.d_c) [DeferredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), (ISNULL(ma.[ExternalCedeGrossWrittenPremiumUSD],0)+ISNULL(ma.[ExternalCedeUnearnedGrossWrittenPremiumUSD],0))*at.d_c) [ExternalCedeEarnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), ma.[ExternalCedeUnearnedGrossWrittenPremiumUSD]*at.d_c) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), (ISNULL(ma.[InternalCedeGrossWrittenPremiumUSD],0)+ISNULL(ma.[InternalCedeUnearnedGrossWrittenPremiumUSD],0))*at.d_c) [InternalCedeEarnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), ma.[InternalCedeUnearnedGrossWrittenPremiumUSD]*at.d_c) [InternalCedeUnearnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), ((ISNULL(ma.[ExternalCedeBrokerageUSD],0)+ISNULL(ma.[ExternalCedeCommissionUSD],0)+ISNULL(ma.[ExternalCedeTaxUSD],0))+ma.[ExternalCedeDeferredAcquisitionCostUSD])*at.d_c) [ExternalCedeIncurredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), ma.[ExternalCedeDeferredAcquisitionCostUSD]*at.d_c) [ExternalCedeDeferredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), (ISNULL(ma.[DeferredAcquisitionCostCedingCommissionUSD],0)+ISNULL(ma.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0))*at.d_c) [InternalCedeDeferredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), ma.[DeferredAcquisitionCostCedingCommissionUSD]*at.d_c) [DeferredAcquisitionCostCedingCommissionUSD],
				CONVERT(DECIMAL(18,4), (ISNULL(ma.[InternalCedeCedingCommissionUSD],0) - ISNULL(ma.[DeferredAcquisitionCostCedingCommissionUSD],0))*at.d_c) [IncurredAcquisitionCostCedingCommissionUSD],
				CONVERT(DECIMAL(18,4), ma.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD]*at.d_c) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				CONVERT(DECIMAL(18,4), (ISNULL([ICPCedingCommissionIncomeUSD],0) - ISNULL(ma.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0))*at.d_c) [IncurredAcquisitionCostICPCedingCommissionIncomeUSD],
				pcHashValue = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														'Manual Adjustment|' +
														ISNULL(CONVERT(VARCHAR(255), loc.[LocationKey]), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), ma.[InceptionDate], 112), '')
															)),
				lcHashValue = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														'Manual Adjustment|' +
														ma.[L01]+ '|' +
														ma.[L03]+ '|' +
														ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
														)),
				orgHashValue = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														'Manual Adjustment|'
														+ ISNULL(ma.[ProductGroup], '') + '|' +
														+ ISNULL(ma.[ActuarialLOB], '') 
														))
		INTO	#tmpMA
		FROM	stg.ManualAdjustment ma
		JOIN	
		(
			SELECT 'Reverse' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
			UNION ALL
			SELECT 'Reverse' AS AdjType, 1 AS PeriodShift, -1.0 AS d_c
			UNION ALL
			SELECT 'Static' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
		) at ON at.AdjType = ma.[ReversingStatic]
		JOIN	[amlg].[dimDate] accdt ON DATEADD(month, at.[PeriodShift], CONVERT(DATETIME, [Period] + '/01')) = accdt.[Date] 
		JOIN	[amlg].[dimLedger] ldg ON ma.[L01] = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
		JOIN	[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[amlg].[dimLocation] loc ON loc.[Location] = ma.[SolvencyLocation] AND loc.[IsCurrent] = 1
		JOIN	[amlg].[dimDate] prd ON CONVERT(DATETIME, [Period] + '/01') = prd.[Date] 
		JOIN	[amlg].[dimCurrency] ccyOrig ON ccyOrig.[CurrencyCode] = ma.[OriginalCurrency] AND ccyOrig.[IsCurrent] = 1
		JOIN	[amlg].[fctExchangeRate] xr ON xr.[CurrencyKey] = ccyOrig.[CurrencyKey]
											AND xr.[AccountingDateKey] = prd.[DateKey]
		JOIN	[amlg].[dimSolvencyClass] sc ON sc.[src_Code] = ma.[SolvencyClassCode] AND sc.[IsCurrent] = 1
		JOIN	[amlg].[dimParticipant] prt ON prt.[ParticipantCode] = ma.[ParticipantCode]	AND prt.[IsCurrent] = 1
		LEFT JOIN	[amlg].[dimRiskCode] rcc on ma.[RiskCode] = rcc.[RiskCode] AND rcc.[IsCurrent] = 1
		WHERE	ma.[JurisdictionCode] = @vchJurisdictionCode 
		AND		ma.EtlLogId = @stgManualAdjustmentEtlLogId
		AND		accdt.DateKey BETWEEN @StartDateKey AND @EndDateKey
		AND NOT (
				ISNULL(ma.[GrossWrittenPremiumUSD],0) = 0
			AND	ISNULL(ma.[UnearnedGrossWrittenPremiumCurrentUSD],0) = 0
			AND	ISNULL(ma.[UnearnedGrossWrittenPremiumUSD],0) = 0
			AND	ISNULL(ma.[BrokerageUSD],0) = 0
			AND	ISNULL(ma.[CommissionUSD],0) = 0
			AND	ISNULL(ma.[MiscellaneousExpensesUSD],0) = 0
			AND	ISNULL(ma.[TaxUSD],0) = 0
			AND	ISNULL(ma.[DeferredAcquisitionCostUSD],0) = 0
			AND	ISNULL(ma.[DeferredAcquisitionCostCurrentUSD],0) = 0
			AND	ISNULL(ma.[ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD],0) = 0
			AND	ISNULL(ma.[InternalCedeUnearnedGrossWrittenPremiumUSD],0) = 0
			AND	ISNULL(ma.[ExternalCedeDeferredAcquisitionCostCurrentUSD],0) = 0
			AND	ISNULL(ma.[DeferredAcquisitionCostCedingCommissionUSD],0) = 0
			AND	ISNULL(ma.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0) = 0
			AND	ISNULL(ma.[ExternalCedeGrossWrittenPremiumUSD],0) = 0
			AND	ISNULL(ma.[ExternalCedeUnearnedGrossWrittenPremiumUSD],0) = 0
			AND	ISNULL(ma.[InternalCedeGrossWrittenPremiumUSD],0) = 0
			AND	ISNULL(ma.[ExternalCedeBrokerageUSD],0) = 0
			AND	ISNULL(ma.[ExternalCedeCommissionUSD],0) = 0
			AND	ISNULL(ma.[ExternalCedeTaxUSD],0) = 0
			AND	ISNULL(ma.[ExternalCedeDeferredAcquisitionCostUSD],0) = 0
			AND	ISNULL(ma.[InternalCedeCedingCommissionUSD],0) = 0 
			AND	ISNULL(ma.[ICPCedingCommissionIncomeUSD],0) = 0
			)
	
		SELECT	ma.*,
				pc.[PolicyContractKey],
				org.OrganisationKey,
				lc.LedgerCodeKey
		INTO	#tmpEarnings
		FROM	#tmpMA ma
		JOIN	[amlg].[dimPolicyContract] pc ON pc.[HashValue] = ma.[pcHashValue] AND pc.[IsCurrent] = 1
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[HashValue] = ma.[lcHashValue]
		JOIN	[amlg].[dimOrganisation] org ON org.[HashValue] = ma.[orgHashValue]

		IF @bitMaintainHistory = 1 
		BEGIN
			INSERT INTO #tmpEarnings WITH (TABLOCK)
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
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent],
				[EarnedGrossWrittenPremiumOrig],
				[UnearnedGrossWrittenPremiumOrig],
				[IncurredAcquisitionCostOrig],
				[DeferredAcquisitionCostOrig],
				[ExternalCedeUnearnedGrossWrittenPremiumOrig],
				[InternalCedeUnearnedGrossWrittenPremiumOrig],
				[ExternalCedeDeferredAcquisitionCostOrig],
				[InternalCedeDeferredAcquisitionCostOrig],
				[DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				[EarnedGrossWrittenPremiumUSD],
				[UnearnedGrossWrittenPremiumUSD],
				[IncurredAcquisitionCostUSD],
				[DeferredAcquisitionCostUSD],
				[ExternalCedeEarnedGrossWrittenPremiumUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumUSD],
				[InternalCedeEarnedGrossWrittenPremiumUSD],
				[InternalCedeUnearnedGrossWrittenPremiumUSD],
				[ExternalCedeIncurredAcquisitionCostUSD],
				[ExternalCedeDeferredAcquisitionCostUSD],
				[InternalCedeDeferredAcquisitionCostUSD],
				[DeferredAcquisitionCostCedingCommissionUSD],
				[DeferredAcquisitionCostICPCedingCommissionIncomeUSD]
			)
			SELECT 
				@intAuditKey [InsertAuditKey],
				earn.[DataSourceKey],
				earn.[PolicyContractKey],
				earn.[YearKey],
				earn.[OriginalCurrencyKey],
				earn.[OrganisationKey],
				earn.[LedgerCodeKey],
				earn.[SolvencyClassKey],
				earn.[AccountingDateKey],
				@TodayDateKey,
				earn.[ParticipantKey],
				earn.[SolvencyLocationKey],
				earn.[SCRLocationKey],
				earn.[RiskCodeKey],
				earn.[InternalCessionPercent],
				[EarnedGrossWrittenPremiumOrig]*-1,
				[UnearnedGrossWrittenPremiumOrig]*-1,
				[IncurredAcquisitionCostOrig]*-1,
				[DeferredAcquisitionCostOrig]*-1,
				[ExternalCedeUnearnedGrossWrittenPremiumOrig]*-1,
				[InternalCedeUnearnedGrossWrittenPremiumOrig]*-1,
				[ExternalCedeDeferredAcquisitionCostOrig]*-1,
				[InternalCedeDeferredAcquisitionCostOrig]*-1,
				[DeferredAcquisitionCostICPCedingCommissionIncomeOrig]*-1,
				[EarnedGrossWrittenPremiumUSD]*-1,
				[UnearnedGrossWrittenPremiumUSD]*-1,
				[IncurredAcquisitionCostUSD]*-1,
				[DeferredAcquisitionCostUSD]*-1,
				[ExternalCedeEarnedGrossWrittenPremiumUSD]*-1,
				[ExternalCedeUnearnedGrossWrittenPremiumUSD]*-1,
				[InternalCedeEarnedGrossWrittenPremiumUSD]*-1,
				[InternalCedeUnearnedGrossWrittenPremiumUSD]*-1,
				[ExternalCedeIncurredAcquisitionCostUSD]*-1,
				[ExternalCedeDeferredAcquisitionCostUSD]*-1,
				[InternalCedeDeferredAcquisitionCostUSD]*-1,
				[DeferredAcquisitionCostCedingCommissionUSD]*-1,
				[DeferredAcquisitionCostICPCedingCommissionIncomeUSD]*-1
			FROM	[amlg].[fctEarnings] earn
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = earn.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	earn.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			AND		earn.[DataSourceKey] = @DataSourceKey
		END
		ELSE
		BEGIN
			DELETE	earn
			FROM	[amlg].[fctEarnings] earn
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = earn.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	earn.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			AND		earn.[DataSourceKey] = @DataSourceKey
		END

		INSERT INTO [amlg].[fctEarnings] WITH (TABLOCK)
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
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent],
			[EarnedGrossWrittenPremiumOrig],
			[UnearnedGrossWrittenPremiumOrig],
			[IncurredAcquisitionCostOrig],
			[DeferredAcquisitionCostOrig],
			[ExternalCedeUnearnedGrossWrittenPremiumOrig],
			[InternalCedeUnearnedGrossWrittenPremiumOrig],
			[ExternalCedeDeferredAcquisitionCostOrig],
			[InternalCedeDeferredAcquisitionCostOrig],
			[DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
			[EarnedGrossWrittenPremiumUSD],
			[UnearnedGrossWrittenPremiumUSD],
			[IncurredAcquisitionCostUSD],
			[DeferredAcquisitionCostUSD],
			[ExternalCedeEarnedGrossWrittenPremiumUSD],
			[ExternalCedeUnearnedGrossWrittenPremiumUSD],
			[InternalCedeEarnedGrossWrittenPremiumUSD],
			[InternalCedeUnearnedGrossWrittenPremiumUSD],
			[ExternalCedeIncurredAcquisitionCostUSD],
			[ExternalCedeDeferredAcquisitionCostUSD],
			[InternalCedeDeferredAcquisitionCostUSD],
			[DeferredAcquisitionCostCedingCommissionUSD],
			[DeferredAcquisitionCostICPCedingCommissionIncomeUSD]
		)
		SELECT	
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
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent],
			SUM([EarnedGrossWrittenPremiumOrig]) [EarnedGrossWrittenPremiumOrig],
			SUM([UnearnedGrossWrittenPremiumOrig]) [UnearnedGrossWrittenPremiumOrig],
			SUM([IncurredAcquisitionCostOrig]) [IncurredAcquisitionCostOrig],
			SUM([DeferredAcquisitionCostOrig]) [DeferredAcquisitionCostOrig],
			SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig]) [ExternalCedeUnearnedGrossWrittenPremiumOrig],
			SUM([InternalCedeUnearnedGrossWrittenPremiumOrig]) [InternalCedeUnearnedGrossWrittenPremiumOrig],
			SUM([ExternalCedeDeferredAcquisitionCostOrig]) [ExternalCedeDeferredAcquisitionCostOrig],
			SUM([InternalCedeDeferredAcquisitionCostOrig]) [InternalCedeDeferredAcquisitionCostOrig],
			SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig]) [DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
			SUM([EarnedGrossWrittenPremiumUSD]) [EarnedGrossWrittenPremiumUSD],
			SUM([UnearnedGrossWrittenPremiumUSD]) [UnearnedGrossWrittenPremiumUSD],
			SUM([IncurredAcquisitionCostUSD]) [IncurredAcquisitionCostUSD],
			SUM([DeferredAcquisitionCostUSD]) [DeferredAcquisitionCostUSD],
			SUM([ExternalCedeEarnedGrossWrittenPremiumUSD]) [ExternalCedeEarnedGrossWrittenPremiumUSD],
			SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
			SUM([InternalCedeEarnedGrossWrittenPremiumUSD]) [InternalCedeEarnedGrossWrittenPremiumUSD],
			SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]) [InternalCedeUnearnedGrossWrittenPremiumUSD],
			SUM([ExternalCedeIncurredAcquisitionCostUSD]) [ExternalCedeIncurredAcquisitionCostUSD],
			SUM([ExternalCedeDeferredAcquisitionCostUSD]) [ExternalCedeDeferredAcquisitionCostUSD],
			SUM([InternalCedeDeferredAcquisitionCostUSD]) [InternalCedeDeferredAcquisitionCostUSD],
			SUM([DeferredAcquisitionCostCedingCommissionUSD]) [DeferredAcquisitionCostCedingCommissionUSD],
			SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD]) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD]
		FROM  #tmpEarnings
		GROUP BY [InsertAuditKey],
			[DataSourceKey],
			[PolicyContractKey],
			[YearKey],
			[OriginalCurrencyKey],
			[OrganisationKey],
			[LedgerCodeKey],
			[SolvencyClassKey],
			[AccountingDateKey],
			[EdwDateKey],
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent]
		HAVING SUM([EarnedGrossWrittenPremiumOrig]) != 0
			OR SUM([UnearnedGrossWrittenPremiumOrig]) != 0
			OR SUM([IncurredAcquisitionCostOrig]) != 0
			OR SUM([DeferredAcquisitionCostOrig]) != 0
			OR SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig]) != 0
			OR SUM([InternalCedeUnearnedGrossWrittenPremiumOrig]) != 0
			OR SUM([ExternalCedeDeferredAcquisitionCostOrig]) != 0
			OR SUM([InternalCedeDeferredAcquisitionCostOrig]) != 0
			OR SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig]) != 0
			OR SUM([EarnedGrossWrittenPremiumUSD]) != 0
			OR SUM([UnearnedGrossWrittenPremiumUSD]) != 0
			OR SUM([IncurredAcquisitionCostUSD]) != 0
			OR SUM([DeferredAcquisitionCostUSD]) != 0
			OR SUM([ExternalCedeEarnedGrossWrittenPremiumUSD]) != 0
			OR SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]) != 0
			OR SUM([InternalCedeEarnedGrossWrittenPremiumUSD]) != 0
			OR SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]) != 0
			OR SUM([ExternalCedeIncurredAcquisitionCostUSD]) != 0
			OR SUM([ExternalCedeDeferredAcquisitionCostUSD]) != 0
			OR SUM([InternalCedeDeferredAcquisitionCostUSD]) != 0
			OR SUM([DeferredAcquisitionCostCedingCommissionUSD]) != 0
			OR SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD]) != 0

		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		DROP TABLE #tmpEarnings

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

