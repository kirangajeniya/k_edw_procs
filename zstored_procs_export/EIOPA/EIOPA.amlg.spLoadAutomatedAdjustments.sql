-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadAutomatedAdjustments


CREATE PROCEDURE [amlg].[spLoadAutomatedAdjustments]-- 'lloyds',0,null,'1753-01-01','2019-06-30'
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
		@intEtlLogId INT = 0,
		@intAuditKey INT = NULL,
		@dtPeriodStart DATETIME = '1753-01-01',
		@dtPeriodEnd DATETIME = '9999-12-31',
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
	**      2021-04-03  Robert Chamberlain  Change to claims handling charge logic for cases where total claims paid = 0 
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
	--BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------
		IF @intAuditKey IS NULL
		BEGIN
			EXECUTE [amlg].[spGenerateAuditInfo]    @vchAuditType= 'Regular Load', @intEtlLogId=@intEtlLogId, @intAuditKey=@intAuditKey OUTPUT, @vchProcName='spLoadAutomatedAdjustments'
		END

		IF @vchJurisdictionCode = 'Lloyds'
		BEGIN

			DECLARE @StartDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodStart, 112)),
					@EndDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodEnd, 112)),
					@TodayDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), GETDATE(), 112)),
					@LowLevelDataSourceKey INT = 8,
					@HighLevelDataSourceKey INT = 9

			IF @bitMaintainHistory = 0
			BEGIN
				DELETE	uw WITH (TABLOCK)
				FROM	[amlg].[fctUnderwriting] uw
				JOIN	[amlg].[dimDataSource] ds ON ds.DataSourceKey = uw.DataSourceKey
				JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = uw.[LedgerCodeKey]
				JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				WHERE	uw.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
				AND		ds.[DataSourceGroup] = 'Automated Adjustment'
		
				DELETE	earn WITH (TABLOCK)
				FROM	[amlg].[fctEarnings] earn
				JOIN	[amlg].[dimDataSource] ds ON ds.DataSourceKey = earn.DataSourceKey
				JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = earn.[LedgerCodeKey]
				JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				WHERE	earn.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
				AND		ds.[DataSourceGroup] = 'Automated Adjustment'
		
				DELETE	clm WITH (TABLOCK)
				FROM	[amlg].[fctClaim] clm
				JOIN	[amlg].[dimDataSource] ds ON ds.DataSourceKey = clm.DataSourceKey
				JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = clm.[LedgerCodeKey]
				JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				WHERE	clm.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
				AND		ds.[DataSourceGroup] = 'Automated Adjustment'
		
				DELETE	ibnr WITH (TABLOCK)
				FROM	[amlg].[fctIBNR] ibnr
				JOIN	[amlg].[dimDataSource] ds ON ds.DataSourceKey = ibnr.DataSourceKey
				JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = ibnr.[LedgerCodeKey]
				JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				WHERE	ibnr.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
				AND		ds.[DataSourceGroup] = 'Automated Adjustment'
			END

			TRUNCATE TABLE [tmpdb].[AutomatedAdjustmentsRec]
	
			INSERT INTO	[tmpdb].[AutomatedAdjustmentsRec]
				(
					[L01],
					[L03],
					[L06],
					[DataSourceKey],
					--[YearCode],
					[MeasureTypeKey],
					[PolicyContractKey],
					[YearKey],
					[OriginalCurrencyKey],
					[OrganisationKey],
					[LedgerCodeKey],
					[SolvencyClassKey],
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[RiskCodeKey],
					[InternalCessionPercent],
					[AmountUSD],
					[gwp],
					[exgwp],
					[paidClaims]
				)
			SELECT		lc.[L01],
						lc.[L03],
						lc.[L06],
						rec.[DataSourceKey],
						--dt.[YearCode],
						rec.[MeasureTypeKey],
						rec.[PolicyContractKey],
						rec.[YearKey],
						rec.[OriginalCurrencyKey],
						rec.[OrganisationKey],
						rec.[LedgerCodeKey],
						rec.[SolvencyClassKey],
						rec.[ParticipantKey],
						rec.[SolvencyLocationKey],
						rec.[SCRLocationKey],
						rec.[RiskCodeKey],
						AVG(rec.[InternalCessionPercent]) [InternalCessionPercent],
						SUM(rec.[AmountUSD]) [AmountUSD],
						SUM(rec.[gwp]) [gwp],
						SUM(CASE WHEN rec.[ParticipantKey] = -1 THEN CONVERT(DECIMAL(18,4), 0) ELSE rec.[exgwp] END) [exgwp],
						SUM(rec.[paidClaims]) [paidClaims]
			FROM	[amlg].[FinancialReconciliationAgg] (@vchJurisdictionCode, @EndDateKey) rec
			--JOIN	[amlg].[dimDate] dt ON dt.DateKey = rec.[AccountingDateKey]
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = rec.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON lc.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE NOT (	ISNULL(rec.[AmountUSD], 0) = 0 
					AND ISNULL(rec.[gwp], 0) = 0 
					AND ISNULL(rec.[exgwp], 0) = 0
					AND ISNULL(rec.[paidClaims], 0) = 0	)
			GROUP BY	lc.[L01],
						lc.[L03],
						lc.[L06],
						rec.[DataSourceKey],
						--dt.[YearCode],
						rec.[LedgerCodeKey],
						rec.[MeasureTypeKey],
						rec.[PolicyContractKey],
						rec.[YearKey],
						rec.[OriginalCurrencyKey],
						rec.[OrganisationKey],
						rec.[LedgerCodeKey],
						rec.[SolvencyClassKey],
						rec.[ParticipantKey],
						rec.[SolvencyLocationKey],
						rec.[SCRLocationKey],
						rec.[RiskCodeKey]
			HAVING NOT (	SUM(rec.[AmountUSD]) = 0
						AND	SUM(rec.[gwp]) = 0	
						AND	SUM(rec.[exgwp]) = 0
						AND	SUM(rec.[paidClaims]) = 0		)
		
			UPDATE STATISTICS [tmpdb].[AutomatedAdjustmentsRec]

			/*
			low level adjustments
			*/
			TRUNCATE TABLE [tmpdb].[AutomatedAdjustmentsLowLevel]
	
			INSERT INTO	[tmpdb].[AutomatedAdjustmentsLowLevel]
				(
					[InsertAuditKey],
					[DataSourceKey],
					[src_Code],
					[L01],
					--[YearCode],
					[PolicyContractKey],
					[YearKey],
					[OriginalCurrencyKey],
					[OrganisationKey],
					[LedgerCodeKey],
					[SolvencyClassKey],
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[RiskCodeKey],
					[InternalCessionPercent],
					[MeasureTypeKey],
					[AdjustmentAmountUSD]
				)
			SELECT	@intAuditKey [InsertAuditKey],
					@LowLevelDataSourceKey [DataSourceKey],
					'Automated Adjustments' [src_Code],
					edw.[L01],
					--edw.[YearCode],
					edw.[PolicyContractKey],
					edw.[YearKey],
					edw.[OriginalCurrencyKey],
					edw.[OrganisationKey],
					edw.[LedgerCodeKey],
					edw.[SolvencyClassKey],
					edw.[ParticipantKey],
					edw.[SolvencyLocationKey],
					edw.[SCRLocationKey],
					edw.[RiskCodeKey],
					edw.[InternalCessionPercent],
					adj.[MeasureTypeKey],
					CASE WHEN ISNULL(adj.[TotalAmountUSD],0) != 0 
						THEN (adj.[TotalAdjustmentAmountUSD] * ABS(edw.[AmountUSD])) / NULLIF([TotalAbsoluteAmountUSD],0)
						ELSE 
							CASE 
								WHEN mt.[MeasureType] LIKE 'ExternalCede%' AND ISNULL(adj.[TotalExGWPAmountUSD],0) != 0 --otherwise use gwp and rely on default participants
								THEN (adj.[TotalAdjustmentAmountUSD] * edw.[exgwp]) / NULLIF(adj.[TotalExGWPAmountUSD],0)
								WHEN mt.[MeasureType] = 'ClaimsHandlingChargeUSD'
								THEN CASE WHEN NULLIF(adj.[TotalPaidClaimsAmountUSD],0) != 0
									      THEN (adj.[TotalAdjustmentAmountUSD] * edw.[paidClaims]) / NULLIF(adj.[TotalPaidClaimsAmountUSD],0)
										  ELSE adj.[TotalAdjustmentAmountUSD]  / [MeasureCount]
										  END
								ELSE (adj.[TotalAdjustmentAmountUSD] * edw.[gwp]) / NULLIF(adj.[TotalGWPAmountUSD],0)
							END
					END [AdjustmentAmountUSD]
			FROM	
			(
				SELECT	[L01],
						[L03],
						[L06],
						--[YearCode],
						[YearKey],
						[MeasureTypeKey],
		--			  	lt.[AmountOrig],
						COUNT(*) [MeasureCount],
			  			SUM([TotalAdjustmentAmountUSD]) [TotalAdjustmentAmountUSD],
						SUM([TotalAmountUSD]) [TotalAmountUSD],
						SUM(ABS([TotalAmountUSD])) [TotalAbsoluteAmountUSD],
						SUM([TotalGWPAmountUSD]) [TotalGWPAmountUSD],
						SUM([TotalExGWPAmountUSD]) [TotalExGWPAmountUSD],
						SUM([adj].[TotalPaidClaimsAmountUSD]) [TotalPaidClaimsAmountUSD]
				FROM
				(
				SELECT	lc.[L01],
						lc.[L03],
						lc.[L06],
						--dt.[YearCode],
						lt.[YearKey],
						la.[MeasureTypeKey],
		--			  	lt.[AmountOrig],
			  			0 [TotalAmountUSD],
			  			0 [TotalGWPAmountUSD],
			  			0 [TotalExGWPAmountUSD],
						0 [TotalPaidClaimsAmountUSD],
			  			CASE WHEN [MeasureType] LIKE '%CurrentUSD' AND NOT lt.[OriginalCurrencyKey] = -1
						THEN CONVERT(DECIMAL(18,4), lt.[AmountOrig] * xr.[ExchangeRate])
						ELSE lt.[AmountUSD]
						END [TotalAdjustmentAmountUSD]
				FROM	[amlg].[fctLedgerTransaction] lt
				JOIN	[amlg].[dimLedgerAccount] la ON la.[LedgerAccountKey] = lt.[LedgerAccountKey]
				JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = lt.[LedgerCodeKey]
				JOIN	[amlg].[dimJurisdiction] jur ON lc.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				JOIN	[amlg].[dimMeasureType] mt ON la.[MeasureTypeKey] = mt.[MeasureTypeKey]
				JOIN	[amlg].[dimDate] accdt ON accdt.DateKey = @EndDateKey
				JOIN	[amlg].[dimDate] xrdt ON accdt.[MonthPeriodStart] = xrdt.[Date]
				LEFT JOIN	[amlg].[fctExchangeRate] xr ON xr.[AccountingDateKey] = xrdt.[DateKey] AND xr.[CurrencyKey] = lt.[OriginalCurrencyKey]
				WHERE	lt.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
				AND		la.[MeasureTypeKey] != -1
				UNION ALL
				SELECT	rec.[L01],
						rec.[L03],
						rec.[L06],
						--rec.[YearCode],
						rec.[YearKey],
						rec.[MeasureTypeKey],
		--			  	rec.[AmountOrig],
						rec.[AmountUSD] [TotalAmountUSD],
			  			rec.[gwp] [TotalGWPAmountUSD],
			  			rec.[exgwp] [TotalExGWPAmountUSD],
						rec.[paidClaims] [TotalPaidClaimsAmountUSD],
			  			-rec.[AmountUSD] [TotalAdjustmentAmountUSD]
				FROM	[tmpdb].[AutomatedAdjustmentsRec] rec
				JOIN	[amlg].[dimDataSource] ds ON ds.[DataSourceKey] = rec.[DataSourceKey]
				WHERE	ds.[DataSourceGroup] != 'Automated Adjustment'
				) adj
				GROUP BY [L01],
						[L03],
						[L06],
						--[YearCode],
						[YearKey],
						[MeasureTypeKey]
				HAVING ABS(SUM([TotalAdjustmentAmountUSD])) > 0.01
			) adj
			JOIN [tmpdb].[AutomatedAdjustmentsRec]  edw ON edw.[L01] = adj.[L01]
				AND	 edw.[L03] = adj.[L03]
				AND	 edw.[L06] = adj.[L06]
				AND	 edw.[YearKey] = adj.[YearKey]
				AND	 edw.[MeasureTypeKey] = adj.[MeasureTypeKey]
				--AND	 edw.[YearCode] = adj.[YearCode]
			JOIN [amlg].[dimDataSource] ds ON ds.[DataSourceKey] = edw.[DataSourceKey] AND	ds.[DataSourceGroup] != 'Automated Adjustment'
			JOIN [amlg].[dimMeasureType] mt ON mt.[MeasureTypeKey] = adj.[MeasureTypeKey]
			WHERE ABS(adj.[TotalAdjustmentAmountUSD]) > .01
			UNION ALL
			SELECT	@intAuditKey [InsertAuditKey],
					rec.[DataSourceKey],
					'Automated Adjustments' [src_Code],
					rec.[L01],
					--rec.[YearCode],
					rec.[PolicyContractKey],
					rec.[YearKey],
					rec.[OriginalCurrencyKey],
					rec.[OrganisationKey],
					rec.[LedgerCodeKey],
					rec.[SolvencyClassKey],
					rec.[ParticipantKey],
					rec.[SolvencyLocationKey],
					rec.[SCRLocationKey],
					rec.[RiskCodeKey],
					rec.[InternalCessionPercent],
					rec.[MeasureTypeKey],
					-rec.[AmountUSD] [AdjustmentAmountUSD]
			FROM [tmpdb].[AutomatedAdjustmentsRec] rec
			WHERE rec.[DataSourceKey] = @LowLevelDataSourceKey

			UPDATE STATISTICS [tmpdb].[AutomatedAdjustmentsLowLevel] 

			/*
			High level adjustments where low level adjustments cant be found
			*/	
			TRUNCATE TABLE [tmpdb].[AutomatedAdjustmentsHighLevel]

			INSERT INTO	[tmpdb].[AutomatedAdjustmentsHighLevel]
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
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[RiskCodeKey],
					[InternalCessionPercent],
					[MeasureTypeKey],
					[AdjustmentAmountUSD]
				)
			SELECT	@intAuditKey [InsertAuditKey],
					@HighLevelDataSourceKey [DataSourceKey],
					'Automated Adjustments' [src_Code],
					edw.[PolicyContractKey],
					edw.[YearKey],
					edw.[OriginalCurrencyKey],
					edw.[OrganisationKey],
					edw.[LedgerCodeKey],
					edw.[SolvencyClassKey],
					edw.[ParticipantKey],
					edw.[SolvencyLocationKey],
					edw.[SCRLocationKey],
					edw.[RiskCodeKey],
					edw.[InternalCessionPercent],
					adj.[MeasureTypeKey],
					CASE WHEN ISNULL(adj.[TotalAmountUSD],0) != 0 
						THEN (adj.[TotalAdjustmentAmountUSD] * ABS(edw.[AmountUSD])) / NULLIF([TotalAbsoluteAmountUSD],0)
						ELSE 
							CASE 
								WHEN mt.[MeasureType] LIKE 'ExternalCede%' AND ISNULL(adj.[TotalExGWPAmountUSD],0) != 0 --otherwise use gwp and rely on default participants
								THEN (adj.[TotalAdjustmentAmountUSD] * edw.[exgwp]) / NULLIF(adj.[TotalExGWPAmountUSD],0)
								WHEN mt.[MeasureType] = 'ClaimsHandlingChargeUSD'
								THEN CASE WHEN NULLIF(adj.[TotalPaidClaimsAmountUSD],0) != 0
									      THEN (adj.[TotalAdjustmentAmountUSD] * edw.[paidClaims]) / NULLIF(adj.[TotalPaidClaimsAmountUSD],0)
										  ELSE adj.[TotalAdjustmentAmountUSD]  / NULLIF(adj.cnt,0)
										  END
								ELSE (adj.[TotalAdjustmentAmountUSD] * edw.[gwp]) / NULLIF(adj.[TotalGWPAmountUSD],0)
							END
					END [AdjustmentAmountUSD]
			
			FROM	
			(
				SELECT	adj.[L01],
						--[YearCode],
						adj.[YearKey],
						adj.[MeasureTypeKey],
		--			  	lt.[AmountOrig],
						edw.cnt,
					    COUNT(*) [MeasureCount],
			  			SUM([TotalAdjustmentAmountUSD]) [TotalAdjustmentAmountUSD], 
						SUM([TotalAmountUSD]) [TotalAmountUSD],
						SUM(ABS([TotalAmountUSD])) [TotalAbsoluteAmountUSD],
						SUM([TotalGWPAmountUSD]) [TotalGWPAmountUSD],
						SUM([TotalExGWPAmountUSD]) [TotalExGWPAmountUSD],
						SUM([TotalPaidClaimsAmountUSD]) [TotalPaidClaimsAmountUSD]
				FROM
				(
				SELECT	lc.[L01],
						--dt.[YearCode],
						lt.[YearKey],
						la.[MeasureTypeKey],
		--			  	lt.[AmountOrig],
			  			0 [TotalAmountUSD],
			  			0 [TotalGWPAmountUSD],
			  			0 [TotalExGWPAmountUSD],
						0 [TotalPaidClaimsAmountUSD],
			  			CASE WHEN [MeasureType] LIKE '%CurrentUSD' AND NOT lt.[OriginalCurrencyKey] = -1
						THEN CONVERT(DECIMAL(18,4), lt.[AmountOrig] * xr.[ExchangeRate])
						ELSE lt.[AmountUSD]
						END [TotalAdjustmentAmountUSD]
				FROM	[amlg].[fctLedgerTransaction] lt
				JOIN	[amlg].[dimLedgerAccount] la ON la.[LedgerAccountKey] = lt.[LedgerAccountKey]
				JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = lt.[LedgerCodeKey]
				JOIN	[amlg].[dimJurisdiction] jur ON lc.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				JOIN	[amlg].[dimMeasureType] mt ON la.[MeasureTypeKey] = mt.[MeasureTypeKey]
				JOIN	[amlg].[dimDate] accdt ON accdt.DateKey = @EndDateKey
				JOIN	[amlg].[dimDate] xrdt ON accdt.[MonthPeriodStart] = xrdt.[Date]
				LEFT JOIN	[amlg].[fctExchangeRate] xr ON xr.[AccountingDateKey] = xrdt.[DateKey] AND xr.[CurrencyKey] = lt.[OriginalCurrencyKey]
				WHERE	lt.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
				AND		la.[MeasureTypeKey] != -1
				UNION ALL
				SELECT	rec.[L01],
						--rec.[YearCode],
						rec.[YearKey],
						rec.[MeasureTypeKey],
		--			  	rec.[AmountOrig],
						rec.[AmountUSD] [TotalAmountUSD],
			  			rec.[gwp] [TotalGWPAmountUSD],
			  			rec.[exgwp] [TotalExGWPAmountUSD],
						rec.[paidClaims] [TotalPaidClaimsAmountUSD],
			  			-rec.[AmountUSD] [TotalAdjustmentAmountUSD]
				FROM	[tmpdb].[AutomatedAdjustmentsRec] rec
				WHERE	rec.[DataSourceKey] != @HighLevelDataSourceKey
				--JOIN	[amlg].[dimDataSource] ds ON ds.[DataSourceKey] = rec.[DataSourceKey]
				--WHERE	ds.[DataSourceGroup] != 'Automated Adjustment'
				UNION ALL
				SELECT	adjl.[L01],
						--adjl.[YearCode],
						adjl.[YearKey],
						adjl.[MeasureTypeKey],
		--			  	adjl.[AmountOrig],
						0 [TotalAmountUSD],
			  			0 [TotalGWPAmountUSD],
			  			0 [TotalExGWPAmountUSD],
						0 [TotalPaidClaimsAmountUSD],
			  			-adjl.[AdjustmentAmountUSD]
				FROM	[tmpdb].[AutomatedAdjustmentsLowLevel] adjl
				) adj
				JOIN (select l01,yearkey,measuretypekey,count(*) Cnt 
					  from [tmpdb].[AutomatedAdjustmentsRec]
					  Group By l01,yearkey,measuretypekey) edw 
				ON edw.[L01] = adj.[L01]
				AND	 edw.[YearKey] = adj.[YearKey]
				AND	 edw.[MeasureTypeKey] = adj.[MeasureTypeKey]
				GROUP BY adj.[L01],
						--[YearCode],
						adj.[YearKey],
						adj.[MeasureTypeKey],
						edw.cnt
				HAVING ABS(SUM([TotalAdjustmentAmountUSD])) > 0.01
			) adj
			JOIN [tmpdb].[AutomatedAdjustmentsRec]  edw ON edw.[L01] = adj.[L01]
				AND	 edw.[YearKey] = adj.[YearKey]
				AND	 edw.[MeasureTypeKey] = adj.[MeasureTypeKey]
				--AND	 edw.[YearCode] = adj.[YearCode]
			JOIN [amlg].[dimMeasureType] mt ON mt.[MeasureTypeKey] = adj.[MeasureTypeKey]
			WHERE ABS(adj.[TotalAdjustmentAmountUSD]) > .01
			AND		edw.[DataSourceKey] != @HighLevelDataSourceKey
			UNION ALL
			SELECT	@intAuditKey [InsertAuditKey],
					rec.[DataSourceKey],
					'Automated Adjustments' [src_Code],--CONVERT(VARCHAR(255), NEWID()) [src_Code],
					rec.[PolicyContractKey],
					rec.[YearKey],
					rec.[OriginalCurrencyKey],
					rec.[OrganisationKey],
					rec.[LedgerCodeKey],
					rec.[SolvencyClassKey],
					rec.[ParticipantKey],
					rec.[SolvencyLocationKey],
					rec.[SCRLocationKey],
					rec.[RiskCodeKey],
					rec.[InternalCessionPercent],
					rec.[MeasureTypeKey],
					-rec.[AmountUSD] [AdjustmentAmountUSD]
			FROM [tmpdb].[AutomatedAdjustmentsRec] rec
			WHERE rec.[DataSourceKey] = @HighLevelDataSourceKey

			UPDATE STATISTICS [tmpdb].[AutomatedAdjustmentsHighLevel] 
			
			/*
			Pivot into usable measures
			*/

			TRUNCATE TABLE [tmpdb].[AutomatedAdjustmentsPivot]

			INSERT INTO	[tmpdb].[AutomatedAdjustmentsPivot]
				(
					[src_Code],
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
					[BrokerageAndCommissionUSD],
					[ClaimsHandlingChargeUSD],
					[ClaimsPaidExcLAEUSD],
					[DeferredAcquisitionCostUSD],
					[DeferredAcquisitionCostCurrentUSD],
					[ExternalCedeBrokerageAndCommissionUSD],
					[ExternalCedeClaimsPaidExcLAEUSD],
					[ExternalCedeDeferredAcquisitionCostUSD],
					[ExternalCedeDeferredAcquisitionCostCurrentUSD],
					[ExternalCedeGrossWrittenPremiumUSD],
					[ExternalCedeIBNRUSD],
					[ExternalCedeIBNRCurrentUSD],
					[ExternalCedeLAEPaidUSD],
					[ExternalCedeOutstandingClaimsExcLAECurrentUSD],
					[ExternalCedeOutstandingClaimsExcLAEUSD],
					[ExternalCedeOutstandingLAECurrentUSD],
					[ExternalCedeOutstandingLAEUSD],
					[ExternalCedeTaxUSD],
					[ExternalCedeUnearnedGrossWrittenPremiumUSD],
					[ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD],
					[GrossIBNRUSD],
					[GrossIBNRCurrentUSD],
					[GrossWrittenPremiumUSD],
					[InternalCedeBrokerageAndCommissionUSD],
					[InternalCedeClaimsPaidExcLAEUSD],
					[InternalCedeDeferredAcquisitionCostUSD],
					[InternalCedeGrossWrittenPremiumUSD],
					[InternalCedeIBNRUSD],
					[InternalCedeLAEPaidUSD],
					[InternalCedeOutstandingClaimsExcLAECurrentUSD],
					[InternalCedeOutstandingClaimsExcLAEUSD],
					[InternalCedeOutstandingLAEUSD],
					[InternalCedeULAEReserveUSD],
					[InternalCedeUnearnedGrossWrittenPremiumUSD],
					[LAEPaidUSD],
					[MiscellaneousExpensesUSD],
					[OutstandingClaimsExcLAECurrentUSD],
					[OutstandingClaimsExcLAEUSD],
					[OutstandingLAECurrentUSD],
					[OutstandingLAEUSD],
					[TaxUSD],
					[ULAEReserveUSD],
					[ULAEReserveCurrentUSD],
					[UnearnedGrossWrittenPremiumUSD],
					[UnearnedGrossWrittenPremiumCurrentUSD]
				)
			SELECT	[src_Code],
					[DataSourceKey],
					[PolicyContractKey],
					[YearKey],
					[OriginalCurrencyKey],
					[OrganisationKey],
					[LedgerCodeKey],
					[SolvencyClassKey],
					@EndDateKey [AccountingDateKey],
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[RiskCodeKey],
					[InternalCessionPercent],
					CONVERT(DECIMAL(19,4), ([BrokerageAndCommissionUSD])) [BrokerageAndCommissionUSD],
					CONVERT(DECIMAL(19,4), ([ClaimsHandlingChargeUSD])) [ClaimsHandlingChargeUSD],
					CONVERT(DECIMAL(19,4), ([ClaimsPaidExcLAEUSD])) [ClaimsPaidExcLAEUSD],
					CONVERT(DECIMAL(19,4), ([DeferredAcquisitionCostUSD])) [DeferredAcquisitionCostUSD],
					CONVERT(DECIMAL(19,4), ([DeferredAcquisitionCostCurrentUSD])) [DeferredAcquisitionCostCurrentUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeBrokerageAndCommissionUSD])) [ExternalCedeBrokerageAndCommissionUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeClaimsPaidExcLAEUSD])) [ExternalCedeClaimsPaidExcLAEUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeDeferredAcquisitionCostUSD])) [ExternalCedeDeferredAcquisitionCostUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeDeferredAcquisitionCostCurrentUSD])) [ExternalCedeDeferredAcquisitionCostCurrentUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeGrossWrittenPremiumUSD])) [ExternalCedeGrossWrittenPremiumUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeIBNRUSD])) [ExternalCedeIBNRUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeIBNRCurrentUSD])) [ExternalCedeIBNRCurrentUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeLAEPaidUSD])) [ExternalCedeLAEPaidUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeOutstandingClaimsExcLAECurrentUSD])) [ExternalCedeOutstandingClaimsExcLAECurrentUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeOutstandingClaimsExcLAEUSD])) [ExternalCedeOutstandingClaimsExcLAEUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeOutstandingLAECurrentUSD])) [ExternalCedeOutstandingLAECurrentUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeOutstandingLAEUSD])) [ExternalCedeOutstandingLAEUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeTaxUSD])) [ExternalCedeTaxUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeUnearnedGrossWrittenPremiumUSD])) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
					CONVERT(DECIMAL(19,4), ([ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD])) [ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD],
					CONVERT(DECIMAL(19,4), ([GrossIBNRUSD])) [GrossIBNRUSD],
					CONVERT(DECIMAL(19,4), ([GrossIBNRCurrentUSD])) [GrossIBNRCurrentUSD],
					CONVERT(DECIMAL(19,4), ([GrossWrittenPremiumUSD])) [GrossWrittenPremiumUSD],
					CONVERT(DECIMAL(19,4), ([InternalCedeBrokerageAndCommissionUSD])) [InternalCedeBrokerageAndCommissionUSD],
					CONVERT(DECIMAL(19,4), ([InternalCedeClaimsPaidExcLAEUSD])) [InternalCedeClaimsPaidExcLAEUSD],
					CONVERT(DECIMAL(19,4), ([InternalCedeDeferredAcquisitionCostUSD])) [InternalCedeDeferredAcquisitionCostUSD],
					CONVERT(DECIMAL(19,4), ([InternalCedeGrossWrittenPremiumUSD])) [InternalCedeGrossWrittenPremiumUSD],
					CONVERT(DECIMAL(19,4), ([InternalCedeIBNRUSD])) [InternalCedeIBNRUSD],
					CONVERT(DECIMAL(19,4), ([InternalCedeLAEPaidUSD])) [InternalCedeLAEPaidUSD],
					CONVERT(DECIMAL(19,4), ([InternalCedeOutstandingClaimsExcLAECurrentUSD])) [InternalCedeOutstandingClaimsExcLAECurrentUSD],
					CONVERT(DECIMAL(19,4), ([InternalCedeOutstandingClaimsExcLAEUSD])) [InternalCedeOutstandingClaimsExcLAEUSD],
					CONVERT(DECIMAL(19,4), ([InternalCedeOutstandingLAEUSD])) [InternalCedeOutstandingLAEUSD],
					CONVERT(DECIMAL(19,4), ([InternalCedeULAEReserveUSD])) [InternalCedeULAEReserveUSD],
					CONVERT(DECIMAL(19,4), ([InternalCedeUnearnedGrossWrittenPremiumUSD])) [InternalCedeUnearnedGrossWrittenPremiumUSD],
					CONVERT(DECIMAL(19,4), ([LAEPaidUSD])) [LAEPaidUSD],
					CONVERT(DECIMAL(19,4), ([MiscellaneousExpensesUSD])) [MiscellaneousExpensesUSD],
					CONVERT(DECIMAL(19,4), ([OutstandingClaimsExcLAECurrentUSD])) [OutstandingClaimsExcLAECurrentUSD],
					CONVERT(DECIMAL(19,4), ([OutstandingClaimsExcLAEUSD])) [OutstandingClaimsExcLAEUSD],
					CONVERT(DECIMAL(19,4), ([OutstandingLAECurrentUSD])) [OutstandingLAECurrentUSD],
					CONVERT(DECIMAL(19,4), ([OutstandingLAEUSD])) [OutstandingLAEUSD],
					CONVERT(DECIMAL(19,4), ([TaxUSD])) [TaxUSD],
					CONVERT(DECIMAL(19,4), ([ULAEReserveUSD])) [ULAEReserveUSD],
					CONVERT(DECIMAL(19,4), ([ULAEReserveCurrentUSD])) [ULAEReserveCurrentUSD],
					CONVERT(DECIMAL(19,4), ([UnearnedGrossWrittenPremiumUSD])) [UnearnedGrossWrittenPremiumUSD],
					CONVERT(DECIMAL(19,4), ([UnearnedGrossWrittenPremiumCurrentUSD])) [UnearnedGrossWrittenPremiumCurrentUSD]
			FROM (
					SELECT	adjh.[src_Code],
							adjh.[DataSourceKey],
							adjh.[PolicyContractKey],
							adjh.[YearKey],
							adjh.[OriginalCurrencyKey],
							adjh.[OrganisationKey],
							adjh.[LedgerCodeKey],
							adjh.[SolvencyClassKey],
							adjh.[ParticipantKey],
							adjh.[SolvencyLocationKey],
							adjh.[SCRLocationKey],
							adjh.[RiskCodeKey],
							adjh.[InternalCessionPercent],
							mt.[MeasureType],
							adjh.[AdjustmentAmountUSD]
					FROM	[tmpdb].[AutomatedAdjustmentsHighLevel] adjh
					JOIN	[amlg].[dimMeasureType] mt ON mt.[MeasureTypeKey] = adjh.[MeasureTypeKey]
					WHERE	ABS(adjh.[AdjustmentAmountUSD]) > 0.0001
					UNION ALL
					SELECT	adjl.[src_Code],
							adjl.[DataSourceKey],
							adjl.[PolicyContractKey],
							adjl.[YearKey],
							adjl.[OriginalCurrencyKey],
							adjl.[OrganisationKey],
							adjl.[LedgerCodeKey],
							adjl.[SolvencyClassKey],
							adjl.[ParticipantKey],
							adjl.[SolvencyLocationKey],
							adjl.[SCRLocationKey],
							adjl.[RiskCodeKey],
							adjl.[InternalCessionPercent],
							mt.[MeasureType],
							adjl.[AdjustmentAmountUSD]
					FROM	[tmpdb].[AutomatedAdjustmentsLowLevel] adjl
					JOIN	[amlg].[dimMeasureType] mt ON mt.[MeasureTypeKey] = adjl.[MeasureTypeKey]
					WHERE	ABS(adjl.[AdjustmentAmountUSD]) > 0.0001
				) AS DataSource
			PIVOT	(	SUM([AdjustmentAmountUSD]) FOR [MeasureType] IN (
							[BrokerageAndCommissionUSD],
							[ClaimsHandlingChargeUSD],
							[ClaimsPaidExcLAEUSD],
							[DeferredAcquisitionCostUSD],
							[DeferredAcquisitionCostCurrentUSD],
							[ExternalCedeBrokerageAndCommissionUSD],
							[ExternalCedeClaimsPaidExcLAEUSD],
							[ExternalCedeDeferredAcquisitionCostUSD],
							[ExternalCedeDeferredAcquisitionCostCurrentUSD],
							[ExternalCedeGrossWrittenPremiumUSD],
							[ExternalCedeIBNRUSD],
							[ExternalCedeIBNRCurrentUSD],
							[ExternalCedeLAEPaidUSD],
							[ExternalCedeOutstandingClaimsExcLAECurrentUSD],
							[ExternalCedeOutstandingClaimsExcLAEUSD],
							[ExternalCedeOutstandingLAECurrentUSD],
							[ExternalCedeOutstandingLAEUSD],
							[ExternalCedeTaxUSD],
							[ExternalCedeUnearnedGrossWrittenPremiumUSD],
							[ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD],
							[GrossIBNRUSD],
							[GrossIBNRCurrentUSD],
							[GrossWrittenPremiumUSD],
							[InternalCedeBrokerageAndCommissionUSD],
							[InternalCedeClaimsPaidExcLAEUSD],
							[InternalCedeDeferredAcquisitionCostUSD],
							[InternalCedeGrossWrittenPremiumUSD],
							[InternalCedeIBNRUSD],
							[InternalCedeLAEPaidUSD],
							[InternalCedeOutstandingClaimsExcLAECurrentUSD],
							[InternalCedeOutstandingClaimsExcLAEUSD],
							[InternalCedeOutstandingLAEUSD],
							[InternalCedeULAEReserveUSD],
							[InternalCedeUnearnedGrossWrittenPremiumUSD],
							[LAEPaidUSD],
							[MiscellaneousExpensesUSD],
							[OutstandingClaimsExcLAECurrentUSD],
							[OutstandingClaimsExcLAEUSD],
							[OutstandingLAECurrentUSD],
							[OutstandingLAEUSD],
							[TaxUSD],
							[ULAEReserveUSD],
							[ULAEReserveCurrentUSD],
							[UnearnedGrossWrittenPremiumUSD],
							[UnearnedGrossWrittenPremiumCurrentUSD]
						)
					) AS pvt

			UPDATE STATISTICS [tmpdb].[AutomatedAdjustmentsPivot]
	
			/*
			Insert into results tables
			*/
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
					[GrossWrittenPremiumUSD],
					[NetWrittenPremiumUSD],
					[ExternalCedeGrossWrittenPremiumUSD],
					[InternalCedeGrossWrittenPremiumUSD],
					[BrokerageUSD],
					[CommissionUSD],
					[CedingCommissionUSD],
					[ExternalCedeAcquisitionCostUSD],
					[InternalCedeCedingCommissionUSD],
					[ICPCedingCommissionIncomeUSD],
					[InternalCedeAcquisitionCostUSD],
					[TaxUSD],
					[ExternalCedeTaxUSD],
					[MiscellaneousExpensesUSD],
					[AcquisitionCostUSD]
				)
			SELECT 
				@intAuditKey,
				[DataSourceKey],
				[src_Code],
				[PolicyContractKey],
				[YearKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				[AccountingDateKey],
				@TodayDateKey,
				19000100 [SettlementDueDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent],
				SUM([GrossWrittenPremiumUSD]) [GrossWrittenPremiumUSD],
				ISNULL(SUM([GrossWrittenPremiumUSD]),0)-ISNULL(SUM([BrokerageAndCommissionUSD]),0)-ISNULL(SUM([MiscellaneousExpensesUSD]),0)-ISNULL(SUM([TaxUSD]),0) [NetWrittenPremiumUSD],
				SUM([ExternalCedeGrossWrittenPremiumUSD]) [ExternalCedeGrossWrittenPremiumUSD],
				SUM([InternalCedeGrossWrittenPremiumUSD]) [InternalCedeGrossWrittenPremiumUSD],
				SUM([BrokerageAndCommissionUSD]*.5) [BrokerageUSD],
				SUM([BrokerageAndCommissionUSD]*.5) [CommissionUSD],
				SUM([ExternalCedeBrokerageAndCommissionUSD]) [CedingCommissionUSD],
				SUM([ExternalCedeBrokerageAndCommissionUSD]) [ExternalCedeAcquisitionCostUSD],
				SUM([InternalCedeBrokerageAndCommissionUSD]*.5) [InternalCedeCedingCommissionUSD],
				SUM([InternalCedeBrokerageAndCommissionUSD]*.5) [ICPCedingCommissionIncomeUSD],
				SUM([InternalCedeBrokerageAndCommissionUSD]) [InternalCedeAcquisitionCostUSD],
				SUM([TaxUSD]) [TaxUSD],
				SUM([ExternalCedeTaxUSD]) [ExternalCedeTaxUSD],
				SUM([MiscellaneousExpensesUSD]) [MiscellaneousExpensesUSD],
				ISNULL(SUM([BrokerageAndCommissionUSD]),0)+ISNULL(SUM([MiscellaneousExpensesUSD]),0)+ISNULL(SUM([TaxUSD]),0) [AcquisitionCostUSD]
			FROM [tmpdb].[AutomatedAdjustmentsPivot]
			GROUP BY 
				[src_Code],
				[DataSourceKey],
				[PolicyContractKey],
				[YearKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				[AccountingDateKey],
				--[SettlementDueDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent]
			HAVING SUM([GrossWrittenPremiumUSD]) != 0
				OR SUM([ExternalCedeGrossWrittenPremiumUSD]) != 0
				OR SUM([InternalCedeGrossWrittenPremiumUSD]) != 0
				OR SUM([BrokerageAndCommissionUSD]) != 0
				OR SUM([ExternalCedeBrokerageAndCommissionUSD]) != 0
				OR SUM([InternalCedeBrokerageAndCommissionUSD]) != 0
				OR SUM([TaxUSD]) != 0
				OR SUM([ExternalCedeTaxUSD]) != 0
				OR SUM([MiscellaneousExpensesUSD]) != 0
				
			SET @vn_rows_processed = @vn_rows_processed + @@ROWCOUNT

	
			INSERT INTO [amlg].[fctEarnings] WITH (TABLOCK)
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
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[RiskCodeKey],
					[InternalCessionPercent],
				
					[UnearnedGrossWrittenPremiumOrig],
					[DeferredAcquisitionCostOrig],
					[ExternalCedeUnearnedGrossWrittenPremiumOrig],
					[ExternalCedeDeferredAcquisitionCostOrig],
				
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
				@intAuditKey,
				[DataSourceKey],
				ap.[src_Code],
				[PolicyContractKey],
				[YearKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				ap.[AccountingDateKey],
				@TodayDateKey,
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent],
			
				SUM([UnearnedGrossWrittenPremiumCurrentUSD]/xr.[ExchangeRate]) [UnearnedGrossWrittenPremiumOrig],
				SUM([DeferredAcquisitionCostCurrentUSD]/xr.[ExchangeRate]) [DeferredAcquisitionCostOrig],
				SUM([ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD]/xr.[ExchangeRate]) [ExternalCedeUnearnedGrossWrittenPremiumOrig],
				SUM([ExternalCedeDeferredAcquisitionCostCurrentUSD]/xr.[ExchangeRate]) [ExternalCedeDeferredAcquisitionCostOrig],
			
				ISNULL(SUM([GrossWrittenPremiumUSD]),0) + ISNULL(SUM([UnearnedGrossWrittenPremiumUSD]),0) [EarnedGrossWrittenPremiumUSD],
				SUM([UnearnedGrossWrittenPremiumUSD]) [UnearnedGrossWrittenPremiumUSD],
				ISNULL(SUM([BrokerageAndCommissionUSD]),0)-ISNULL(SUM([MiscellaneousExpensesUSD]),0)-ISNULL(SUM([TaxUSD]),0) + ISNULL(SUM([DeferredAcquisitionCostUSD]),0) [IncurredAcquisitionCostUSD],
				SUM([DeferredAcquisitionCostUSD]) [DeferredAcquisitionCostUSD],
				ISNULL(SUM([GrossWrittenPremiumUSD]),0) + ISNULL(SUM([UnearnedGrossWrittenPremiumUSD]),0) + ISNULL(SUM([BrokerageAndCommissionUSD]),0)-ISNULL(SUM([MiscellaneousExpensesUSD]),0)-ISNULL(SUM([TaxUSD]),0) + ISNULL(SUM([DeferredAcquisitionCostUSD]),0) [EarnedNetWrittenPremiumUSD],
				ISNULL(SUM([UnearnedGrossWrittenPremiumUSD]),0) + ISNULL(SUM([DeferredAcquisitionCostUSD]),0) [UnearnedNetWrittenPremiumUSD],
				ISNULL(SUM([ExternalCedeGrossWrittenPremiumUSD]),0) + ISNULL(SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]),0) [ExternalCedeEarnedGrossWrittenPremiumUSD],
				SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
				ISNULL(SUM([InternalCedeGrossWrittenPremiumUSD]),0) + ISNULL(SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]),0) [InternalCedeEarnedGrossWrittenPremiumUSD],
				SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]) [InternalCedeUnearnedGrossWrittenPremiumUSD],
				ISNULL(SUM([ExternalCedeBrokerageAndCommissionUSD]),0) + ISNULL(SUM([ExternalCedeDeferredAcquisitionCostUSD]),0) [ExternalCedeIncurredAcquisitionCostUSD],
				SUM([ExternalCedeDeferredAcquisitionCostUSD]) [ExternalCedeDeferredAcquisitionCostUSD],
				ISNULL(SUM([InternalCedeBrokerageAndCommissionUSD]),0) + ISNULL(SUM([InternalCedeDeferredAcquisitionCostUSD]),0) [InternalCedeIncurredAcquisitionCostUSD],
				SUM([InternalCedeDeferredAcquisitionCostUSD]) [InternalCedeDeferredAcquisitionCostUSD],
				SUM([InternalCedeDeferredAcquisitionCostUSD]) * .5 [DeferredAcquisitionCostCedingCommissionUSD],
				(ISNULL(SUM([InternalCedeBrokerageAndCommissionUSD]),0) + ISNULL(SUM([InternalCedeDeferredAcquisitionCostUSD]),0)) *.5  [IncurredAcquisitionCostCedingCommissionUSD],
				SUM([InternalCedeDeferredAcquisitionCostUSD]) * .5 [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				(ISNULL(SUM([InternalCedeBrokerageAndCommissionUSD]),0) + ISNULL(SUM([InternalCedeDeferredAcquisitionCostUSD]),0)) *.5 [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			FROM	[tmpdb].[AutomatedAdjustmentsPivot] ap
			JOIN	[amlg].[dimDate] accdt ON accdt.[DateKey] = ap.[AccountingDateKey]
			JOIN	[amlg].[dimDate] xrdt ON accdt.[MonthPeriodStart] = xrdt.[Date]
			JOIN	[amlg].[fctExchangeRate] xr ON xr.[AccountingDateKey] = xrdt.[DateKey] AND xr.[CurrencyKey] = ap.[OriginalCurrencyKey]
			GROUP BY 
				[DataSourceKey],
				ap.[src_Code],
				[PolicyContractKey],
				[YearKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				ap.[AccountingDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent]
			HAVING SUM([GrossWrittenPremiumUSD]) != 0
				OR SUM([UnearnedGrossWrittenPremiumUSD]) != 0
				OR SUM([UnearnedGrossWrittenPremiumCurrentUSD]) != 0
				OR SUM([BrokerageAndCommissionUSD]) != 0
				OR SUM([MiscellaneousExpensesUSD]) != 0
				OR SUM([TaxUSD]) != 0
				OR SUM([DeferredAcquisitionCostUSD]) != 0
				OR SUM([DeferredAcquisitionCostCurrentUSD]) != 0
				OR SUM([ExternalCedeGrossWrittenPremiumUSD]) != 0
				OR SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]) != 0
				OR SUM([ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD]) != 0
				OR SUM([ExternalCedeBrokerageAndCommissionUSD]) != 0
				OR SUM([ExternalCedeDeferredAcquisitionCostUSD]) != 0
				OR SUM([ExternalCedeDeferredAcquisitionCostCurrentUSD]) != 0
				OR SUM([InternalCedeGrossWrittenPremiumUSD]) != 0
				OR SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]) != 0
				OR SUM([InternalCedeBrokerageAndCommissionUSD]) != 0
				OR SUM([InternalCedeDeferredAcquisitionCostUSD]) != 0
					
			SET @vn_rows_processed = @vn_rows_processed + @@ROWCOUNT

			INSERT INTO [amlg].[fctClaim] WITH (TABLOCK)
			( 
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
				/*[ClaimsPaidOrig],
				[ClaimsPaidExcLAEOrig],
				[LAEPaidOrig],
				[ExternalCedeClaimsPaidOrig],
				[ExternalCedeClaimsPaidExcLAEOrig],
				[ExternalCedeLAEPaidOrig],
				[InternalCedeClaimsPaidOrig],
				[InternalCedeClaimsPaidExcLAEOrig],
				[InternalCedeLAEPaidOrig],
				*/[ClaimsPaidUSD],
				[ClaimsPaidExcLAEUSD],
				[LAEPaidUSD],
				[ExternalCedeClaimsPaidUSD],
				[ExternalCedeClaimsPaidExcLAEUSD],
				[ExternalCedeLAEPaidUSD],
				[InternalCedeClaimsPaidUSD],
				[InternalCedeClaimsPaidExcLAEUSD],
				[InternalCedeLAEPaidUSD],
				[OutstandingClaimsOrig],
				[OutstandingClaimsExcLAEOrig],
				[OutstandingLAEOrig],
				[ExternalCedeOutstandingClaimsOrig],
				[ExternalCedeOutstandingClaimsExcLAEOrig],
				[ExternalCedeOutstandingLAEOrig],
				/*[InternalCedeOutstandingClaimsOrig],
				[InternalCedeOutstandingClaimsExcLAEOrig],
				[InternalCedeOutstandingLAEOrig],
				*/[OutstandingClaimsUSD],
				[OutstandingClaimsExcLAEUSD],
				[OutstandingLAEUSD],
				[ExternalCedeOutstandingClaimsUSD],
				[ExternalCedeOutstandingClaimsExcLAEUSD],
				[ExternalCedeOutstandingLAEUSD],
				[InternalCedeOutstandingClaimsUSD],
				[InternalCedeOutstandingClaimsExcLAEUSD],
				[InternalCedeOutstandingLAEUSD],
				[ClaimsHandlingChargeUSD],
				[ClaimsHandlingChargeOrig]
			)
			SELECT 
				@intAuditKey,
				[DataSourceKey],
				ap.[src_Code],
				[PolicyContractKey],
				[YearKey],
				-1 [ClaimDetailKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				ap.[AccountingDateKey],
				@TodayDateKey,
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent],
				/*SUM([ClaimsPaidOrig]) [ClaimsPaidOrig],
				SUM([ClaimsPaidExcLAEOrig]) [ClaimsPaidExcLAEOrig],
				SUM([LAEPaidOrig]) [LAEPaidOrig],
				SUM([ExternalCedeClaimsPaidOrig]) [ExternalCedeClaimsPaidOrig],
				SUM([ExternalCedeClaimsPaidExcLAEOrig]) [ExternalCedeClaimsPaidExcLAEOrig],
				SUM([ExternalCedeLAEPaidOrig]) [ExternalCedeLAEPaidOrig],
				SUM([InternalCedeClaimsPaidOrig]) [InternalCedeClaimsPaidOrig],
				SUM([InternalCedeClaimsPaidExcLAEOrig]) [InternalCedeClaimsPaidExcLAEOrig],
				SUM([InternalCedeLAEPaidOrig]) [InternalCedeLAEPaidOrig],
				*/ISNULL(SUM([ClaimsPaidExcLAEUSD]),0)+ISNULL(SUM([LAEPaidUSD]),0) [ClaimsPaidUSD],
				SUM([ClaimsPaidExcLAEUSD]) [ClaimsPaidExcLAEUSD],
				SUM([LAEPaidUSD]) [LAEPaidUSD],
				ISNULL(SUM([ExternalCedeClaimsPaidExcLAEUSD]),0)+ISNULL(SUM([ExternalCedeLAEPaidUSD]),0) [ExternalCedeClaimsPaidUSD],
				SUM([ExternalCedeClaimsPaidExcLAEUSD]) [ExternalCedeClaimsPaidExcLAEUSD],
				SUM([ExternalCedeLAEPaidUSD]) [ExternalCedeLAEPaidUSD],
				ISNULL(SUM([InternalCedeClaimsPaidExcLAEUSD]),0)+ISNULL(SUM([InternalCedeLAEPaidUSD]),0) [InternalCedeClaimsPaidUSD],
				SUM([InternalCedeClaimsPaidExcLAEUSD]) [InternalCedeClaimsPaidExcLAEUSD],
				SUM([InternalCedeLAEPaidUSD]) [InternalCedeLAEPaidUSD],
				SUM((ISNULL([OutstandingClaimsExcLAECurrentUSD],0)+ISNULL([OutstandingLAECurrentUSD],0))/xr.[ExchangeRate]) [OutstandingClaimsOrig],
				SUM([OutstandingClaimsExcLAECurrentUSD]/xr.[ExchangeRate]) [OutstandingClaimsExcLAEOrig],
				SUM([OutstandingLAECurrentUSD]/xr.[ExchangeRate]) [OutstandingLAEOrig],
				SUM((ISNULL([ExternalCedeOutstandingClaimsExcLAECurrentUSD],0)+ISNULL([ExternalCedeOutstandingLAECurrentUSD],0))/xr.[ExchangeRate]) [ExternalCedeOutstandingClaimsOrig],
				SUM([ExternalCedeOutstandingClaimsExcLAECurrentUSD]/xr.[ExchangeRate]) [ExternalCedeOutstandingClaimsExcLAEOrig],
				SUM([ExternalCedeOutstandingLAECurrentUSD]/xr.[ExchangeRate]) [ExternalCedeOutstandingLAEOrig],
				/*SUM([InternalCedeOutstandingClaimsOrig]) [InternalCedeOutstandingClaimsOrig],
				SUM([InternalCedeOutstandingClaimsExcLAEOrig]) [InternalCedeOutstandingClaimsExcLAEOrig],
				SUM([InternalCedeOutstandingLAEOrig]) [InternalCedeOutstandingLAEOrig],
				*/ISNULL(SUM([OutstandingClaimsExcLAEUSD]),0)+ISNULL(SUM([OutstandingLAEUSD]),0) [OutstandingClaimsUSD],
				SUM([OutstandingClaimsExcLAEUSD]) [OutstandingClaimsExcLAEUSD],
				SUM([OutstandingLAEUSD]) [OutstandingLAEUSD],
				ISNULL(SUM([ExternalCedeOutstandingClaimsExcLAEUSD]),0)+ISNULL(SUM([ExternalCedeOutstandingLAEUSD]),0) [ExternalCedeOutstandingClaimsUSD],
				SUM([ExternalCedeOutstandingClaimsExcLAEUSD]) [ExternalCedeOutstandingClaimsExcLAEUSD],
				SUM([ExternalCedeOutstandingLAEUSD]) [ExternalCedeOutstandingLAEUSD],
				ISNULL(SUM([InternalCedeOutstandingClaimsExcLAEUSD]),0)+ISNULL(SUM([InternalCedeOutstandingLAEUSD]),0) [InternalCedeOutstandingClaimsUSD],
				SUM([InternalCedeOutstandingClaimsExcLAEUSD]) [InternalCedeOutstandingClaimsExcLAEUSD],
				SUM([InternalCedeOutstandingLAEUSD]) [InternalCedeOutstandingLAEUSD],
				SUM([ap].[ClaimsHandlingChargeUSD]) [ClaimsHandlingChargeUSD],
				SUM([ClaimsHandlingChargeUSD]/xr.[ExchangeRate]) [ClaimsHandlingChargeOrig]
			FROM	[tmpdb].[AutomatedAdjustmentsPivot] ap
			JOIN	[amlg].[dimDate] accdt ON accdt.[DateKey] = ap.[AccountingDateKey]
			JOIN	[amlg].[dimDate] xrdt ON accdt.[MonthPeriodStart] = xrdt.[Date]
			JOIN	[amlg].[fctExchangeRate] xr ON xr.[AccountingDateKey] = xrdt.[DateKey] AND xr.[CurrencyKey] = ap.[OriginalCurrencyKey]
			GROUP BY ap.[src_Code],
				[DataSourceKey],
				[PolicyContractKey],
				[YearKey],
		--		[ClaimDetailKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				ap.[AccountingDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent]
			HAVING /*SUM([ClaimsPaidExcLAEOrig]) != 0
				OR SUM([LAEPaidOrig]) != 0
				OR SUM([ExternalCedeClaimsPaidExcLAEOrig]) != 0
				OR SUM([ExternalCedeLAEPaidOrig]) != 0
				OR SUM([InternalCedeClaimsPaidExcLAEOrig]) != 0
				OR SUM([InternalCedeLAEPaidOrig]) != 0
				OR */SUM([ClaimsPaidExcLAEUSD]) != 0
				OR SUM([LAEPaidUSD]) != 0
				OR SUM([ExternalCedeClaimsPaidExcLAEUSD]) != 0
				OR SUM([ExternalCedeLAEPaidUSD]) != 0
				OR SUM([InternalCedeClaimsPaidExcLAEUSD]) != 0
				OR SUM([InternalCedeLAEPaidUSD]) != 0
				/*OR SUM([OutstandingClaimsExcLAEOrig]) != 0
				OR SUM([OutstandingLAEOrig]) != 0
				OR SUM([ExternalCedeOutstandingClaimsExcLAEOrig]) != 0
				OR SUM([ExternalCedeOutstandingLAEOrig]) != 0
				OR SUM([InternalCedeOutstandingClaimsExcLAEOrig]) != 0
				OR SUM([InternalCedeOutstandingLAEOrig]) != 0
				*/OR SUM([OutstandingClaimsExcLAEUSD]) != 0
				OR SUM([OutstandingLAEUSD]) != 0
				OR SUM([ExternalCedeOutstandingClaimsExcLAEUSD]) != 0
				OR SUM([ExternalCedeOutstandingLAEUSD]) != 0
				OR SUM([InternalCedeOutstandingClaimsExcLAEUSD]) != 0
				OR SUM([InternalCedeOutstandingLAEUSD]) != 0
				OR SUM([OutstandingClaimsExcLAECurrentUSD]) != 0
				OR SUM([OutstandingLAECurrentUSD]) != 0
				OR SUM([ExternalCedeOutstandingClaimsExcLAECurrentUSD]) != 0
				OR SUM([ExternalCedeOutstandingLAECurrentUSD]) != 0
				OR SUM([ap].[ClaimsHandlingChargeUSD]) != 0
				
			SET @vn_rows_processed = @vn_rows_processed + @@ROWCOUNT

					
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
					[GrossIBNRExcMajorLossUSD],
					[GrossIBNRUSD],
					[GrossIBNROrig],
					[ExternalCedeIBNRExcMajorLossUSD],
					[ExternalCedeIBNRUSD],
					[ExternalCedeIBNROrig],
					[InternalCedeIBNRExcMajorLossUSD],
					[InternalCedeIBNRUSD],
					[ULAEReserveUSD],
					[ULAEReserveOrig],
					[InternalCedeULAEReserveUSD]
				)
			SELECT 
					@intAuditKey,
					[DataSourceKey],
					[PolicyContractKey],
					[YearKey],
					[OriginalCurrencyKey],
					[OrganisationKey],
					[LedgerCodeKey],
					[SolvencyClassKey],
					ap.[AccountingDateKey],
					@TodayDateKey,
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[RiskCodeKey],
					[InternalCessionPercent],
					SUM([GrossIBNRUSD]) [GrossIBNRExcMajorLossUSD],
					SUM([GrossIBNRUSD]) [GrossIBNRUSD],
					SUM([GrossIBNRCurrentUSD]/xr.[ExchangeRate]) [GrossIBNROrig],
					SUM([ExternalCedeIBNRUSD]) [ExternalCedeIBNRExcMajorLossUSD],
					SUM([ExternalCedeIBNRUSD]) [ExternalCedeIBNRUSD],
					SUM([ExternalCedeIBNRCurrentUSD]/xr.[ExchangeRate]) [ExternalCedeIBNRCurrentUSD],
					SUM([InternalCedeIBNRUSD]) [InternalCedeIBNRExcMajorLossUSD],
					SUM([InternalCedeIBNRUSD]) [InternalCedeIBNRUSD],
					SUM([ULAEReserveUSD]) [ULAEReserveUSD],
					SUM([ULAEReserveCurrentUSD]/xr.[ExchangeRate]) [ULAEReserveOrig],
					SUM([InternalCedeULAEReserveUSD]) [InternalCedeULAEReserveUSD]
			FROM	[tmpdb].[AutomatedAdjustmentsPivot] ap
			JOIN	[amlg].[dimDate] accdt ON accdt.[DateKey] = ap.[AccountingDateKey]
			JOIN	[amlg].[dimDate] xrdt ON accdt.[MonthPeriodStart] = xrdt.[Date]
			JOIN	[amlg].[fctExchangeRate] xr ON xr.[AccountingDateKey] = xrdt.[DateKey] AND xr.[CurrencyKey] = ap.[OriginalCurrencyKey]
			GROUP BY [DataSourceKey],
					[PolicyContractKey],
					[YearKey],
					[OriginalCurrencyKey],
					[OrganisationKey],
					[LedgerCodeKey],
					[SolvencyClassKey],
					ap.[AccountingDateKey],
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[RiskCodeKey],
					[InternalCessionPercent]
			HAVING	ISNULL(SUM([GrossIBNRUSD]), 0) !=0
			OR		ISNULL(SUM([GrossIBNRCurrentUSD]), 0) !=0
			OR		ISNULL(SUM([ExternalCedeIBNRUSD]), 0) !=0
			OR		ISNULL(SUM([ExternalCedeIBNRCurrentUSD]), 0) !=0
			OR		ISNULL(SUM([InternalCedeIBNRUSD]), 0) !=0
			OR		ISNULL(SUM([ULAEReserveUSD]), 0) !=0
			OR		ISNULL(SUM([ULAEReserveCurrentUSD]), 0) !=0
			OR		ISNULL(SUM([InternalCedeULAEReserveUSD]), 0) !=0
				
			SET @vn_rows_processed = @vn_rows_processed + @@ROWCOUNT
		END


		--------------------------------------------------------------------------------------------
		/*Gather info for etl_controller*/
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
											@vn_max_event_id)                                                      

		/*Update etl_controller:*/
                       
		EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id,
			@ps_parameter = @vchJurisdictionCode
							
	--COMMIT TRANSACTION
  
END TRY

BEGIN CATCH
        
    /*IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END
	*/
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();
                
	/*Update etl_controller:*/
    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id,
		@ps_parameter = @vchJurisdictionCode
            
	/*Log error in error_log table */
    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'
			
	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH

