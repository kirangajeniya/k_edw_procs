-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadBulkAdjustmentsEarnings


CREATE PROCEDURE [amlg].[spLoadBulkAdjustmentsEarnings]
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME,
		@bitMaintainHistory BIT = 1
	)
AS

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
				@DataSourceKey INT = 3 


		SELECT	@intAuditKey [InsertAuditKey],
				@DataSourceKey [DataSourceKey],
				--ba.[Adjustment Description],
				edw.[PolicyContractKey],
				edw.[YearKey],
				edw.[OriginalCurrencyKey],
				edw.[OrganisationKey],
				edw.[LedgerCodeKey],
				edw.[SolvencyClassKey],
				accdt.[DateKey] [AccountingDateKey],
				edw.[EdwDateKey],
				edw.[ParticipantKey],
				edw.[SolvencyLocationKey],
				edw.[SCRLocationKey],
				edw.[RiskCodeKey],
				CONVERT(DECIMAL(18,4), (((ISNULL(ba.[GrossWrittenPremiumUSD],0)+ISNULL(ba.[UnearnedGrossWrittenPremiumCurrentUSD],0))/xr.[ExchangeRate])*at.d_c*edw.[EarnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[EarnedGrossWrittenPremiumUSD],0)) [EarnedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), ((ba.[UnearnedGrossWrittenPremiumCurrentUSD]/xr.[ExchangeRate])*at.d_c*edw.[UnearnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[UnearnedGrossWrittenPremiumUSD],0)) [UnearnedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), ((ba.[ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD]/xr.[ExchangeRate])*at.d_c*edw.[ExternalCedeUnearnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[ExternalCedeUnearnedGrossWrittenPremiumUSD],0)) [ExternalCedeUnearnedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), ((ba.[InternalCedeUnearnedGrossWrittenPremiumCurrentUSD]/xr.[ExchangeRate])*at.d_c*edw.[InternalCedeUnearnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[InternalCedeUnearnedGrossWrittenPremiumUSD],0)) [InternalCedeUnearnedGrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), ((ba.[ExternalCedeDeferredAcquisitionCostCurrentUSD]/xr.[ExchangeRate])*at.d_c*edw.[ExternalCedeDeferredAcquisitionCostUSD])/NULLIF(edw_agg.[ExternalCedeDeferredAcquisitionCostUSD],0)) [ExternalCedeDeferredAcquisitionCostOrig],
				CONVERT(DECIMAL(18,4), ((ba.[InternalCedeDeferredAcquisitionCostCurrentUSD]/xr.[ExchangeRate])*at.d_c*edw.[InternalCedeDeferredAcquisitionCostUSD])/NULLIF(edw_agg.[InternalCedeDeferredAcquisitionCostUSD],0)) [InternalCedeDeferredAcquisitionCostOrig],
				CONVERT(DECIMAL(18,4), ((ba.[DeferredAcquisitionCostICPCedingCommissionIncomeCurrentUSD]/xr.[ExchangeRate])*at.d_c*edw.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD])/NULLIF(edw_agg.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0)) [DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				CONVERT(DECIMAL(18,4), ((ISNULL(ba.[GrossWrittenPremiumUSD],0)+ISNULL(ba.[UnearnedGrossWrittenPremiumUSD],0))*at.d_c*edw.[EarnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[EarnedGrossWrittenPremiumUSD],0)) [EarnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), (ba.[UnearnedGrossWrittenPremiumUSD]*at.d_c*edw.[UnearnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[UnearnedGrossWrittenPremiumUSD],0)) [UnearnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), (((ISNULL(ba.[BrokerageUSD],0)+ISNULL(ba.[CommissionUSD],0)+ISNULL(ba.[MiscellaneousExpensesUSD],0)+ISNULL(ba.[TaxUSD],0))+ISNULL(ba.[DeferredAcquisitionCostUSD],0))*at.d_c*edw.[IncurredAcquisitionCostUSD])/NULLIF(edw_agg.[IncurredAcquisitionCostUSD],0)) [IncurredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), (ba.[DeferredAcquisitionCostUSD]*at.d_c*edw.[DeferredAcquisitionCostUSD])/NULLIF(edw_agg.[DeferredAcquisitionCostUSD],0)) [DeferredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), ((ISNULL(ba.[ExternalCedeGrossWrittenPremiumUSD],0)+ISNULL(ba.[ExternalCedeUnearnedGrossWrittenPremiumUSD],0))*at.d_c*edw.[ExternalCedeEarnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[ExternalCedeEarnedGrossWrittenPremiumUSD],0)) [ExternalCedeEarnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), (ba.[ExternalCedeUnearnedGrossWrittenPremiumUSD]*at.d_c*edw.[ExternalCedeUnearnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[ExternalCedeUnearnedGrossWrittenPremiumUSD],0)) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), ((ISNULL(ba.[InternalCedeGrossWrittenPremiumUSD],0)+ISNULL(ba.[InternalCedeUnearnedGrossWrittenPremiumUSD],0))*at.d_c*edw.[InternalCedeEarnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[InternalCedeEarnedGrossWrittenPremiumUSD],0)) [InternalCedeEarnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), (ba.[InternalCedeUnearnedGrossWrittenPremiumUSD]*at.d_c*edw.[InternalCedeUnearnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[InternalCedeUnearnedGrossWrittenPremiumUSD],0)) [InternalCedeUnearnedGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), (((ISNULL(ba.[ExternalCedeBrokerageUSD],0)+ISNULL(ba.[ExternalCedeCommissionUSD],0)+ISNULL(ba.[ExternalCedeTaxUSD],0))+ba.[ExternalCedeDeferredAcquisitionCostUSD])*at.d_c*edw.[ExternalCedeIncurredAcquisitionCostUSD])/NULLIF(edw_agg.[ExternalCedeIncurredAcquisitionCostUSD],0)) [ExternalCedeIncurredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), (ba.[ExternalCedeDeferredAcquisitionCostUSD]*at.d_c*edw.[ExternalCedeDeferredAcquisitionCostUSD])/NULLIF(edw_agg.[ExternalCedeDeferredAcquisitionCostUSD],0)) [ExternalCedeDeferredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), (ba.[InternalCedeDeferredAcquisitionCostUSD]*at.d_c*edw.[InternalCedeDeferredAcquisitionCostUSD])/NULLIF(edw_agg.[InternalCedeDeferredAcquisitionCostUSD],0)) [InternalCedeDeferredAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), ((ISNULL(ba.[InternalCedeDeferredAcquisitionCostUSD],0)-ISNULL(ba.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0))*at.d_c*edw.[DeferredAcquisitionCostCedingCommissionUSD])/NULLIF(edw_agg.[DeferredAcquisitionCostCedingCommissionUSD],0)) [DeferredAcquisitionCostCedingCommissionUSD],
				CONVERT(DECIMAL(18,4), ((ISNULL(ba.[InternalCedeCedingCommissionUSD],0) - (ISNULL(ba.[InternalCedeDeferredAcquisitionCostUSD],0)-ISNULL(ba.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0)))*at.d_c*edw.[IncurredAcquisitionCostCedingCommissionUSD])/NULLIF(edw_agg.[IncurredAcquisitionCostCedingCommissionUSD],0)) [IncurredAcquisitionCostCedingCommissionUSD],
				CONVERT(DECIMAL(18,4), (ba.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD]*at.d_c*edw.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD])/NULLIF(edw_agg.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0)) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				CONVERT(DECIMAL(18,4), ((ISNULL([ICPCedingCommissionIncomeUSD],0) - ISNULL(ba.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0))*at.d_c*edw.[IncurredAcquisitionCostICPCedingCommissionIncomeUSD])/NULLIF(edw_agg.[IncurredAcquisitionCostICPCedingCommissionIncomeUSD],0)) [IncurredAcquisitionCostICPCedingCommissionIncomeUSD],
				CONVERT(DECIMAL(18,4), ((ba.[DeferredAcquisitionCostCurrentUSD]/xr.[ExchangeRate])*at.d_c*edw.[DeferredAcquisitionCostUSD])/NULLIF(edw_agg.[DeferredAcquisitionCostUSD],0)) [DeferredAcquisitionCostOrig]
		INTO	#tmpBulk
		FROM	stg.BulkAdjustment ba
		JOIN	
		(
			SELECT 'Reverse' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
			UNION ALL
			SELECT 'Reverse' AS AdjType, 1 AS PeriodShift, -1.0 AS d_c
			UNION ALL
			SELECT 'Static' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
		) at ON at.AdjType = ba.[Reversing Static]
		JOIN [amlg].[dimDate] accdt ON DATEADD(month, at.PeriodShift, CONVERT(DATETIME, [Period] + '/01')) = accdt.[Date] 
		JOIN
		(	
			SELECT		lc.[L01],
						lc.[L03],
						accdt.[YearCode],
						SUM([UnearnedGrossWrittenPremiumUSD]) [UnearnedGrossWrittenPremiumUSD],
						SUM([EarnedGrossWrittenPremiumUSD]) [EarnedGrossWrittenPremiumUSD],
						SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
						SUM([ExternalCedeEarnedGrossWrittenPremiumUSD]) [ExternalCedeEarnedGrossWrittenPremiumUSD],
						SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]) [InternalCedeUnearnedGrossWrittenPremiumUSD],
						SUM([InternalCedeEarnedGrossWrittenPremiumUSD]) [InternalCedeEarnedGrossWrittenPremiumUSD],
						SUM([DeferredAcquisitionCostUSD]) [DeferredAcquisitionCostUSD],
						SUM([IncurredAcquisitionCostUSD]) [IncurredAcquisitionCostUSD],
						SUM([ExternalCedeDeferredAcquisitionCostUSD]) [ExternalCedeDeferredAcquisitionCostUSD],
						SUM([ExternalCedeIncurredAcquisitionCostUSD]) [ExternalCedeIncurredAcquisitionCostUSD],
						SUM([InternalCedeDeferredAcquisitionCostUSD]) [InternalCedeDeferredAcquisitionCostUSD],
						SUM([DeferredAcquisitionCostCedingCommissionUSD]) [DeferredAcquisitionCostCedingCommissionUSD],
						SUM([IncurredAcquisitionCostCedingCommissionUSD]) [IncurredAcquisitionCostCedingCommissionUSD],
						SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD]) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
						SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD]) [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			FROM		[amlg].[fctEarnings] earn
			JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = earn.[LedgerCodeKey]
			JOIN		[amlg].[dimJurisdiction] jur ON lc.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN		[amlg].[dimDate] accdt ON accdt.[DateKey] = earn.[AccountingDateKey]
			JOIN		[amlg].[dimDataSource] ds ON ds.DataSourceKey = earn.DataSourceKey AND ds.[DataSourceName] = 'EDW'
			WHERE		earn.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			GROUP BY	lc.[L01],
						lc.[L03],
						accdt.[YearCode]			
			) edw_agg ON edw_agg.[L01] = ba.[L01]
					AND	 edw_agg.[L03] = ba.[L03]
					AND	 edw_agg.[YearCode] = accdt.[YearCode]
		JOIN
		(	
			SELECT		lc.[L01],
						lc.[L03],
						accdt.[YearCode],
						earn.[EdwDateKey],
						earn.[PolicyContractKey],
						earn.[YearKey],
						earn.[OriginalCurrencyKey],
						earn.[OrganisationKey],
						earn.[LedgerCodeKey],
						earn.[SolvencyClassKey],
						earn.[ParticipantKey],
						earn.[SolvencyLocationKey],
						earn.[SCRLocationKey],
						earn.[RiskCodeKey],
						SUM([UnearnedGrossWrittenPremiumUSD]) [UnearnedGrossWrittenPremiumUSD],
						SUM([EarnedGrossWrittenPremiumUSD]) [EarnedGrossWrittenPremiumUSD],
						SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
						SUM([ExternalCedeEarnedGrossWrittenPremiumUSD]) [ExternalCedeEarnedGrossWrittenPremiumUSD],
						SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]) [InternalCedeUnearnedGrossWrittenPremiumUSD],
						SUM([InternalCedeEarnedGrossWrittenPremiumUSD]) [InternalCedeEarnedGrossWrittenPremiumUSD],
						SUM([DeferredAcquisitionCostUSD]) [DeferredAcquisitionCostUSD],
						SUM([IncurredAcquisitionCostUSD]) [IncurredAcquisitionCostUSD],
						SUM([ExternalCedeDeferredAcquisitionCostUSD]) [ExternalCedeDeferredAcquisitionCostUSD],
						SUM([ExternalCedeIncurredAcquisitionCostUSD]) [ExternalCedeIncurredAcquisitionCostUSD],
						SUM([InternalCedeDeferredAcquisitionCostUSD]) [InternalCedeDeferredAcquisitionCostUSD],
						SUM([DeferredAcquisitionCostCedingCommissionUSD]) [DeferredAcquisitionCostCedingCommissionUSD],
						SUM([IncurredAcquisitionCostCedingCommissionUSD]) [IncurredAcquisitionCostCedingCommissionUSD],
						SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD]) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
						SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD]) [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			FROM		[amlg].[fctEarnings] earn
			JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = earn.[LedgerCodeKey]
			JOIN		[amlg].[dimJurisdiction] jur ON lc.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN		[amlg].[dimDate] accdt ON accdt.[DateKey] = earn.[AccountingDateKey]
			JOIN		[amlg].[dimDataSource] ds ON ds.DataSourceKey = earn.DataSourceKey AND ds.[DataSourceName] = 'EDW'
			WHERE		earn.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			GROUP BY	lc.[L01],
						lc.[L03],
						accdt.[YearCode],
						earn.[EdwDateKey],
						earn.[PolicyContractKey],
						earn.[YearKey],
						earn.[OriginalCurrencyKey],
						earn.[OrganisationKey],
						earn.[LedgerCodeKey],
						earn.[SolvencyClassKey],
						earn.[ParticipantKey],
						earn.[SolvencyLocationKey],
						earn.[SCRLocationKey],
						earn.[RiskCodeKey]
		) edw ON edw.[L01] = ba.[L01]
			AND	 edw.[L03] = ba.[L03]
			AND	 edw.[YearCode] = accdt.[YearCode]
		JOIN	[amlg].[dimDate] prd ON CONVERT(DATETIME, [Period] + '/01') = prd.[Date] 
		JOIN	[amlg].[fctExchangeRate] xr ON xr.CurrencyKey = edw.OriginalCurrencyKey
											AND xr.AccountingDateKey = prd.DateKey
		WHERE ba.[Jurisdiction] = @vchJurisdictionCode 
		AND accdt.[DateKey] BETWEEN @StartDateKey AND @EndDateKey


		IF @bitMaintainHistory = 1 
		BEGIN
			INSERT INTO #tmpBulk WITH (TABLOCK)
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
				[EarnedGrossWrittenPremiumOrig],
				[UnearnedGrossWrittenPremiumOrig],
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
				earn.[EdwDateKey],
				earn.[ParticipantKey],
				earn.[SolvencyLocationKey],
				earn.[SCRLocationKey],
				[earn].[RiskCodeKey],
				[EarnedGrossWrittenPremiumOrig]*-1,
				[UnearnedGrossWrittenPremiumOrig]*-1,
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
			[EarnedGrossWrittenPremiumOrig],
			[UnearnedGrossWrittenPremiumOrig],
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
			SUM([EarnedGrossWrittenPremiumOrig]) [EarnedGrossWrittenPremiumOrig],
			SUM([UnearnedGrossWrittenPremiumOrig]) [UnearnedGrossWrittenPremiumOrig],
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
		FROM  #tmpBulk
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
			[RiskCodeKey]
		HAVING SUM([EarnedGrossWrittenPremiumOrig]) != 0
			OR SUM([UnearnedGrossWrittenPremiumOrig]) != 0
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

		DROP TABLE #tmpBulk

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

