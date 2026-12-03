-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLloydsPart7Transfer


--EXEC [amlg].[spLloydsPart7Transfer] 'lloyds', 20210331
CREATE PROCEDURE [amlg].[spLloydsPart7Transfer]
	(
		@vchJurisdictionCode VARCHAR(255),
		@intDateKey INT
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLloydsPart7Transfer]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.fct*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2021-03-22	Max Hill			Apply Part 7 transfer splits to TP shifting MOP to Proportional RI and Solvency Location to Belgium (Brussels). 
	**										Use premium splits for fctUnderwriting, fctEarnings and fctIBNR. Claim splits for fctClaim. 
	**										Create a net zero movement using new Data Source group to provide trasdnaprency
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
		@vdt_data_datetime = GETDATE()

BEGIN TRY 
	--BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

	IF @vchJurisdictionCode = 'Lloyds'
	BEGIN

		DECLARE @dtProcessPeriod DATETIME = CONVERT(DATETIME, CONVERT(VARCHAR, @intDateKey), 112),
				@dtTransfer DATETIME = '2020-12-20'

		DECLARE @intLastQuarter INT = CONVERT(INT, CONVERT(VARCHAR(8), DATEADD(DAY, -1, DATEADD(Month, -3, DATEADD(DAY, 1, @dtProcessPeriod))), 112))

		INSERT INTO	[EDW_Staging].[lp7].[InitialLoad_PremiumSplits]
			(
				[CRR],
				[StartDate],
				[NotTransferringPremium],
				[TransferringPremium],
				[Split]
			)
		SELECT 
				[CRR],
				[StartDate] = @dtProcessPeriod,
				SUM([NotTransferringPremium]),
				SUM([TransferringPremium]),
				SUM([Split])
		FROM
		(
			SELECT  [CRR],
					[NotTransferringPremium] = CONVERT(DECIMAL(19,8), SUM(CASE WHEN [IsTransferring] = 1 AND [IsActive] = 1 THEN 0 ELSE [GPRTT-O] * RoeOC.[ExchangeRate] END) ) ,
					[TransferringPremium] = CONVERT(DECIMAL(19,8), SUM(CASE WHEN [IsTransferring] = 1 AND [IsActive] = 1 THEN [GPRTT-O] * RoeOC.[ExchangeRate] ELSE 0 END) ) ,
					[Split] = CONVERT(DECIMAL(19,8), SUM(CASE WHEN [IsTransferring] = 1 AND [IsActive] = 1 THEN [GPRTT-O] * RoeOC.[ExchangeRate] ELSE 0 END) / SUM([GPRTT-O] * RoeOC.[ExchangeRate]))
			FROM	[EDW_Staging].[lp7].[Premiums] prems
			LEFT JOIN [EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] RoeOC ON RoeOC.[ISOCode] COLLATE DATABASE_DEFAULT = prems.[POCCY] AND RoeOC.[ExchangeRateDate] = '*CURRENT'
			WHERE	[TD] <= @dtTransfer
			GROUP BY [CRR]
			HAVING SUM([GPRTT-O] * RoeOC.[ExchangeRate]) <> 0
			UNION ALL
			SELECT	[CRR],
					-[NotTransferringPremium],
					-[TransferringPremium],
					-[Split]
			FROM	[EDW_Staging].[lp7].[InitialLoad_PremiumSplits]
			WHERE NOT	([NotTransferringPremium] IS NULL AND [TransferringPremium] IS NULL) --We don't push premium info onto the decs - see following code block
		) delta
		GROUP BY [CRR]
		HAVING SUM([Split]) <> 0
			OR SUM([NotTransferringPremium]) <> 0
			OR SUM([TransferringPremium]) <> 0

		--pass master splits onto decs
		INSERT INTO	[EDW_Staging].[lp7].[InitialLoad_PremiumSplits]
			(
				[CRR],
				[StartDate],
				[Split]
			)
		SELECT 
				[CRR],
				[StartDate] = @dtProcessPeriod,
				SUM([Split])
		FROM (
			SELECT  DISTINCT
					llo.[PolicyNumber] + 'A' COLLATE DATABASE_DEFAULT [CRR],
					mastersplits.[Split]
			FROM	[EDW_Staging].[lp7].[InitialLoad_PremiumSplits] mastersplits
			JOIN	[EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_OPENBOX] llo ON LEFT(mastersplits.[CRR], 10) = llo.[master_policy] COLLATE DATABASE_DEFAULT
			WHERE NOT (mastersplits.[NotTransferringPremium] IS NULL AND mastersplits.[TransferringPremium] IS NULL) --We don't push premium info onto the decs
			AND NOT EXISTS
				(
					SELECT  *
					FROM	[EDW_Staging].[lp7].[InitialLoad_PremiumSplits] decsplits
					WHERE	LEFT(decsplits.[CRR], 10) = llo.[PolicyNumber] COLLATE DATABASE_DEFAULT
					AND NOT	(decsplits.[NotTransferringPremium] IS NULL AND decsplits.[TransferringPremium] IS NULL) --We don't push premium info onto the decs 
				)
			UNION ALL
			SELECT	[CRR],
					-[Split]
			FROM	[EDW_Staging].[lp7].[InitialLoad_PremiumSplits]
			WHERE 	([NotTransferringPremium] IS NULL AND [TransferringPremium] IS NULL) --We don't push premium info onto the decs
			) delta
		GROUP BY [CRR]
		HAVING SUM([Split]) <> 0

		INSERT INTO [EDW_Staging].[lp7].[InitialLoad_ClaimSplits]
		(
			[MCR], 
			[StartDate],
			[Split]
		)
		SELECT	[MCR], 
				[StartDate] = @dtProcessPeriod,
				SUM([Split])
		FROM (
			SELECT  [MCR], 
					[Split] = CONVERT(DECIMAL(19,8), SUM(CASE WHEN [IsTransferring] = 1 AND [IsActive] = 1 THEN (ISNULL([CIN-I-O], 0) + ISNULL([CIN-F-O],0)) * RoeOC.[ExchangeRate] ELSE 0 END) / SUM((ISNULL([CIN-I-O], 0) + ISNULL([CIN-F-O],0)) * RoeOC.[ExchangeRate]))
			FROM	[EDW_Staging].[lp7].[Claims] clms
			LEFT JOIN [EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] RoeOC ON RoeOC.[ISOCode] COLLATE DATABASE_DEFAULT = clms.[COCCY] AND RoeOC.[ExchangeRateDate] = '*CURRENT'
			--WHERE	[TD] <= @dtTransfer  claims may arise after the transfer date
			GROUP BY [MCR]
			HAVING SUM(ISNULL([CIN-I-O], 0) + ISNULL([CIN-F-O],0)) <> 0
			AND SUM(CASE WHEN [IsTransferring] = 1 AND [IsActive] = 1 THEN (ISNULL([CIN-I-O], 0) + ISNULL([CIN-F-O],0)) ELSE 0 END) <> 0
			UNION ALL
			SELECT  [MCR], 
					-[Split]
			FROM	[EDW_Staging].[lp7].[InitialLoad_ClaimSplits] splits
				) delta
		GROUP BY [MCR]
		HAVING SUM([Split]) <> 0

		DECLARE @lp7In INT, 
				@lp7Out INT, 
				@intAuditKey INT,
				@TodayDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), GETDATE(), 112)),
				@intBelgium INT

		SELECT	@intBelgium = [LocationKey] 
		FROM	[amlg].[dimLocation] loc
		WHERE	[Location] = 'Belgium'


		SELECT	@lp7In = MAX(CASE WHEN DataSourceName = 'Lloyds Part 7 Transfer - In' THEN DataSourceKey END),
				@lp7Out = MAX(CASE WHEN DataSourceName = 'Lloyds Part 7 Transfer - Out' THEN DataSourceKey END)
		FROM	amlg.dimDataSource


		TRUNCATE TABLE [tmpdb].[Underwriting]
		TRUNCATE TABLE [tmpdb].[Earnings]
		TRUNCATE TABLE [tmpdb].[IBNR]
		TRUNCATE TABLE [tmpdb].[Claim]

		-- 'get audit number'
		EXECUTE amlg.spGenerateAuditInfo @vchAuditType= 'Lloyds Part 7 Transfer', @intEtlLogId = 0, @intAuditKey=@intAuditKey OUTPUT, @vchProcName='Lloyds Part 7 Transfer'
		
		-- 'create contra'

		
		INSERT INTO [tmpdb].[Underwriting] WITH (TABLOCK)
			( 
				[InsertAuditKey],
				[DataSourceKey],
				[src_Code],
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
				[BrokerageOrig],
				[CommissionOrig],
				[TaxOrig],
				[MiscellaneousExpensesOrig],
				[AcquisitionCostOrig],
				[NetWrittenPremiumOrig],
				[ReinstatementPremiumOrig],
				[GrossWrittenPremiumUSD],
				[BrokerageUSD],
				[CommissionUSD],
				[TaxUSD],
				[MiscellaneousExpensesUSD],
				[AcquisitionCostUSD],
				[NetWrittenPremiumUSD],
				[ReinstatementPremiumUSD],
				[ExternalCedeGrossWrittenPremiumUSD],
				[InternalCedeGrossWrittenPremiumUSD],
				[ExternalCedeBrokerageUSD],
				[ExternalCedeCommissionUSD],
				[ExternalCedeTaxUSD],
				[ExternalCedeMiscellaneousExpensesUSD],
				[ExternalCedeAcquisitionCostUSD],
				[InternalCedeAcquisitionCostUSD],
				[ExternalCedeReinstatementPremiumUSD],
				[InternalCedeReinstatementPremiumUSD],
				[CedingCommissionUSD],
				[InternalCedeCedingCommissionUSD],
				[ICPCedingCommissionIncomeUSD],
				[LossAdjustmentExpensesOrig],
				[LossAdjustmentExpensesUSD],
				[CededLossAdjustmentExpensesOrig],
				[CededLossAdjustmentExpensesUSD],
				[TPAFeesUSD],
				[TPAFeesOrig],
				[InternalCedeTPAFeesUSD],
				[InternalCedeTPAFeesOrig]
			)
		SELECT		@intAuditKey,
					@lp7Out,
					fct.[src_Code],
					fct.[PolicyContractKey],
					fct.[YearKey],
					fct.[OriginalCurrencyKey],
					fct.[OrganisationKey],
					fct.[LedgerCodeKey],
					fct.[SolvencyClassKey],
					fct.[AccountingDateKey],
					[EdwDateKey] = @TodayDateKey,
					fct.[SettlementDueDateKey],
					fct.[ParticipantKey],
					fct.[SolvencyLocationKey],
					fct.[SCRLocationKey],
					fct.[RiskCodeKey],
					fct.[InternalCessionPercent],
					SUM([GrossWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([BrokerageOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([CommissionOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([TaxOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([MiscellaneousExpensesOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([AcquisitionCostOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([NetWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([ReinstatementPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([GrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([BrokerageUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([CommissionUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([TaxUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([MiscellaneousExpensesUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([AcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([NetWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([ReinstatementPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([ExternalCedeGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([InternalCedeGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([ExternalCedeBrokerageUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([ExternalCedeCommissionUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([ExternalCedeTaxUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([ExternalCedeMiscellaneousExpensesUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([ExternalCedeAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([InternalCedeAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([ExternalCedeReinstatementPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([InternalCedeReinstatementPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([CedingCommissionUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([InternalCedeCedingCommissionUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([ICPCedingCommissionIncomeUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([LossAdjustmentExpensesOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([LossAdjustmentExpensesUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([CededLossAdjustmentExpensesOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([CededLossAdjustmentExpensesUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([TPAFeesUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([TPAFeesOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([InternalCedeTPAFeesUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END),
					SUM([InternalCedeTPAFeesOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)
				FROM	(
							SELECT	[CRR],
									SUM([Split]) [Split]
							FROM	[EDW_Staging].[lp7].[InitialLoad_PremiumSplits] 
							GROUP BY [CRR]
						)	ps
				JOIN	[EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mpd ON ps.[CRR] = mpd.[SECT_TYPE] COLLATE DATABASE_DEFAULT
				JOIN	[amlg].[dimPolicyContract] pc ON mpd.[BE_ID] = pc.[src_Code] COLLATE DATABASE_DEFAULT
				JOIN	[amlg].[fctUnderwriting] fct ON fct.[PolicyContractKey] = pc.[PolicyContractKey] 
				WHERE	fct.[DataSourceKey] IN (1, @lp7Out) --include original and contra movememnt so subsequent execution should yield zero rows
				AND NOT ps.split = 0
				--AND		(ps.[StartDate] = @dtProcessPeriod OR fct.[AccountingDateKey] > @intLastQuarter)
				GROUP BY 
					fct.[src_Code],
					fct.[PolicyContractKey],
					fct.[YearKey],
					fct.[OriginalCurrencyKey],
					fct.[OrganisationKey],
					fct.[LedgerCodeKey],
					fct.[SolvencyClassKey],
					fct.[AccountingDateKey],
					fct.[SettlementDueDateKey],
					fct.[ParticipantKey],
					fct.[SolvencyLocationKey],
					fct.[SCRLocationKey],
					fct.[RiskCodeKey],
					fct.[InternalCessionPercent]
				HAVING ABS(ISNULL(SUM([GrossWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([BrokerageOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([CommissionOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([TaxOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([MiscellaneousExpensesOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([AcquisitionCostOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([NetWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([ReinstatementPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([GrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([BrokerageUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([CommissionUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([TaxUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([MiscellaneousExpensesUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([AcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([NetWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([ReinstatementPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([ExternalCedeGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([InternalCedeGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([ExternalCedeBrokerageUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([ExternalCedeCommissionUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([ExternalCedeTaxUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([ExternalCedeMiscellaneousExpensesUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([ExternalCedeAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([InternalCedeAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([ExternalCedeReinstatementPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([InternalCedeReinstatementPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([CedingCommissionUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([InternalCedeCedingCommissionUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([ICPCedingCommissionIncomeUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([LossAdjustmentExpensesOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([LossAdjustmentExpensesUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([CededLossAdjustmentExpensesOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([CededLossAdjustmentExpensesUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([TPAFeesUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
					OR ABS(ISNULL(SUM([TPAFeesOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			

		INSERT INTO [tmpdb].[Earnings] WITH (TABLOCK)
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
				[EarnedNetWrittenPremiumOrig],
				[UnearnedNetWrittenPremiumOrig],
				[ExternalCedeUnearnedGrossWrittenPremiumOrig],
				[InternalCedeUnearnedGrossWrittenPremiumOrig],
				[ExternalCedeDeferredAcquisitionCostOrig],
				[InternalCedeDeferredAcquisitionCostOrig],
				[DeferredAcquisitionCostCedingCommissionOrig],
				[DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				[EarnedGrossWrittenPremiumUSD],
				[UnearnedGrossWrittenPremiumUSD],
				[IncurredAcquisitionCostUSD],
				[DeferredAcquisitionCostUSD],
				[EarnedNetWrittenPremiumUSD],
				[UnearnedNetWrittenPremiumUSD],
				[ExternalCedeEarnedGrossWrittenPremiumUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumUSD],
				[InternalCedeEarnedGrossWrittenPremiumUSD],
				[InternalCedeUnearnedGrossWrittenPremiumUSD],
				[ExternalCedeIncurredAcquisitionCostUSD],
				[ExternalCedeDeferredAcquisitionCostUSD],
				[InternalCedeIncurredAcquisitionCostUSD],
				[InternalCedeDeferredAcquisitionCostUSD],
				[DeferredAcquisitionCostCedingCommissionUSD],
				[IncurredAcquisitionCostCedingCommissionUSD],
				[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				[IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			)
			SELECT 
				@intAuditKey [InsertAuditKey],
				@lp7Out,
				fct.[PolicyContractKey],
				fct.[YearKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				fct.[SolvencyClassKey],
				fct.[AccountingDateKey],
				@TodayDateKey,
				fct.[ParticipantKey],
				fct.[SolvencyLocationKey],
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent],
				SUM([EarnedGrossWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [EarnedGrossWrittenPremiumOrig],
				SUM([UnearnedGrossWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [UnearnedGrossWrittenPremiumOrig],
				SUM([IncurredAcquisitionCostOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [IncurredAcquisitionCostOrig],
				SUM([DeferredAcquisitionCostOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [DeferredAcquisitionCostOrig],
				SUM([EarnedNetWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [EarnedNetWrittenPremiumOrig],
				SUM([UnearnedNetWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [UnearnedNetWrittenPremiumOrig],
				SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [ExternalCedeUnearnedGrossWrittenPremiumOrig],
				SUM([InternalCedeUnearnedGrossWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [InternalCedeUnearnedGrossWrittenPremiumOrig],
				SUM([ExternalCedeDeferredAcquisitionCostOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [ExternalCedeDeferredAcquisitionCostOrig],
				SUM([InternalCedeDeferredAcquisitionCostOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [InternalCedeDeferredAcquisitionCostOrig],
				SUM([DeferredAcquisitionCostCedingCommissionOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [DeferredAcquisitionCostCedingCommissionOrig],
				SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				SUM([EarnedGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [EarnedGrossWrittenPremiumUSD],
				SUM([UnearnedGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [UnearnedGrossWrittenPremiumUSD],
				SUM([IncurredAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [IncurredAcquisitionCostUSD],
				SUM([DeferredAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [DeferredAcquisitionCostUSD],
				SUM([EarnedNetWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [EarnedNetWrittenPremiumUSD],
				SUM([UnearnedNetWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [UnearnedNetWrittenPremiumUSD],
				SUM([ExternalCedeEarnedGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [ExternalCedeEarnedGrossWrittenPremiumUSD],
				SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [ExternalCedeUnearnedGrossWrittenPremiumUSD],
				SUM([InternalCedeEarnedGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [InternalCedeEarnedGrossWrittenPremiumUSD],
				SUM([InternalCedeUnearnedGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [InternalCedeUnearnedGrossWrittenPremiumUSD],
				SUM([ExternalCedeIncurredAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [ExternalCedeIncurredAcquisitionCostUSD],
				SUM([ExternalCedeDeferredAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [ExternalCedeDeferredAcquisitionCostUSD],
				SUM([InternalCedeIncurredAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [InternalCedeIncurredAcquisitionCostUSD],
				SUM([InternalCedeDeferredAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [InternalCedeDeferredAcquisitionCostUSD],
				SUM([DeferredAcquisitionCostCedingCommissionUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [DeferredAcquisitionCostCedingCommissionUSD],
				SUM([IncurredAcquisitionCostCedingCommissionUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [IncurredAcquisitionCostCedingCommissionUSD],
				SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			FROM	(
							SELECT	[CRR],
									SUM([Split]) [Split]
							FROM	[EDW_Staging].[lp7].[InitialLoad_PremiumSplits] 
							GROUP BY [CRR]
						) ps
			JOIN	[EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mpd ON LEFT(ps.[CRR], LEN(ps.[CRR])-1) = mpd.[PLCY_NBR] COLLATE DATABASE_DEFAULT
			JOIN	[amlg].[dimPolicyContract] pc ON mpd.[BE_ID] = pc.[src_Code] COLLATE DATABASE_DEFAULT
			JOIN	[amlg].[fctEarnings] fct ON fct.[PolicyContractKey] = pc.[PolicyContractKey] 
			WHERE	fct.[DataSourceKey] IN (1, @lp7Out) --include original and contra movememnt so subsequent execution should yield zero rows
			AND NOT ps.split = 0
			--	AND		(ps.[StartDate] = @dtProcessPeriod OR fct.[AccountingDateKey] > @intLastQuarter)
			GROUP BY	fct.[PolicyContractKey],
						fct.[YearKey],
						fct.[OriginalCurrencyKey],
						fct.[OrganisationKey],
						fct.[LedgerCodeKey],
						fct.[SolvencyClassKey],
						fct.[AccountingDateKey],
						fct.[ParticipantKey],
						fct.[SolvencyLocationKey],
						fct.[SCRLocationKey],
						fct.[RiskCodeKey],
						fct.[InternalCessionPercent]
		HAVING ABS(SUM([EarnedGrossWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([UnearnedGrossWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([EarnedNetWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([UnearnedNetWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([InternalCedeUnearnedGrossWrittenPremiumOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([ExternalCedeDeferredAcquisitionCostOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([InternalCedeDeferredAcquisitionCostOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostCedingCommissionOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([EarnedGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([UnearnedGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([EarnedNetWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([UnearnedNetWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([ExternalCedeEarnedGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([InternalCedeEarnedGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([InternalCedeUnearnedGrossWrittenPremiumUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([ExternalCedeIncurredAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([ExternalCedeDeferredAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([InternalCedeIncurredAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([InternalCedeDeferredAcquisitionCostUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostCedingCommissionUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostCedingCommissionUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END)) >= 0.01

		INSERT INTO [tmpdb].[IBNR] WITH (TABLOCK)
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
				[riskCodeKey],
				[InternalCessionPercent],
				[GrossIBNROrig],
				[ExternalCedeIBNROrig],
				[InternalCedeIBNROrig],
				[ULAEReserveOrig],
				[InternalCedeULAEReserveOrig],
				[GrossIBNRMajorLossUSD],
				[GrossIBNRExcMajorLossUSD],
				[GrossIBNRUSD],
				[ExternalCedeIBNRMajorLossUSD],
				[ExternalCedeIBNRExcMajorLossUSD],
				[ExternalCedeIBNRUSD],
				[InternalCedeIBNRMajorLossUSD],
				[InternalCedeIBNRExcMajorLossUSD],
				[InternalCedeIBNRUSD],
				[ULAEReserveUSD],
				[InternalCedeULAEReserveUSD]
			)
			SELECT 
				[InsertAuditKey] = @intAuditKey,
				[DataSourceKey] = @lp7Out,
				fct.[PolicyContractKey],
				fct.[YearKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				fct.[SolvencyClassKey],
				fct.[AccountingDateKey],
				@TodayDateKey,
				fct.[ParticipantKey],
				fct.[SolvencyLocationKey],
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent],
				SUM([GrossIBNROrig]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [GrossIBNROrig],
				SUM([ExternalCedeIBNROrig]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [ExternalCedeIBNROrig],
				SUM([InternalCedeIBNROrig]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [InternalCedeIBNROrig],
				SUM([ULAEReserveOrig]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [ULAEReserveOrig],
				SUM([InternalCedeULAEReserveOrig]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [InternalCedeULAEReserveOrig],
				SUM([GrossIBNRMajorLossUSD]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [GrossIBNRMajorLossUSD],
				SUM([GrossIBNRExcMajorLossUSD]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [GrossIBNRExcMajorLossUSD],
				SUM([GrossIBNRUSD]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [GrossIBNRUSD],
				SUM([ExternalCedeIBNRMajorLossUSD]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [ExternalCedeIBNRMajorLossUSD],
				SUM([ExternalCedeIBNRExcMajorLossUSD]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [ExternalCedeIBNRExcMajorLossUSD],
				SUM([ExternalCedeIBNRUSD]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [ExternalCedeIBNRUSD],
				SUM([InternalCedeIBNRMajorLossUSD]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [InternalCedeIBNRMajorLossUSD],
				SUM([InternalCedeIBNRExcMajorLossUSD]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [InternalCedeIBNRExcMajorLossUSD],
				SUM([InternalCedeIBNRUSD]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [InternalCedeIBNRUSD],
				SUM([ULAEReserveUSD]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [ULAEReserveUSD],
				SUM([InternalCedeULAEReserveUSD]* -CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END) AS [InternalCedeULAEReserveUSD]
			FROM	(
							SELECT	[CRR],
									SUM([Split]) [Split]
							FROM	[EDW_Staging].[lp7].[InitialLoad_PremiumSplits] 
							GROUP BY [CRR]
						) ps
			JOIN	[EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mpd ON LEFT(ps.[CRR], LEN(ps.[CRR])-1) = mpd.[PLCY_NBR] COLLATE DATABASE_DEFAULT
			JOIN	[amlg].[dimPolicyContract] pc ON mpd.[BE_ID] = pc.[src_Code] COLLATE DATABASE_DEFAULT
			JOIN	[amlg].[fctIBNR] fct ON fct.[PolicyContractKey] = pc.[PolicyContractKey] 
			WHERE	fct.[DataSourceKey] IN (1, @lp7Out) --include original and contra movememnt so subsequent execution should yield zero rows
			AND NOT ps.split = 0
			--	AND		(ps.[StartDate] = @dtProcessPeriod OR fct.[AccountingDateKey] > @intLastQuarter)
			GROUP BY 
					fct.[PolicyContractKey],
					fct.[YearKey],
					fct.[OriginalCurrencyKey],
					fct.[OrganisationKey],
					fct.[LedgerCodeKey],
					fct.[SolvencyClassKey],
					fct.[AccountingDateKey],
					fct.[ParticipantKey],
					fct.[SolvencyLocationKey],
					fct.[SCRLocationKey],
					fct.[RiskCodeKey],
					fct.[InternalCessionPercent]
			HAVING	ABS(ISNULL(SUM([GrossIBNROrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([ExternalCedeIBNROrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([InternalCedeIBNROrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([ULAEReserveOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([InternalCedeULAEReserveOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([GrossIBNRMajorLossUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([GrossIBNRExcMajorLossUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([GrossIBNRUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([ExternalCedeIBNRMajorLossUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([ExternalCedeIBNRExcMajorLossUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([ExternalCedeIBNRUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([InternalCedeIBNRMajorLossUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([InternalCedeIBNRExcMajorLossUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([InternalCedeIBNRUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([ULAEReserveUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01
			OR		ABS(ISNULL(SUM([InternalCedeULAEReserveUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN ps.split ELSE 1 END), 0) ) >= 0.01			
	
		INSERT INTO [tmpdb].[Claim]
				   ([InsertDatetime]
				   ,[InsertAuditKey]
				   ,[DataSourceKey]
				   ,[src_Code]
				   ,[PolicyContractKey]
				   ,[YearKey]
				   ,[ClaimDetailKey]
				   ,[OriginalCurrencyKey]
				   ,[OrganisationKey]
				   ,[LedgerCodeKey]
				   ,[SolvencyClassKey]
				   ,[AccountingDateKey]
				   ,[EdwDateKey]
				   ,[ParticipantKey]
				   ,[SolvencyLocationKey]
				   ,[SCRLocationKey]
				   ,[RiskCodeKey]
				   ,[InternalCessionPercent]
				   ,[ClaimsPaidOrig]
				   ,[ClaimsPaidExcLAEOrig]
				   ,[LAEPaidOrig]
				   ,[ExternalCedeClaimsPaidOrig]
				   ,[ExternalCedeClaimsPaidExcLAEOrig]
				   ,[ExternalCedeLAEPaidOrig]
				   ,[ClaimsPaidUSD]
				   ,[ClaimsPaidExcLAEUSD]
				   ,[LAEPaidUSD]
				   ,[ExternalCedeClaimsPaidUSD]
				   ,[ExternalCedeClaimsPaidExcLAEUSD]
				   ,[ExternalCedeLAEPaidUSD]
				   ,[OutstandingClaimsOrig]
				   ,[OutstandingClaimsExcLAEOrig]
				   ,[OutstandingLAEOrig]
				   ,[ExternalCedeOutstandingClaimsOrig]
				   ,[ExternalCedeOutstandingClaimsExcLAEOrig]
				   ,[ExternalCedeOutstandingLAEOrig]
				   ,[OutstandingClaimsUSD]
				   ,[OutstandingClaimsExcLAEUSD]
				   ,[OutstandingLAEUSD]
				   ,[ExternalCedeOutstandingClaimsUSD]
				   ,[ExternalCedeOutstandingClaimsExcLAEUSD]
				   ,[ExternalCedeOutstandingLAEUSD]
				   ,[InternalCedeClaimsPaidOrig]
				   ,[InternalCedeClaimsPaidExcLAEOrig]
				   ,[InternalCedeLAEPaidOrig]
				   ,[InternalCedeClaimsPaidUSD]
				   ,[InternalCedeClaimsPaidExcLAEUSD]
				   ,[InternalCedeLAEPaidUSD]
				   ,[InternalCedeOutstandingClaimsOrig]
				   ,[InternalCedeOutstandingClaimsExcLAEOrig]
				   ,[InternalCedeOutstandingLAEOrig]
				   ,[InternalCedeOutstandingClaimsUSD]
				   ,[InternalCedeOutstandingClaimsExcLAEUSD]
				   ,[InternalCedeOutstandingLAEUSD])
		SELECT		GETDATE(),
					@intAuditKey,
					@lp7Out,
					fct.[src_Code],
					fct.[PolicyContractKey],
					fct.[YearKey],
					fct.[ClaimDetailKey],
					fct.[OriginalCurrencyKey],
					fct.[OrganisationKey],
					fct.[LedgerCodeKey],
					fct.[SolvencyClassKey],
					fct.[AccountingDateKey],
					[EdwDateKey] = @TodayDateKey,
					fct.[ParticipantKey],
					fct.[SolvencyLocationKey],
					fct.[SCRLocationKey],
					fct.[RiskCodeKey],
					fct.[InternalCessionPercent],
					SUM([ClaimsPaidOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ClaimsPaidOrig],
					SUM([ClaimsPaidExcLAEOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ClaimsPaidExcLAEOrig],
					SUM([LAEPaidOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [LAEPaidOrig],
					SUM([ExternalCedeClaimsPaidOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ExternalCedeClaimsPaidOrig],
					SUM([ExternalCedeClaimsPaidExcLAEOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ExternalCedeClaimsPaidExcLAEOrig],
					SUM([ExternalCedeLAEPaidOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ExternalCedeLAEPaidOrig],
					SUM([ClaimsPaidUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ClaimsPaidUSD],
					SUM([ClaimsPaidExcLAEUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ClaimsPaidExcLAEUSD],
					SUM([LAEPaidUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [LAEPaidUSD],
					SUM([ExternalCedeClaimsPaidUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ExternalCedeClaimsPaidUSD],
					SUM([ExternalCedeClaimsPaidExcLAEUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ExternalCedeClaimsPaidExcLAEUSD],
					SUM([ExternalCedeLAEPaidUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ExternalCedeLAEPaidUSD],
					SUM([OutstandingClaimsOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [OutstandingClaimsOrig],
					SUM([OutstandingClaimsExcLAEOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [OutstandingClaimsExcLAEOrig],
					SUM([OutstandingLAEOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [OutstandingLAEOrig],
					SUM([ExternalCedeOutstandingClaimsOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ExternalCedeOutstandingClaimsOrig],
					SUM([ExternalCedeOutstandingClaimsExcLAEOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ExternalCedeOutstandingClaimsExcLAEOrig],
					SUM([ExternalCedeOutstandingLAEOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ExternalCedeOutstandingLAEOrig],
					SUM([OutstandingClaimsUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [OutstandingClaimsUSD],
					SUM([OutstandingClaimsExcLAEUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [OutstandingClaimsExcLAEUSD],
					SUM([OutstandingLAEUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [OutstandingLAEUSD],
					SUM([ExternalCedeOutstandingClaimsUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ExternalCedeOutstandingClaimsUSD],
					SUM([ExternalCedeOutstandingClaimsExcLAEUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ExternalCedeOutstandingClaimsExcLAEUSD],
					SUM([ExternalCedeOutstandingLAEUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [ExternalCedeOutstandingLAEUSD],
					SUM([InternalCedeClaimsPaidOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [InternalCedeClaimsPaidOrig],
					SUM([InternalCedeClaimsPaidExcLAEOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [InternalCedeClaimsPaidExcLAEOrig],
					SUM([InternalCedeLAEPaidOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [InternalCedeLAEPaidOrig],
					SUM([InternalCedeClaimsPaidUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [InternalCedeClaimsPaidUSD],
					SUM([InternalCedeClaimsPaidExcLAEUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [InternalCedeClaimsPaidExcLAEUSD],
					SUM([InternalCedeLAEPaidUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [InternalCedeLAEPaidUSD],
					SUM([InternalCedeOutstandingClaimsOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [InternalCedeOutstandingClaimsOrig],
					SUM([InternalCedeOutstandingClaimsExcLAEOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [InternalCedeOutstandingClaimsExcLAEOrig],
					SUM([InternalCedeOutstandingLAEOrig]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [InternalCedeOutstandingLAEOrig],
					SUM([InternalCedeOutstandingClaimsUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [InternalCedeOutstandingClaimsUSD],
					SUM([InternalCedeOutstandingClaimsExcLAEUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [InternalCedeOutstandingClaimsExcLAEUSD],
					SUM([InternalCedeOutstandingLAEUSD]*-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END) [InternalCedeOutstandingLAEUSD]
				FROM	(
							SELECT	[MCR],
									SUM([Split]) [Split]
							FROM	[EDW_Staging].[lp7].[InitialLoad_ClaimSplits]
							GROUP BY [MCR]
						) cs
				--dimClaimDetail.ClaimCode has been fixed
				--JOIN	[EDW_PREPROD].[dbo].[MAP_CLM_EDW] clm ON cs.[MCR] = clm.[CLM_MSTR_REF] COLLATE DATABASE_DEFAULT
				--JOIN	[amlg].[dimClaimDetail] cd ON clm.[BE_ID] = cd.[src_Code] COLLATE DATABASE_DEFAULT
				JOIN	[amlg].[dimClaimDetail] cd ON cs.[MCR] = cd.[ClaimCode] 
				JOIN	[amlg].[fctClaim] fct ON fct.[ClaimDetailKey] = cd.[ClaimDetailKey] 
				WHERE	fct.[DataSourceKey] IN (1, @lp7Out) --include original and contra movememnt so subsequent execution should yield zero rows
				--AND		(cs.[StartDate] = @dtProcessPeriod OR fct.[AccountingDateKey] > @intLastQuarter)
				GROUP BY 
					fct.[src_Code],
					fct.[PolicyContractKey],
					fct.[YearKey],
					fct.[ClaimDetailKey],
					fct.[OriginalCurrencyKey],
					fct.[OrganisationKey],
					fct.[LedgerCodeKey],
					fct.[SolvencyClassKey],
					fct.[AccountingDateKey],
					fct.[ParticipantKey],
					fct.[SolvencyLocationKey],
					fct.[SCRLocationKey],
					fct.[RiskCodeKey],
					fct.[InternalCessionPercent]
				HAVING ABS(SUM([ClaimsPaidOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ClaimsPaidExcLAEOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([LAEPaidOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ExternalCedeClaimsPaidOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ExternalCedeClaimsPaidExcLAEOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ExternalCedeLAEPaidOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([InternalCedeClaimsPaidOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([InternalCedeClaimsPaidExcLAEOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([InternalCedeLAEPaidOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ClaimsPaidUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ClaimsPaidExcLAEUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([LAEPaidUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ExternalCedeClaimsPaidUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ExternalCedeClaimsPaidExcLAEUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ExternalCedeLAEPaidUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([InternalCedeClaimsPaidUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([InternalCedeClaimsPaidExcLAEUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([InternalCedeLAEPaidUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([OutstandingClaimsOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([OutstandingClaimsExcLAEOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([OutstandingLAEOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ExternalCedeOutstandingClaimsOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ExternalCedeOutstandingClaimsExcLAEOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ExternalCedeOutstandingLAEOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([InternalCedeOutstandingClaimsOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([InternalCedeOutstandingClaimsExcLAEOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([InternalCedeOutstandingLAEOrig] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([OutstandingClaimsUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([OutstandingClaimsExcLAEUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([OutstandingLAEUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ExternalCedeOutstandingClaimsUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ExternalCedeOutstandingClaimsExcLAEUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([ExternalCedeOutstandingLAEUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([InternalCedeOutstandingClaimsUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([InternalCedeOutstandingClaimsExcLAEUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
					OR ABS(SUM([InternalCedeOutstandingLAEUSD] *-CASE fct.[DataSourceKey] WHEN 1 THEN cs.split ELSE 1 END)) > 0.01
			
			
		UPDATE STATISTICS [tmpdb].[Underwriting]
		UPDATE STATISTICS [tmpdb].[Earnings]
		UPDATE STATISTICS [tmpdb].[IBNR]
		UPDATE STATISTICS [tmpdb].[Claim]



		--------------------CREATE SHIFT OUT OF LONDON AND INTO BRUSSELS----------------------------------
		
		INSERT INTO [amlg].[fctUnderwriting] WITH (TABLOCK)
			( 
				[InsertAuditKey],
				[DataSourceKey],
				[src_Code],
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
				[BrokerageOrig],
				[CommissionOrig],
				[TaxOrig],
				[MiscellaneousExpensesOrig],
				[AcquisitionCostOrig],
				[NetWrittenPremiumOrig],
				[ReinstatementPremiumOrig],
				[GrossWrittenPremiumUSD],
				[BrokerageUSD],
				[CommissionUSD],
				[TaxUSD],
				[MiscellaneousExpensesUSD],
				[AcquisitionCostUSD],
				[NetWrittenPremiumUSD],
				[ReinstatementPremiumUSD],
				[ExternalCedeGrossWrittenPremiumUSD],
				[InternalCedeGrossWrittenPremiumUSD],
				[ExternalCedeBrokerageUSD],
				[ExternalCedeCommissionUSD],
				[ExternalCedeTaxUSD],
				[ExternalCedeMiscellaneousExpensesUSD],
				[ExternalCedeAcquisitionCostUSD],
				[InternalCedeAcquisitionCostUSD],
				[ExternalCedeReinstatementPremiumUSD],
				[InternalCedeReinstatementPremiumUSD],
				[CedingCommissionUSD],
				[InternalCedeCedingCommissionUSD],
				[ICPCedingCommissionIncomeUSD],
				[LossAdjustmentExpensesOrig],
				[LossAdjustmentExpensesUSD],
				[CededLossAdjustmentExpensesOrig],
				[CededLossAdjustmentExpensesUSD],
				[TPAFeesUSD],
				[TPAFeesOrig],
				[InternalCedeTPAFeesUSD],
				[InternalCedeTPAFeesOrig]
			)
		SELECT		@intAuditKey,
					@lp7In,
					fct.[src_Code],
					fct.[PolicyContractKey],
					fct.[YearKey],
					fct.[OriginalCurrencyKey],
					fct.[OrganisationKey],
					fct.[LedgerCodeKey],
					sc.[SolvencyClassKey],
					fct.[AccountingDateKey],
					fct.[EdwDateKey],
					fct.[SettlementDueDateKey],
					fct.[ParticipantKey],
					[SolvencyLocationKey] = @intBelgium,
					fct.[SCRLocationKey],
					fct.[RiskCodeKey],
					fct.[InternalCessionPercent],
					SUM([GrossWrittenPremiumOrig]) *-1.0,
					SUM([BrokerageOrig]) *-1.0,
					SUM([CommissionOrig]) *-1.0,
					SUM([TaxOrig]) *-1.0,
					SUM([MiscellaneousExpensesOrig]) *-1.0,
					SUM([AcquisitionCostOrig]) *-1.0,
					SUM([NetWrittenPremiumOrig]) *-1.0,
					SUM([ReinstatementPremiumOrig]) *-1.0,
					SUM([GrossWrittenPremiumUSD]) *-1.0,
					SUM([BrokerageUSD]) *-1.0,
					SUM([CommissionUSD]) *-1.0,
					SUM([TaxUSD]) *-1.0,
					SUM([MiscellaneousExpensesUSD]) *-1.0,
					SUM([AcquisitionCostUSD]) *-1.0,
					SUM([NetWrittenPremiumUSD]) *-1.0,
					SUM([ReinstatementPremiumUSD]) *-1.0,
					SUM([ExternalCedeGrossWrittenPremiumUSD]) *-1.0,
					SUM([InternalCedeGrossWrittenPremiumUSD]) *-1.0,
					SUM([ExternalCedeBrokerageUSD]) *-1.0,
					SUM([ExternalCedeCommissionUSD]) *-1.0,
					SUM([ExternalCedeTaxUSD]) *-1.0,
					SUM([ExternalCedeMiscellaneousExpensesUSD]) *-1.0,
					SUM([ExternalCedeAcquisitionCostUSD]) *-1.0,
					SUM([InternalCedeAcquisitionCostUSD]) *-1.0,
					SUM([ExternalCedeReinstatementPremiumUSD]) *-1.0,
					SUM([InternalCedeReinstatementPremiumUSD]) *-1.0,
					SUM([CedingCommissionUSD]) *-1.0,
					SUM([InternalCedeCedingCommissionUSD]) *-1.0,
					SUM([ICPCedingCommissionIncomeUSD]) *-1.0,
					SUM([LossAdjustmentExpensesOrig]) *-1.0,
					SUM([LossAdjustmentExpensesUSD]) *-1.0,
					SUM([CededLossAdjustmentExpensesOrig])*-1.0,
					SUM([CededLossAdjustmentExpensesUSD])*-1.0,
					SUM([TPAFeesUSD])*-1.0,
					SUM([TPAFeesOrig])*-1.0,
					SUM([InternalCedeTPAFeesUSD])*-1.0,
					SUM([InternalCedeTPAFeesOrig])*-1.0
				FROM	[tmpdb].[Underwriting] fct
				JOIN	[amlg].[dimRiskCode] rcc ON rcc.[RiskCodeKey] = fct.[RiskCodeKey]
				JOIN	[MDS].[mdm].[Lloyds_Solvency_Class_Mapping] scm ON scm.[Lloyds Risk Code_Code] COLLATE DATABASE_DEFAULT = rcc.[RiskCode] AND scm.[Lloyds Method of Placement_Code] = 'Proportional RI'
				JOIN	[amlg].[dimSolvencyClass] sc ON scm.[Solvency Class_Code] COLLATE DATABASE_DEFAULT = sc.[src_Code] AND [sc].[IsCurrent] = 1
				GROUP BY 
					fct.[InsertDatetime],
					fct.[InsertAuditKey],
					fct.[DataSourceKey],
					fct.[src_Code],
					fct.[PolicyContractKey],
					fct.[YearKey],
					fct.[OriginalCurrencyKey],
					fct.[OrganisationKey],
					fct.[LedgerCodeKey],
					sc.[SolvencyClassKey],
					fct.[AccountingDateKey],
					fct.[EdwDateKey],
					fct.[SettlementDueDateKey],
					fct.[ParticipantKey],
					fct.[SCRLocationKey],
					fct.[RiskCodeKey],
					fct.[InternalCessionPercent]
				UNION ALL
				SELECT 
					[InsertAuditKey],
					[DataSourceKey],
					[src_Code],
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
					SUM([GrossWrittenPremiumOrig]) [GrossWrittenPremiumOrig],
					SUM([BrokerageOrig]) [BrokerageOrig],
					SUM([CommissionOrig]) [CommissionOrig],
					SUM([TaxOrig]) [TaxOrig],
					SUM([MiscellaneousExpensesOrig]) [MiscellaneousExpensesOrig],
					SUM([AcquisitionCostOrig]) [AcquisitionCostOrig],
					SUM([NetWrittenPremiumOrig]) [NetWrittenPremiumOrig],
					SUM([ReinstatementPremiumOrig]) [ReinstatementPremiumOrig],
					SUM([GrossWrittenPremiumUSD]) [GrossWrittenPremiumUSD],
					SUM([BrokerageUSD]) [BrokerageUSD],
					SUM([CommissionUSD]) [CommissionUSD],
					SUM([TaxUSD]) [TaxUSD],
					SUM([MiscellaneousExpensesUSD]) [MiscellaneousExpensesUSD],
					SUM([AcquisitionCostUSD]) [AcquisitionCostUSD],
					SUM([NetWrittenPremiumUSD]) [NetWrittenPremiumUSD],
					SUM([ReinstatementPremiumUSD]) [ReinstatementPremiumUSD],
					SUM([ExternalCedeGrossWrittenPremiumUSD]) [ExternalCedeGrossWrittenPremiumUSD],
					SUM([InternalCedeGrossWrittenPremiumUSD]) [InternalCedeGrossWrittenPremiumUSD],
					SUM([ExternalCedeBrokerageUSD]) [ExternalCedeBrokerageUSD],
					SUM([ExternalCedeCommissionUSD]) [ExternalCedeCommissionUSD],
					SUM([ExternalCedeTaxUSD]) [ExternalCedeTaxUSD],
					SUM([ExternalCedeMiscellaneousExpensesUSD]) [ExternalCedeMiscellaneousExpensesUSD],
					SUM([ExternalCedeAcquisitionCostUSD]) [ExternalCedeAcquisitionCostUSD],
					SUM([InternalCedeAcquisitionCostUSD]) [InternalCedeAcquisitionCostUSD],
					SUM([ExternalCedeReinstatementPremiumUSD]) [ExternalCedeReinstatementPremiumUSD],
					SUM([InternalCedeReinstatementPremiumUSD]) [InternalCedeReinstatementPremiumUSD],
					SUM([CedingCommissionUSD]) [CedingCommissionUSD],
					SUM([InternalCedeCedingCommissionUSD]) [InternalCedeCedingCommissionUSD],
					SUM([ICPCedingCommissionIncomeUSD]) [ICPCedingCommissionIncomeUSD],
					SUM([LossAdjustmentExpensesOrig]) [LossAdjustmentExpensesOrig],
					SUM([LossAdjustmentExpensesUSD]) [LossAdjustmentExpensesUSD],
					SUM([CededLossAdjustmentExpensesOrig]) [CededLossAdjustmentExpensesOrig],
					SUM([CededLossAdjustmentExpensesUSD]) [CededLossAdjustmentExpensesUSD],
					SUM([TPAFeesUSD]) [TPAFeesUSD],
					SUM([TPAFeesOrig]) [TPAFeesOrig],
					SUM([InternalCedeTPAFeesUSD]) [InternalCedeTPAFeesUSD],
					SUM([InternalCedeTPAFeesOrig]) [InternalCedeTPAFeesOrig]
				FROM [tmpdb].[Underwriting] fct
				GROUP BY 
					[InsertAuditKey],
					[DataSourceKey],
					[src_Code],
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
					[InternalCessionPercent]
				HAVING SUM([GrossWrittenPremiumOrig]) != 0
					OR SUM([BrokerageOrig]) != 0
					OR SUM([CommissionOrig]) != 0
					OR SUM([TaxOrig]) != 0
					OR SUM([MiscellaneousExpensesOrig]) != 0
					OR SUM([AcquisitionCostOrig]) != 0
					OR SUM([NetWrittenPremiumOrig]) != 0
					OR SUM([ReinstatementPremiumOrig]) != 0
					OR SUM([GrossWrittenPremiumUSD]) != 0
					OR SUM([BrokerageUSD]) != 0
					OR SUM([CommissionUSD]) != 0
					OR SUM([TaxUSD]) != 0
					OR SUM([MiscellaneousExpensesUSD]) != 0
					OR SUM([AcquisitionCostUSD]) != 0
					OR SUM([NetWrittenPremiumUSD]) != 0
					OR SUM([ReinstatementPremiumUSD]) != 0
					OR SUM([ExternalCedeGrossWrittenPremiumUSD]) != 0
					OR SUM([InternalCedeGrossWrittenPremiumUSD]) != 0
					OR SUM([ExternalCedeBrokerageUSD]) != 0
					OR SUM([ExternalCedeCommissionUSD]) != 0
					OR SUM([ExternalCedeTaxUSD]) != 0
					OR SUM([ExternalCedeMiscellaneousExpensesUSD]) != 0
					OR SUM([ExternalCedeAcquisitionCostUSD]) != 0
					OR SUM([InternalCedeAcquisitionCostUSD]) != 0
					OR SUM([ExternalCedeReinstatementPremiumUSD]) != 0
					OR SUM([InternalCedeReinstatementPremiumUSD]) != 0
					OR SUM([CedingCommissionUSD]) != 0
					OR SUM([InternalCedeCedingCommissionUSD]) != 0
					OR SUM([ICPCedingCommissionIncomeUSD]) != 0
					OR SUM([LossAdjustmentExpensesOrig]) != 0
					OR SUM([LossAdjustmentExpensesUSD]) != 0
					OR SUM([CededLossAdjustmentExpensesOrig]) != 0
					OR SUM([CededLossAdjustmentExpensesUSD]) != 0
					OR SUM([TPAFeesUSD]) != 0
					OR SUM([TPAFeesOrig]) != 0

		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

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
				[EarnedNetWrittenPremiumOrig],
				[UnearnedNetWrittenPremiumOrig],
				[ExternalCedeUnearnedGrossWrittenPremiumOrig],
				[InternalCedeUnearnedGrossWrittenPremiumOrig],
				[ExternalCedeDeferredAcquisitionCostOrig],
				[InternalCedeDeferredAcquisitionCostOrig],
				[DeferredAcquisitionCostCedingCommissionOrig],
				[DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				[EarnedGrossWrittenPremiumUSD],
				[UnearnedGrossWrittenPremiumUSD],
				[IncurredAcquisitionCostUSD],
				[DeferredAcquisitionCostUSD],
				[EarnedNetWrittenPremiumUSD],
				[UnearnedNetWrittenPremiumUSD],
				[ExternalCedeEarnedGrossWrittenPremiumUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumUSD],
				[InternalCedeEarnedGrossWrittenPremiumUSD],
				[InternalCedeUnearnedGrossWrittenPremiumUSD],
				[ExternalCedeIncurredAcquisitionCostUSD],
				[ExternalCedeDeferredAcquisitionCostUSD],
				[InternalCedeIncurredAcquisitionCostUSD],
				[InternalCedeDeferredAcquisitionCostUSD],
				[DeferredAcquisitionCostCedingCommissionUSD],
				[IncurredAcquisitionCostCedingCommissionUSD],
				[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				[IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			)
		SELECT 
			fct.[InsertAuditKey],
			[DataSourceKey] = @lp7In,
			fct.[PolicyContractKey],
			fct.[YearKey],
			fct.[OriginalCurrencyKey],
			fct.[OrganisationKey],
			fct.[LedgerCodeKey],
			sc.[SolvencyClassKey],
			fct.[AccountingDateKey],
			fct.[EdwDateKey],
			fct.[ParticipantKey],
			[SolvencyLocationKey] = @intBelgium,
			fct.[SCRLocationKey],
			fct.[RiskCodeKey],
			fct.[InternalCessionPercent],
			SUM([EarnedGrossWrittenPremiumOrig]*-1.0) [EarnedGrossWrittenPremiumOrig],
			SUM([UnearnedGrossWrittenPremiumOrig]*-1.0) [UnearnedGrossWrittenPremiumOrig],
			SUM([IncurredAcquisitionCostOrig]*-1.0) [IncurredAcquisitionCostOrig],
			SUM([DeferredAcquisitionCostOrig]*-1.0) [DeferredAcquisitionCostOrig],
			SUM([EarnedNetWrittenPremiumOrig]*-1.0) [EarnedNetWrittenPremiumOrig],
			SUM([UnearnedNetWrittenPremiumOrig]*-1.0) [UnearnedNetWrittenPremiumOrig],
			SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig]*-1.0) [ExternalCedeUnearnedGrossWrittenPremiumOrig],
			SUM([InternalCedeUnearnedGrossWrittenPremiumOrig]*-1.0) [InternalCedeUnearnedGrossWrittenPremiumOrig],
			SUM([ExternalCedeDeferredAcquisitionCostOrig]*-1.0) [ExternalCedeDeferredAcquisitionCostOrig],
			SUM([InternalCedeDeferredAcquisitionCostOrig]*-1.0) [InternalCedeDeferredAcquisitionCostOrig],
			SUM([DeferredAcquisitionCostCedingCommissionOrig]*-1.0) [DeferredAcquisitionCostCedingCommissionOrig],
			SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig]*-1.0) [DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
			SUM([EarnedGrossWrittenPremiumUSD]*-1.0) [EarnedGrossWrittenPremiumUSD],
			SUM([UnearnedGrossWrittenPremiumUSD]*-1.0) [UnearnedGrossWrittenPremiumUSD],
			SUM([IncurredAcquisitionCostUSD]*-1.0) [IncurredAcquisitionCostUSD],
			SUM([DeferredAcquisitionCostUSD]*-1.0) [DeferredAcquisitionCostUSD],
			SUM([EarnedNetWrittenPremiumUSD]*-1.0) [EarnedNetWrittenPremiumUSD],
			SUM([UnearnedNetWrittenPremiumUSD]*-1.0) [UnearnedNetWrittenPremiumUSD],
			SUM([ExternalCedeEarnedGrossWrittenPremiumUSD]*-1.0) [ExternalCedeEarnedGrossWrittenPremiumUSD],
			SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]*-1.0) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
			SUM([InternalCedeEarnedGrossWrittenPremiumUSD]*-1.0) [InternalCedeEarnedGrossWrittenPremiumUSD],
			SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]*-1.0) [InternalCedeUnearnedGrossWrittenPremiumUSD],
			SUM([ExternalCedeIncurredAcquisitionCostUSD]*-1.0) [ExternalCedeIncurredAcquisitionCostUSD],
			SUM([ExternalCedeDeferredAcquisitionCostUSD]*-1.0) [ExternalCedeDeferredAcquisitionCostUSD],
			SUM([InternalCedeIncurredAcquisitionCostUSD]*-1.0) [InternalCedeIncurredAcquisitionCostUSD],
			SUM([InternalCedeDeferredAcquisitionCostUSD]*-1.0) [InternalCedeDeferredAcquisitionCostUSD],
			SUM([DeferredAcquisitionCostCedingCommissionUSD]*-1.0) [DeferredAcquisitionCostCedingCommissionUSD],
			SUM([IncurredAcquisitionCostCedingCommissionUSD]*-1.0) [IncurredAcquisitionCostCedingCommissionUSD],
			SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD]*-1.0) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
			SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD]*-1.0) [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
		FROM	[tmpdb].[Earnings] fct
		JOIN	[amlg].[dimRiskCode] rcc ON rcc.[RiskCodeKey] = fct.[RiskCodeKey]
		JOIN	[MDS].[mdm].[Lloyds_Solvency_Class_Mapping] scm ON scm.[Lloyds Risk Code_Code] COLLATE DATABASE_DEFAULT = rcc.[RiskCode] AND scm.[Lloyds Method of Placement_Code] = 'Proportional RI'
		JOIN	[amlg].[dimSolvencyClass] sc ON scm.[Solvency Class_Code] COLLATE DATABASE_DEFAULT = sc.[src_Code] AND [sc].[IsCurrent] = 1
		GROUP BY 
			fct.[InsertAuditKey],
			fct.[PolicyContractKey],
			fct.[YearKey],
			fct.[OriginalCurrencyKey],
			fct.[OrganisationKey],
			fct.[LedgerCodeKey],
			sc.[SolvencyClassKey],
			fct.[AccountingDateKey],
			fct.[EdwDateKey],
			fct.[ParticipantKey],
			fct.[SCRLocationKey],
			fct.[RiskCodeKey],
			fct.[InternalCessionPercent]
		HAVING ABS(SUM([EarnedGrossWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([UnearnedGrossWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostOrig])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostOrig])) >= 0.01
			OR ABS(SUM([EarnedNetWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([UnearnedNetWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([InternalCedeUnearnedGrossWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([ExternalCedeDeferredAcquisitionCostOrig])) >= 0.01
			OR ABS(SUM([InternalCedeDeferredAcquisitionCostOrig])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostCedingCommissionOrig])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig])) >= 0.01
			OR ABS(SUM([EarnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([UnearnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([EarnedNetWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([UnearnedNetWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([ExternalCedeEarnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([InternalCedeEarnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([InternalCedeUnearnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([ExternalCedeIncurredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([ExternalCedeDeferredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([InternalCedeIncurredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([InternalCedeDeferredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostCedingCommissionUSD])) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostCedingCommissionUSD])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD])) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD])) >= 0.01
		UNION ALL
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
			SUM([EarnedNetWrittenPremiumOrig]) [EarnedNetWrittenPremiumOrig],
			SUM([UnearnedNetWrittenPremiumOrig]) [UnearnedNetWrittenPremiumOrig],
			SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig]) [ExternalCedeUnearnedGrossWrittenPremiumOrig],
			SUM([InternalCedeUnearnedGrossWrittenPremiumOrig]) [InternalCedeUnearnedGrossWrittenPremiumOrig],
			SUM([ExternalCedeDeferredAcquisitionCostOrig]) [ExternalCedeDeferredAcquisitionCostOrig],
			SUM([InternalCedeDeferredAcquisitionCostOrig]) [InternalCedeDeferredAcquisitionCostOrig],
			SUM([DeferredAcquisitionCostCedingCommissionOrig]) [DeferredAcquisitionCostCedingCommissionOrig],
			SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig]) [DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
			SUM([EarnedGrossWrittenPremiumUSD]) [EarnedGrossWrittenPremiumUSD],
			SUM([UnearnedGrossWrittenPremiumUSD]) [UnearnedGrossWrittenPremiumUSD],
			SUM([IncurredAcquisitionCostUSD]) [IncurredAcquisitionCostUSD],
			SUM([DeferredAcquisitionCostUSD]) [DeferredAcquisitionCostUSD],
			SUM([EarnedNetWrittenPremiumUSD]) [EarnedNetWrittenPremiumUSD],
			SUM([UnearnedNetWrittenPremiumUSD]) [UnearnedNetWrittenPremiumUSD],
			SUM([ExternalCedeEarnedGrossWrittenPremiumUSD]) [ExternalCedeEarnedGrossWrittenPremiumUSD],
			SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
			SUM([InternalCedeEarnedGrossWrittenPremiumUSD]) [InternalCedeEarnedGrossWrittenPremiumUSD],
			SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]) [InternalCedeUnearnedGrossWrittenPremiumUSD],
			SUM([ExternalCedeIncurredAcquisitionCostUSD]) [ExternalCedeIncurredAcquisitionCostUSD],
			SUM([ExternalCedeDeferredAcquisitionCostUSD]) [ExternalCedeDeferredAcquisitionCostUSD],
			SUM([InternalCedeIncurredAcquisitionCostUSD]) [InternalCedeIncurredAcquisitionCostUSD],
			SUM([InternalCedeDeferredAcquisitionCostUSD]) [InternalCedeDeferredAcquisitionCostUSD],
			SUM([DeferredAcquisitionCostCedingCommissionUSD]) [DeferredAcquisitionCostCedingCommissionUSD],
			SUM([IncurredAcquisitionCostCedingCommissionUSD]) [IncurredAcquisitionCostCedingCommissionUSD],
			SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD]) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
			SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD]) [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
		FROM [tmpdb].[Earnings]
		GROUP BY 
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
			[InternalCessionPercent]
		HAVING ABS(SUM([EarnedGrossWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([UnearnedGrossWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostOrig])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostOrig])) >= 0.01
			OR ABS(SUM([EarnedNetWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([UnearnedNetWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([InternalCedeUnearnedGrossWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([ExternalCedeDeferredAcquisitionCostOrig])) >= 0.01
			OR ABS(SUM([InternalCedeDeferredAcquisitionCostOrig])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostCedingCommissionOrig])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig])) >= 0.01
			OR ABS(SUM([EarnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([UnearnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([EarnedNetWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([UnearnedNetWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([ExternalCedeEarnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([InternalCedeEarnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([InternalCedeUnearnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([ExternalCedeIncurredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([ExternalCedeDeferredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([InternalCedeIncurredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([InternalCedeDeferredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostCedingCommissionUSD])) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostCedingCommissionUSD])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD])) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD])) >= 0.01

		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		INSERT INTO [amlg].[fctIBNR] WITH (TABLOCK)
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
				[GrossIBNROrig],
				[ExternalCedeIBNROrig],
				[InternalCedeIBNROrig],
				[ULAEReserveOrig],
				[InternalCedeULAEReserveOrig],
				[GrossIBNRMajorLossUSD],
				[GrossIBNRExcMajorLossUSD],
				[GrossIBNRUSD],
				[ExternalCedeIBNRMajorLossUSD],
				[ExternalCedeIBNRExcMajorLossUSD],
				[ExternalCedeIBNRUSD],
				[InternalCedeIBNRMajorLossUSD],
				[InternalCedeIBNRExcMajorLossUSD],
				[InternalCedeIBNRUSD],
				[ULAEReserveUSD],
				[InternalCedeULAEReserveUSD]
			)
		SELECT 
				fct.[InsertAuditKey],
				[DataSourceKey] = @lp7In,
				fct.[PolicyContractKey],
				fct.[YearKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				sc.[SolvencyClassKey],
				fct.[AccountingDateKey],
				fct.[EdwDateKey],
				fct.[ParticipantKey],
				[SolvencyLocationKey] = @intBelgium,
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent],
				SUM([GrossIBNROrig]* -1.0) [GrossIBNROrig],
				SUM([ExternalCedeIBNROrig]* -1.0) [ExternalCedeIBNROrig],
				SUM([InternalCedeIBNROrig]* -1.0) [InternalCedeIBNROrig],
				SUM([ULAEReserveOrig]* -1.0) [ULAEReserveOrig],
				SUM([InternalCedeULAEReserveOrig]* -1.0) [InternalCedeULAEReserveOrig],
				SUM([GrossIBNRMajorLossUSD]* -1.0) [GrossIBNRMajorLossUSD],
				SUM([GrossIBNRExcMajorLossUSD]* -1.0) [GrossIBNRExcMajorLossUSD],
				SUM([GrossIBNRUSD]* -1.0) [GrossIBNRUSD],
				SUM([ExternalCedeIBNRMajorLossUSD]* -1.0) [ExternalCedeIBNRMajorLossUSD],
				SUM([ExternalCedeIBNRExcMajorLossUSD]* -1.0) [ExternalCedeIBNRExcMajorLossUSD],
				SUM([ExternalCedeIBNRUSD]* -1.0) [ExternalCedeIBNRUSD],
				SUM([InternalCedeIBNRMajorLossUSD]* -1.0) [InternalCedeIBNRMajorLossUSD],
				SUM([InternalCedeIBNRExcMajorLossUSD]* -1.0) [InternalCedeIBNRExcMajorLossUSD],
				SUM([InternalCedeIBNRUSD]* -1.0) [InternalCedeIBNRUSD],
				SUM([ULAEReserveUSD]* -1.0) [ULAEReserveUSD],
				SUM([InternalCedeULAEReserveUSD]* -1.0) [InternalCedeULAEReserveUSD]
		FROM	[tmpdb].[IBNR] fct
		JOIN	[amlg].[dimRiskCode] rcc ON rcc.[RiskCodeKey] = fct.[RiskCodeKey]
		JOIN	[MDS].[mdm].[Lloyds_Solvency_Class_Mapping] scm ON scm.[Lloyds Risk Code_Code] COLLATE DATABASE_DEFAULT = rcc.[RiskCode] AND scm.[Lloyds Method of Placement_Code] = 'Proportional RI'
		JOIN	[amlg].[dimSolvencyClass] sc ON scm.[Solvency Class_Code] COLLATE DATABASE_DEFAULT = sc.[src_Code] AND [sc].[IsCurrent] = 1
		GROUP BY fct.[InsertAuditKey],
				fct.[PolicyContractKey],
				fct.[YearKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				sc.[SolvencyClassKey],
				fct.[AccountingDateKey],
				fct.[EdwDateKey],
				fct.[ParticipantKey],
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				[InternalCessionPercent]
		HAVING	ABS(SUM([GrossIBNROrig])) >=0.01
		OR		ABS(SUM([ExternalCedeIBNROrig])) >=0.01
		OR		ABS(SUM([InternalCedeIBNROrig])) >=0.01
		OR		ABS(SUM([ULAEReserveOrig])) >=0.01
		OR		ABS(SUM([InternalCedeULAEReserveOrig])) >=0.01
		OR		ABS(SUM([GrossIBNRMajorLossUSD])) >=0.01
		OR		ABS(SUM([GrossIBNRExcMajorLossUSD])) >=0.01
		OR		ABS(SUM([GrossIBNRUSD])) >=0.01
		OR		ABS(SUM([ExternalCedeIBNRMajorLossUSD])) >=0.01
		OR		ABS(SUM([ExternalCedeIBNRExcMajorLossUSD])) >=0.01
		OR		ABS(SUM([ExternalCedeIBNRUSD])) >=0.01
		OR		ABS(SUM([InternalCedeIBNRMajorLossUSD])) >=0.01
		OR		ABS(SUM([InternalCedeIBNRExcMajorLossUSD])) >=0.01
		OR		ABS(SUM([InternalCedeIBNRUSD])) >=0.01
		OR		ABS(SUM([ULAEReserveUSD])) >=0.01
		OR		ABS(SUM([InternalCedeULAEReserveUSD])) >=0.01
		UNION ALL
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
				SUM([GrossIBNROrig]) [GrossIBNROrig],
				SUM([ExternalCedeIBNROrig]) [ExternalCedeIBNROrig],
				SUM([InternalCedeIBNROrig]) [InternalCedeIBNROrig],
				SUM([ULAEReserveOrig]) [ULAEReserveOrig],
				SUM([InternalCedeULAEReserveOrig]) [InternalCedeULAEReserveOrig],
				SUM([GrossIBNRMajorLossUSD]) [GrossIBNRMajorLossUSD],
				SUM([GrossIBNRExcMajorLossUSD]) [GrossIBNRExcMajorLossUSD],
				SUM([GrossIBNRUSD]) [GrossIBNRUSD],
				SUM([ExternalCedeIBNRMajorLossUSD]) [ExternalCedeIBNRMajorLossUSD],
				SUM([ExternalCedeIBNRExcMajorLossUSD]) [ExternalCedeIBNRExcMajorLossUSD],
				SUM([ExternalCedeIBNRUSD]) [ExternalCedeIBNRUSD],
				SUM([InternalCedeIBNRMajorLossUSD]) [InternalCedeIBNRMajorLossUSD],
				SUM([InternalCedeIBNRExcMajorLossUSD]) [InternalCedeIBNRExcMajorLossUSD],
				SUM([InternalCedeIBNRUSD]) [InternalCedeIBNRUSD],
				SUM([ULAEReserveUSD]) [ULAEReserveUSD],
				SUM([InternalCedeULAEReserveUSD]) [InternalCedeULAEReserveUSD]
		FROM [tmpdb].[IBNR]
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
		HAVING	ABS(SUM([GrossIBNROrig])) >=0.01
		OR		ABS(SUM([ExternalCedeIBNROrig])) >=0.01
		OR		ABS(SUM([InternalCedeIBNROrig])) >=0.01
		OR		ABS(SUM([ULAEReserveOrig])) >=0.01
		OR		ABS(SUM([InternalCedeULAEReserveOrig])) >=0.01
		OR		ABS(SUM([GrossIBNRMajorLossUSD])) >=0.01
		OR		ABS(SUM([GrossIBNRExcMajorLossUSD])) >=0.01
		OR		ABS(SUM([GrossIBNRUSD])) >=0.01
		OR		ABS(SUM([ExternalCedeIBNRMajorLossUSD])) >=0.01
		OR		ABS(SUM([ExternalCedeIBNRExcMajorLossUSD])) >=0.01
		OR		ABS(SUM([ExternalCedeIBNRUSD])) >=0.01
		OR		ABS(SUM([InternalCedeIBNRMajorLossUSD])) >=0.01
		OR		ABS(SUM([InternalCedeIBNRExcMajorLossUSD])) >=0.01
		OR		ABS(SUM([InternalCedeIBNRUSD])) >=0.01
		OR		ABS(SUM([ULAEReserveUSD])) >=0.01
		OR		ABS(SUM([InternalCedeULAEReserveUSD])) >=0.01
			
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
		

		INSERT INTO [amlg].[fctClaim]
				(
				[InsertAuditKey]
				,[DataSourceKey]
				,[src_Code]
				,[PolicyContractKey]
				,[YearKey]
				,[ClaimDetailKey]
				,[OriginalCurrencyKey]
				,[OrganisationKey]
				,[LedgerCodeKey]
				,[SolvencyClassKey]
				,[AccountingDateKey]
				,[EdwDateKey]
				,[ParticipantKey]
				,[SolvencyLocationKey]
				,[SCRLocationKey]
				,[RiskCodeKey]
				,[InternalCessionPercent]
				,[ClaimsPaidOrig]
				,[ClaimsPaidExcLAEOrig]
				,[LAEPaidOrig]
				,[ExternalCedeClaimsPaidOrig]
				,[ExternalCedeClaimsPaidExcLAEOrig]
				,[ExternalCedeLAEPaidOrig]
				,[ClaimsPaidUSD]
				,[ClaimsPaidExcLAEUSD]
				,[LAEPaidUSD]
				,[ExternalCedeClaimsPaidUSD]
				,[ExternalCedeClaimsPaidExcLAEUSD]
				,[ExternalCedeLAEPaidUSD]
				,[OutstandingClaimsOrig]
				,[OutstandingClaimsExcLAEOrig]
				,[OutstandingLAEOrig]
				,[ExternalCedeOutstandingClaimsOrig]
				,[ExternalCedeOutstandingClaimsExcLAEOrig]
				,[ExternalCedeOutstandingLAEOrig]
				,[OutstandingClaimsUSD]
				,[OutstandingClaimsExcLAEUSD]
				,[OutstandingLAEUSD]
				,[ExternalCedeOutstandingClaimsUSD]
				,[ExternalCedeOutstandingClaimsExcLAEUSD]
				,[ExternalCedeOutstandingLAEUSD]
				,[InternalCedeClaimsPaidOrig]
				,[InternalCedeClaimsPaidExcLAEOrig]
				,[InternalCedeLAEPaidOrig]
				,[InternalCedeClaimsPaidUSD]
				,[InternalCedeClaimsPaidExcLAEUSD]
				,[InternalCedeLAEPaidUSD]
				,[InternalCedeOutstandingClaimsOrig]
				,[InternalCedeOutstandingClaimsExcLAEOrig]
				,[InternalCedeOutstandingLAEOrig]
				,[InternalCedeOutstandingClaimsUSD]
				,[InternalCedeOutstandingClaimsExcLAEUSD]
				,[InternalCedeOutstandingLAEUSD]
			)
		SELECT		
				fct.[InsertAuditKey],
				@lp7In,
				fct.[src_Code],
				fct.[PolicyContractKey],
				fct.[YearKey],
				fct.[ClaimDetailKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				sc.[SolvencyClassKey],
				fct.[AccountingDateKey],
				fct.[EdwDateKey],
				fct.[ParticipantKey],
				[SolvencyLocationKey] = @intBelgium,
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent],
				SUM([ClaimsPaidOrig]*-1.0) [ClaimsPaidOrig],
				SUM([ClaimsPaidExcLAEOrig]*-1.0) [ClaimsPaidExcLAEOrig],
				SUM([LAEPaidOrig]*-1.0) [LAEPaidOrig],
				SUM([ExternalCedeClaimsPaidOrig]*-1.0) [ExternalCedeClaimsPaidOrig],
				SUM([ExternalCedeClaimsPaidExcLAEOrig]*-1.0) [ExternalCedeClaimsPaidExcLAEOrig],
				SUM([ExternalCedeLAEPaidOrig]*-1.0) [ExternalCedeLAEPaidOrig],
				SUM([ClaimsPaidUSD]*-1.0) [ClaimsPaidUSD],
				SUM([ClaimsPaidExcLAEUSD]*-1.0) [ClaimsPaidExcLAEUSD],
				SUM([LAEPaidUSD]*-1.0) [LAEPaidUSD],
				SUM([ExternalCedeClaimsPaidUSD]*-1.0) [ExternalCedeClaimsPaidUSD],
				SUM([ExternalCedeClaimsPaidExcLAEUSD]*-1.0) [ExternalCedeClaimsPaidExcLAEUSD],
				SUM([ExternalCedeLAEPaidUSD]*-1.0) [ExternalCedeLAEPaidUSD],
				SUM([OutstandingClaimsOrig]*-1.0) [OutstandingClaimsOrig],
				SUM([OutstandingClaimsExcLAEOrig]*-1.0) [OutstandingClaimsExcLAEOrig],
				SUM([OutstandingLAEOrig]*-1.0) [OutstandingLAEOrig],
				SUM([ExternalCedeOutstandingClaimsOrig]*-1.0) [ExternalCedeOutstandingClaimsOrig],
				SUM([ExternalCedeOutstandingClaimsExcLAEOrig]*-1.0) [ExternalCedeOutstandingClaimsExcLAEOrig],
				SUM([ExternalCedeOutstandingLAEOrig]*-1.0) [ExternalCedeOutstandingLAEOrig],
				SUM([OutstandingClaimsUSD]*-1.0) [OutstandingClaimsUSD],
				SUM([OutstandingClaimsExcLAEUSD]*-1.0) [OutstandingClaimsExcLAEUSD],
				SUM([OutstandingLAEUSD]*-1.0) [OutstandingLAEUSD],
				SUM([ExternalCedeOutstandingClaimsUSD]*-1.0) [ExternalCedeOutstandingClaimsUSD],
				SUM([ExternalCedeOutstandingClaimsExcLAEUSD]*-1.0) [ExternalCedeOutstandingClaimsExcLAEUSD],
				SUM([ExternalCedeOutstandingLAEUSD]*-1.0) [ExternalCedeOutstandingLAEUSD],
				SUM([InternalCedeClaimsPaidOrig]*-1.0) [InternalCedeClaimsPaidOrig],
				SUM([InternalCedeClaimsPaidExcLAEOrig]*-1.0) [InternalCedeClaimsPaidExcLAEOrig],
				SUM([InternalCedeLAEPaidOrig]*-1.0) [InternalCedeLAEPaidOrig],
				SUM([InternalCedeClaimsPaidUSD]*-1.0) [InternalCedeClaimsPaidUSD],
				SUM([InternalCedeClaimsPaidExcLAEUSD]*-1.0) [InternalCedeClaimsPaidExcLAEUSD],
				SUM([InternalCedeLAEPaidUSD]*-1.0) [InternalCedeLAEPaidUSD],
				SUM([InternalCedeOutstandingClaimsOrig]*-1.0) [InternalCedeOutstandingClaimsOrig],
				SUM([InternalCedeOutstandingClaimsExcLAEOrig]*-1.0) [InternalCedeOutstandingClaimsExcLAEOrig],
				SUM([InternalCedeOutstandingLAEOrig]*-1.0) [InternalCedeOutstandingLAEOrig],
				SUM([InternalCedeOutstandingClaimsUSD]*-1.0) [InternalCedeOutstandingClaimsUSD],
				SUM([InternalCedeOutstandingClaimsExcLAEUSD]*-1.0) [InternalCedeOutstandingClaimsExcLAEUSD],
				SUM([InternalCedeOutstandingLAEUSD]*-1.0) [InternalCedeOutstandingLAEUSD]
			FROM	[tmpdb].[Claim] fct
			JOIN	[amlg].[dimRiskCode] rcc ON rcc.[RiskCodeKey] = fct.[RiskCodeKey]
			JOIN	[MDS].[mdm].[Lloyds_Solvency_Class_Mapping] scm ON scm.[Lloyds Risk Code_Code] COLLATE DATABASE_DEFAULT = rcc.[RiskCode] AND scm.[Lloyds Method of Placement_Code] = 'Proportional RI'
			JOIN	[amlg].[dimSolvencyClass] sc ON scm.[Solvency Class_Code] COLLATE DATABASE_DEFAULT = sc.[src_Code] AND [sc].[IsCurrent] = 1
			GROUP BY 
				fct.[InsertDatetime],
				fct.[InsertAuditKey],
				fct.[DataSourceKey],
				fct.[src_Code],
				fct.[PolicyContractKey],
				fct.[YearKey],
				fct.[ClaimDetailKey],
				fct.[OriginalCurrencyKey],
				fct.[OrganisationKey],
				fct.[LedgerCodeKey],
				sc.[SolvencyClassKey],
				fct.[AccountingDateKey],
				fct.[EdwDateKey],
				fct.[ParticipantKey],
				fct.[SCRLocationKey],
				fct.[RiskCodeKey],
				fct.[InternalCessionPercent]
			HAVING ABS(SUM([ClaimsPaidOrig])) >= 0.01
				OR ABS(SUM([ClaimsPaidExcLAEOrig])) >= 0.01
				OR ABS(SUM([LAEPaidOrig])) >= 0.01
				OR ABS(SUM([ExternalCedeClaimsPaidOrig])) >= 0.01
				OR ABS(SUM([ExternalCedeClaimsPaidExcLAEOrig])) >= 0.01
				OR ABS(SUM([ExternalCedeLAEPaidOrig])) >= 0.01
				OR ABS(SUM([ClaimsPaidUSD])) >= 0.01
				OR ABS(SUM([ClaimsPaidExcLAEUSD])) >= 0.01
				OR ABS(SUM([LAEPaidUSD])) >= 0.01
				OR ABS(SUM([ExternalCedeClaimsPaidUSD])) >= 0.01
				OR ABS(SUM([ExternalCedeClaimsPaidExcLAEUSD])) >= 0.01
				OR ABS(SUM([ExternalCedeLAEPaidUSD])) >= 0.01
				OR ABS(SUM([OutstandingClaimsOrig])) >= 0.01
				OR ABS(SUM([OutstandingClaimsExcLAEOrig])) >= 0.01
				OR ABS(SUM([OutstandingLAEOrig])) >= 0.01
				OR ABS(SUM([ExternalCedeOutstandingClaimsOrig])) >= 0.01
				OR ABS(SUM([ExternalCedeOutstandingClaimsExcLAEOrig])) >= 0.01
				OR ABS(SUM([ExternalCedeOutstandingLAEOrig])) >= 0.01
				OR ABS(SUM([OutstandingClaimsUSD])) >= 0.01
				OR ABS(SUM([OutstandingClaimsExcLAEUSD])) >= 0.01
				OR ABS(SUM([OutstandingLAEUSD])) >= 0.01
				OR ABS(SUM([ExternalCedeOutstandingClaimsUSD])) >= 0.01
				OR ABS(SUM([ExternalCedeOutstandingClaimsExcLAEUSD])) >= 0.01
				OR ABS(SUM([ExternalCedeOutstandingLAEUSD])) >= 0.01
				OR ABS(SUM([InternalCedeClaimsPaidOrig])) >= 0.01
				OR ABS(SUM([InternalCedeClaimsPaidExcLAEOrig])) >= 0.01
				OR ABS(SUM([InternalCedeLAEPaidOrig])) >= 0.01
				OR ABS(SUM([InternalCedeClaimsPaidUSD])) >= 0.01
				OR ABS(SUM([InternalCedeClaimsPaidExcLAEUSD])) >= 0.01
				OR ABS(SUM([InternalCedeLAEPaidUSD])) >= 0.01
				OR ABS(SUM([InternalCedeOutstandingClaimsOrig])) >= 0.01
				OR ABS(SUM([InternalCedeOutstandingClaimsExcLAEOrig])) >= 0.01
				OR ABS(SUM([InternalCedeOutstandingLAEOrig])) >= 0.01
				OR ABS(SUM([InternalCedeOutstandingClaimsUSD])) >= 0.01
				OR ABS(SUM([InternalCedeOutstandingClaimsExcLAEUSD])) >= 0.01
				OR ABS(SUM([InternalCedeOutstandingLAEUSD])) >= 0.01
			UNION ALL		
			SELECT		
				[InsertAuditKey],
				[DataSourceKey],
				[src_Code],
				[PolicyContractKey],
				[YearKey],
				[ClaimDetailKey],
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
				SUM([ClaimsPaidOrig]) [ClaimsPaidOrig],
				SUM([ClaimsPaidExcLAEOrig]) [ClaimsPaidExcLAEOrig],
				SUM([LAEPaidOrig]) [LAEPaidOrig],
				SUM([ExternalCedeClaimsPaidOrig]) [ExternalCedeClaimsPaidOrig],
				SUM([ExternalCedeClaimsPaidExcLAEOrig]) [ExternalCedeClaimsPaidExcLAEOrig],
				SUM([ExternalCedeLAEPaidOrig]) [ExternalCedeLAEPaidOrig],
				SUM([ClaimsPaidUSD]) [ClaimsPaidUSD],
				SUM([ClaimsPaidExcLAEUSD]) [ClaimsPaidExcLAEUSD],
				SUM([LAEPaidUSD]) [LAEPaidUSD],
				SUM([ExternalCedeClaimsPaidUSD]) [ExternalCedeClaimsPaidUSD],
				SUM([ExternalCedeClaimsPaidExcLAEUSD]) [ExternalCedeClaimsPaidExcLAEUSD],
				SUM([ExternalCedeLAEPaidUSD]) [ExternalCedeLAEPaidUSD],
				SUM([OutstandingClaimsOrig]) [OutstandingClaimsOrig],
				SUM([OutstandingClaimsExcLAEOrig]) [OutstandingClaimsExcLAEOrig],
				SUM([OutstandingLAEOrig]) [OutstandingLAEOrig],
				SUM([ExternalCedeOutstandingClaimsOrig]) [ExternalCedeOutstandingClaimsOrig],
				SUM([ExternalCedeOutstandingClaimsExcLAEOrig]) [ExternalCedeOutstandingClaimsExcLAEOrig],
				SUM([ExternalCedeOutstandingLAEOrig]) [ExternalCedeOutstandingLAEOrig],
				SUM([OutstandingClaimsUSD]) [OutstandingClaimsUSD],
				SUM([OutstandingClaimsExcLAEUSD]) [OutstandingClaimsExcLAEUSD],
				SUM([OutstandingLAEUSD]) [OutstandingLAEUSD],
				SUM([ExternalCedeOutstandingClaimsUSD]) [ExternalCedeOutstandingClaimsUSD],
				SUM([ExternalCedeOutstandingClaimsExcLAEUSD]) [ExternalCedeOutstandingClaimsExcLAEUSD],
				SUM([ExternalCedeOutstandingLAEUSD]) [ExternalCedeOutstandingLAEUSD],
				SUM([InternalCedeClaimsPaidOrig]) [InternalCedeClaimsPaidOrig],
				SUM([InternalCedeClaimsPaidExcLAEOrig]) [InternalCedeClaimsPaidExcLAEOrig],
				SUM([InternalCedeLAEPaidOrig]) [InternalCedeLAEPaidOrig],
				SUM([InternalCedeClaimsPaidUSD]) [InternalCedeClaimsPaidUSD],
				SUM([InternalCedeClaimsPaidExcLAEUSD]) [InternalCedeClaimsPaidExcLAEUSD],
				SUM([InternalCedeLAEPaidUSD]) [InternalCedeLAEPaidUSD],
				SUM([InternalCedeOutstandingClaimsOrig]) [InternalCedeOutstandingClaimsOrig],
				SUM([InternalCedeOutstandingClaimsExcLAEOrig]) [InternalCedeOutstandingClaimsExcLAEOrig],
				SUM([InternalCedeOutstandingLAEOrig]) [InternalCedeOutstandingLAEOrig],
				SUM([InternalCedeOutstandingClaimsUSD]) [InternalCedeOutstandingClaimsUSD],
				SUM([InternalCedeOutstandingClaimsExcLAEUSD]) [InternalCedeOutstandingClaimsExcLAEUSD],
				SUM([InternalCedeOutstandingLAEUSD]) [InternalCedeOutstandingLAEUSD]
			FROM	[tmpdb].[Claim] 
			GROUP BY 
				[InsertDatetime],
				[InsertAuditKey],
				[DataSourceKey],
				[src_Code],
				[PolicyContractKey],
				[YearKey],
				[ClaimDetailKey],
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
			HAVING ABS(SUM([ClaimsPaidOrig])) >= 0.01
				OR ABS(SUM([ClaimsPaidExcLAEOrig])) >= 0.01
				OR ABS(SUM([LAEPaidOrig])) >= 0.01
				OR ABS(SUM([ExternalCedeClaimsPaidOrig])) >= 0.01
				OR ABS(SUM([ExternalCedeClaimsPaidExcLAEOrig])) >= 0.01
				OR ABS(SUM([ExternalCedeLAEPaidOrig])) >= 0.01
				OR ABS(SUM([ClaimsPaidUSD])) >= 0.01
				OR ABS(SUM([ClaimsPaidExcLAEUSD])) >= 0.01
				OR ABS(SUM([LAEPaidUSD])) >= 0.01
				OR ABS(SUM([ExternalCedeClaimsPaidUSD])) >= 0.01
				OR ABS(SUM([ExternalCedeClaimsPaidExcLAEUSD])) >= 0.01
				OR ABS(SUM([ExternalCedeLAEPaidUSD])) >= 0.01
				OR ABS(SUM([OutstandingClaimsOrig])) >= 0.01
				OR ABS(SUM([OutstandingClaimsExcLAEOrig])) >= 0.01
				OR ABS(SUM([OutstandingLAEOrig])) >= 0.01
				OR ABS(SUM([ExternalCedeOutstandingClaimsOrig])) >= 0.01
				OR ABS(SUM([ExternalCedeOutstandingClaimsExcLAEOrig])) >= 0.01
				OR ABS(SUM([ExternalCedeOutstandingLAEOrig])) >= 0.01
				OR ABS(SUM([OutstandingClaimsUSD])) >= 0.01
				OR ABS(SUM([OutstandingClaimsExcLAEUSD])) >= 0.01
				OR ABS(SUM([OutstandingLAEUSD])) >= 0.01
				OR ABS(SUM([ExternalCedeOutstandingClaimsUSD])) >= 0.01
				OR ABS(SUM([ExternalCedeOutstandingClaimsExcLAEUSD])) >= 0.01
				OR ABS(SUM([ExternalCedeOutstandingLAEUSD])) >= 0.01
				OR ABS(SUM([InternalCedeClaimsPaidOrig])) >= 0.01
				OR ABS(SUM([InternalCedeClaimsPaidExcLAEOrig])) >= 0.01
				OR ABS(SUM([InternalCedeLAEPaidOrig])) >= 0.01
				OR ABS(SUM([InternalCedeClaimsPaidUSD])) >= 0.01
				OR ABS(SUM([InternalCedeClaimsPaidExcLAEUSD])) >= 0.01
				OR ABS(SUM([InternalCedeLAEPaidUSD])) >= 0.01
				OR ABS(SUM([InternalCedeOutstandingClaimsOrig])) >= 0.01
				OR ABS(SUM([InternalCedeOutstandingClaimsExcLAEOrig])) >= 0.01
				OR ABS(SUM([InternalCedeOutstandingLAEOrig])) >= 0.01
				OR ABS(SUM([InternalCedeOutstandingClaimsUSD])) >= 0.01
				OR ABS(SUM([InternalCedeOutstandingClaimsExcLAEUSD])) >= 0.01
				OR ABS(SUM([InternalCedeOutstandingLAEUSD])) >= 0.01

		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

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
						
   -- COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        /*
    IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END
		*/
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

