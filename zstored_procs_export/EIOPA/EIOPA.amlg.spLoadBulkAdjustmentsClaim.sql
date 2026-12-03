-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadBulkAdjustmentsClaim


CREATE PROCEDURE [amlg].[spLoadBulkAdjustmentsClaim]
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
				@DataSourceKey INT = 3 
	

		SELECT	@intAuditKey [InsertAuditKey],
				@DataSourceKey [DataSourceKey],
				ba.[Adjustment Description] [src_Code],
				edw.[PolicyContractKey],
				edw.[YearKey],
				edw.[ClaimDetailKey],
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
				CONVERT(DECIMAL(18,4), (ba.[ClaimsPaidExcLAEUSD]*at.d_c*edw.[ClaimsPaidExcLAEUSD])/NULLIF(edw_agg.[ClaimsPaidExcLAEUSD],0)) [ClaimsPaidExcLAEUSD],
				CONVERT(DECIMAL(18,4), (ba.[ExternalCedeClaimsPaidExcLAEUSD]*at.d_c*edw.[ExternalCedeClaimsPaidExcLAEUSD])/NULLIF(edw_agg.[ExternalCedeClaimsPaidExcLAEUSD],0)) [ExternalCedeClaimsPaidExcLAEUSD],
				CONVERT(DECIMAL(18,4), (ba.[InternalCedeClaimsPaidExcLAEUSD]*at.d_c*edw.[InternalCedeClaimsPaidExcLAEUSD])/NULLIF(edw_agg.[InternalCedeClaimsPaidExcLAEUSD],0)) [InternalCedeClaimsPaidExcLAEUSD],
				CONVERT(DECIMAL(18,4), (ba.[LAEPaidUSD]*at.d_c*edw.[LAEPaidUSD])/NULLIF(edw_agg.[LAEPaidUSD],0)) [LAEPaidUSD],
				CONVERT(DECIMAL(18,4), (ba.[ExternalCedeLAEPaidUSD]*at.d_c*edw.[ExternalCedeLAEPaidUSD])/NULLIF(edw_agg.[ExternalCedeLAEPaidUSD],0)) [ExternalCedeLAEPaidUSD],
				CONVERT(DECIMAL(18,4), (ba.[InternalCedeLAEPaidUSD]*at.d_c*edw.[InternalCedeLAEPaidUSD])/NULLIF(edw_agg.[InternalCedeLAEPaidUSD],0)) [InternalCedeLAEPaidUSD],
				CONVERT(DECIMAL(18,4), ((ba.[OutstandingClaimsExcLAECurrentUSD]/xr.[ExchangeRate])*at.d_c*edw.[OutstandingClaimsExcLAEUSD])/NULLIF(edw_agg.[OutstandingClaimsExcLAEUSD],0)) [OutstandingClaimsExcLAEOrig],
				CONVERT(DECIMAL(18,4), ((ba.[ExternalCedeOutstandingClaimsExcLAECurrentUSD]/xr.[ExchangeRate])*at.d_c*edw.[ExternalCedeOutstandingClaimsExcLAEUSD])/NULLIF(edw_agg.[ExternalCedeOutstandingClaimsExcLAEUSD],0)) [ExternalCedeOutstandingClaimsExcLAEOrig],
				CONVERT(DECIMAL(18,4), ((ba.[OutstandingLAECurrentUSD]/xr.[ExchangeRate])*at.d_c*edw.[OutstandingLAEUSD])/NULLIF(edw_agg.[OutstandingLAEUSD],0)) [OutstandingLAEOrig],
				CONVERT(DECIMAL(18,4), ((ba.[ExternalCedeOutstandingLAECurrentUSD]/xr.[ExchangeRate])*at.d_c*edw.[ExternalCedeOutstandingLAEUSD])/NULLIF(edw_agg.[ExternalCedeOutstandingLAEUSD],0)) [ExternalCedeOutstandingLAEOrig],
				CONVERT(DECIMAL(18,4), (ba.[OutstandingClaimsExcLAEUSD]*at.d_c*edw.[OutstandingClaimsExcLAEUSD])/NULLIF(edw_agg.[OutstandingClaimsExcLAEUSD],0)) [OutstandingClaimsExcLAEUSD],
				CONVERT(DECIMAL(18,4), (ba.[ExternalCedeOutstandingClaimsExcLAEUSD]*at.d_c*edw.[ExternalCedeOutstandingClaimsExcLAEUSD])/NULLIF(edw_agg.[ExternalCedeOutstandingClaimsExcLAEUSD],0)) [ExternalCedeOutstandingClaimsExcLAEUSD],
				CONVERT(DECIMAL(18,4), (ba.[InternalCedeOutstandingClaimsExcLAEUSD]*at.d_c*edw.[InternalCedeOutstandingClaimsExcLAEUSD])/NULLIF(edw_agg.[InternalCedeOutstandingClaimsExcLAEUSD],0)) [InternalCedeOutstandingClaimsExcLAEUSD],
				CONVERT(DECIMAL(18,4), (ba.[OutstandingLAEUSD]*at.d_c*edw.[OutstandingLAEUSD])/NULLIF(edw_agg.[OutstandingLAEUSD],0)) [OutstandingLAEUSD],
				CONVERT(DECIMAL(18,4), (ba.[ExternalCedeOutstandingLAEUSD]*at.d_c*edw.[ExternalCedeOutstandingLAEUSD])/NULLIF(edw_agg.[ExternalCedeOutstandingLAEUSD],0)) [ExternalCedeOutstandingLAEUSD],
				CONVERT(DECIMAL(18,4), (ba.[InternalCedeOutstandingLAEUSD]*at.d_c*edw.[InternalCedeOutstandingLAEUSD])/NULLIF(edw_agg.[InternalCedeOutstandingLAEUSD],0)) [InternalCedeOutstandingLAEUSD]
		INTO	#tmpClaim
		FROM	stg.BulkAdjustment ba
		JOIN	
		(	--For reversing adjusmtments we want to insert a second transaction in the subsequent period with the reverse sign so as to net back to zero
			SELECT 'Reverse' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
			UNION ALL
			SELECT 'Reverse' AS AdjType, 1 AS PeriodShift, -1.0 AS d_c
			UNION ALL
			SELECT 'Static' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
		) at ON at.AdjType = ba.[Reversing Static]
		JOIN [amlg].[dimDate] accdt ON DATEADD(month, at.PeriodShift, CONVERT(DATETIME, [Period] + '/01')) = accdt.[Date] 
		JOIN
		(	--Find the sum of each measure at the grain of the adjustmnet
			SELECT		lc.[L01],
						lc.[L03],
						accdt.[YearCode],
						SUM([ClaimsPaidExcLAEUSD]) [ClaimsPaidExcLAEUSD],
						SUM([ExternalCedeClaimsPaidExcLAEUSD]) [ExternalCedeClaimsPaidExcLAEUSD],
						SUM([InternalCedeClaimsPaidExcLAEUSD]) [InternalCedeClaimsPaidExcLAEUSD],
						SUM([LAEPaidUSD]) [LAEPaidUSD],
						SUM([ExternalCedeLAEPaidUSD]) [ExternalCedeLAEPaidUSD],
						SUM([InternalCedeLAEPaidUSD]) [InternalCedeLAEPaidUSD],
						SUM([OutstandingClaimsExcLAEUSD]) [OutstandingClaimsExcLAEUSD],
						SUM([ExternalCedeOutstandingClaimsExcLAEUSD]) [ExternalCedeOutstandingClaimsExcLAEUSD],
						SUM([InternalCedeOutstandingClaimsExcLAEUSD]) [InternalCedeOutstandingClaimsExcLAEUSD],
						SUM([OutstandingLAEUSD]) [OutstandingLAEUSD],
						SUM([ExternalCedeOutstandingLAEUSD]) [ExternalCedeOutstandingLAEUSD],
						SUM([InternalCedeOutstandingLAEUSD]) [InternalCedeOutstandingLAEUSD],
						SUM([OutstandingClaimsExcLAEOrig]) [OutstandingClaimsExcLAEOrig],
						SUM([ExternalCedeOutstandingClaimsExcLAEOrig]) [ExternalCedeOutstandingClaimsExcLAEOrig],
						SUM([InternalCedeOutstandingClaimsExcLAEOrig]) [InternalCedeOutstandingClaimsExcLAEOrig],
						SUM([OutstandingLAEOrig]) [OutstandingLAEOrig],
						SUM([ExternalCedeOutstandingLAEOrig]) [ExternalCedeOutstandingLAEOrig],
						SUM([InternalCedeOutstandingLAEOrig]) [InternalCedeOutstandingLAEOrig]
			FROM		[amlg].[fctClaim] clm
			JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = clm.[LedgerCodeKey]
			JOIN		[amlg].[dimJurisdiction] jur ON lc.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN		[amlg].[dimDate] accdt ON accdt.[DateKey] = clm.[AccountingDateKey]
			JOIN		[amlg].[dimDataSource] ds ON ds.DataSourceKey = clm.DataSourceKey AND ds.[DataSourceName] = 'EDW'
			WHERE		clm.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			GROUP BY	lc.[L01],
						lc.[L03],
						accdt.[YearCode]			
			) edw_agg ON edw_agg.[L01] = ba.[L01]
					AND	 edw_agg.[L03] = ba.[L03]
					AND	 edw_agg.[YearCode] = accdt.[YearCode]
		JOIN
		(	--get the sum of each measure at the grain we are looking to allocate to
			SELECT		lc.[L01],
						lc.[L03],
						accdt.[YearCode],
						clm.[EdwDateKey],
						clm.[PolicyContractKey],
						clm.[YearKey],
						clm.[ClaimDetailKey],
						clm.[OriginalCurrencyKey],
						clm.[OrganisationKey],
						clm.[LedgerCodeKey],
						clm.[SolvencyClassKey],
						clm.[ParticipantKey],
						clm.[SolvencyLocationKey],
						clm.[SCRLocationKey],
						clm.[RiskCodeKey],
						SUM([ClaimsPaidExcLAEUSD]) [ClaimsPaidExcLAEUSD],
						SUM([ExternalCedeClaimsPaidExcLAEUSD]) [ExternalCedeClaimsPaidExcLAEUSD],
						SUM([InternalCedeClaimsPaidExcLAEUSD]) [InternalCedeClaimsPaidExcLAEUSD],
						SUM([LAEPaidUSD]) [LAEPaidUSD],
						SUM([ExternalCedeLAEPaidUSD]) [ExternalCedeLAEPaidUSD],
						SUM([InternalCedeLAEPaidUSD]) [InternalCedeLAEPaidUSD],
						SUM([OutstandingClaimsExcLAEUSD]) [OutstandingClaimsExcLAEUSD],
						SUM([ExternalCedeOutstandingClaimsExcLAEUSD]) [ExternalCedeOutstandingClaimsExcLAEUSD],
						SUM([InternalCedeOutstandingClaimsExcLAEUSD]) [InternalCedeOutstandingClaimsExcLAEUSD],
						SUM([OutstandingLAEUSD]) [OutstandingLAEUSD],
						SUM([ExternalCedeOutstandingLAEUSD]) [ExternalCedeOutstandingLAEUSD],
						SUM([InternalCedeOutstandingLAEUSD]) [InternalCedeOutstandingLAEUSD],
						SUM([OutstandingClaimsExcLAEOrig]) [OutstandingClaimsExcLAEOrig],
						SUM([ExternalCedeOutstandingClaimsExcLAEOrig]) [ExternalCedeOutstandingClaimsExcLAEOrig],
						SUM([InternalCedeOutstandingClaimsExcLAEOrig]) [InternalCedeOutstandingClaimsExcLAEOrig],
						SUM([OutstandingLAEOrig]) [OutstandingLAEOrig],
						SUM([ExternalCedeOutstandingLAEOrig]) [ExternalCedeOutstandingLAEOrig],
						SUM([InternalCedeOutstandingLAEOrig]) [InternalCedeOutstandingLAEOrig]
			FROM		[amlg].[fctClaim] clm
			JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = clm.[LedgerCodeKey]
			JOIN		[amlg].[dimJurisdiction] jur ON lc.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN		[amlg].[dimDate] accdt ON accdt.[DateKey] = clm.[AccountingDateKey]
			JOIN		[amlg].[dimDataSource] ds ON ds.DataSourceKey = clm.DataSourceKey AND ds.[DataSourceName] = 'EDW'
			WHERE		clm.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			GROUP BY	lc.[L01],
						lc.[L03],
						accdt.[YearCode],
						clm.[EdwDateKey],
						clm.[PolicyContractKey],
						clm.[YearKey],
						clm.[ClaimDetailKey],
						clm.[OriginalCurrencyKey],
						clm.[OrganisationKey],
						clm.[LedgerCodeKey],
						clm.[SolvencyClassKey],
						clm.[ParticipantKey],
						clm.[SolvencyLocationKey],
						clm.[SCRLocationKey],
						clm.[RiskCodeKey]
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
			--to calculate a delta we will subtract the previous position from the new calculated position
			INSERT INTO #tmpClaim WITH (TABLOCK)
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
				--[ClaimsPaidOrig],
				--[ClaimsPaidExcLAEOrig],
				--[LAEPaidOrig],
				--[ClaimsPaidUSD],
				[ClaimsPaidExcLAEUSD],
				[LAEPaidUSD],
				--[ExternalCedeClaimsPaidUSD],
				[ExternalCedeClaimsPaidExcLAEUSD],
				[ExternalCedeLAEPaidUSD],
				--[InternalCedeClaimsPaidUSD],
				[InternalCedeClaimsPaidExcLAEUSD],
				[InternalCedeLAEPaidUSD],
				--[OutstandingClaimsOrig],
				[OutstandingClaimsExcLAEOrig],
				[OutstandingLAEOrig],
				--[ExternalCedeOutstandingClaimsOrig],
				[ExternalCedeOutstandingClaimsExcLAEOrig],
				[ExternalCedeOutstandingLAEOrig],
				--[OutstandingClaimsUSD],
				[OutstandingClaimsExcLAEUSD],
				[OutstandingLAEUSD],
				--[ExternalCedeOutstandingClaimsUSD],
				[ExternalCedeOutstandingClaimsExcLAEUSD],
				[ExternalCedeOutstandingLAEUSD],
				--[InternalCedeOutstandingClaimsUSD],
				[InternalCedeOutstandingClaimsExcLAEUSD],
				[InternalCedeOutstandingLAEUSD]
			)
			SELECT 
				@intAuditKey [InsertAuditKey],
				clm.[DataSourceKey],
				clm.[src_Code],
				clm.[PolicyContractKey],
				clm.[YearKey],
				clm.[ClaimDetailKey],
				clm.[OriginalCurrencyKey],
				clm.[OrganisationKey],
				clm.[LedgerCodeKey],
				clm.[SolvencyClassKey],
				clm.[AccountingDateKey],
				clm.[EdwDateKey],
				clm.[ParticipantKey],
				clm.[SolvencyLocationKey],
				clm.[SCRLocationKey],
				clm.[RiskCodeKey],
				--[ClaimsPaidOrig] *-1,
				--[ClaimsPaidExcLAEOrig] *-1,
				--[LAEPaidOrig] *-1,
				--[ClaimsPaidUSD] *-1,
				[ClaimsPaidExcLAEUSD] *-1,
				[LAEPaidUSD] *-1,
				--[ExternalCedeClaimsPaidUSD] *-1,
				[ExternalCedeClaimsPaidExcLAEUSD] *-1,
				[ExternalCedeLAEPaidUSD] *-1,
				--[InternalCedeClaimsPaidUSD] *-1,
				[InternalCedeClaimsPaidExcLAEUSD] *-1,
				[InternalCedeLAEPaidUSD] *-1,
				--[OutstandingClaimsOrig] *-1,
				[OutstandingClaimsExcLAEOrig] *-1,
				[OutstandingLAEOrig] *-1,
				--[ExternalCedeOutstandingClaimsOrig] *-1,
				[ExternalCedeOutstandingClaimsExcLAEOrig] *-1,
				[ExternalCedeOutstandingLAEOrig] *-1,
				--[OutstandingClaimsUSD] *-1,
				[OutstandingClaimsExcLAEUSD] *-1,
				[OutstandingLAEUSD] *-1,
				--[ExternalCedeOutstandingClaimsUSD] *-1,
				[ExternalCedeOutstandingClaimsExcLAEUSD] *-1,
				[ExternalCedeOutstandingLAEUSD] *-1,
				--[InternalCedeOutstandingClaimsUSD] *-1,
				[InternalCedeOutstandingClaimsExcLAEUSD] *-1,
				[InternalCedeOutstandingLAEUSD] *-1
			FROM	[amlg].[fctClaim] clm
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = clm.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	clm.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			AND		clm.[DataSourceKey] = @DataSourceKey
		END
		ELSE
		BEGIN
			--alternatively we can just clear out the old data
			DELETE	clm
			FROM	[amlg].[fctClaim] clm
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = clm.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	clm.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			AND		clm.[DataSourceKey] = @DataSourceKey
		END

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
				[ClaimsPaidUSD],
				[ExternalCedeClaimsPaidUSD],
				[InternalCedeClaimsPaidUSD],
				[ClaimsPaidExcLAEUSD],
				[ExternalCedeClaimsPaidExcLAEUSD],
				[InternalCedeClaimsPaidExcLAEUSD],
				[LAEPaidUSD],
				[ExternalCedeLAEPaidUSD],
				[InternalCedeLAEPaidUSD],
				[OutstandingClaimsOrig],
				[ExternalCedeOutstandingClaimsOrig],
				[OutstandingClaimsExcLAEOrig],
				[ExternalCedeOutstandingClaimsExcLAEOrig],
				[OutstandingLAEOrig],
				[ExternalCedeOutstandingLAEOrig],
				[OutstandingClaimsUSD],
				[ExternalCedeOutstandingClaimsUSD],
				[InternalCedeOutstandingClaimsUSD],
				[OutstandingClaimsExcLAEUSD],
				[ExternalCedeOutstandingClaimsExcLAEUSD],
				[InternalCedeOutstandingClaimsExcLAEUSD],
				[OutstandingLAEUSD],
				[ExternalCedeOutstandingLAEUSD],
				[InternalCedeOutstandingLAEUSD]
			)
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
				SUM(ISNULL([ClaimsPaidExcLAEUSD],0)+ISNULL([LAEPaidUSD],0)) [ClaimsPaidUSD],
				SUM(ISNULL([ExternalCedeClaimsPaidExcLAEUSD],0)+ISNULL([ExternalCedeLAEPaidUSD],0)) [ExternalCedeClaimsPaidUSD],
				SUM(ISNULL([InternalCedeClaimsPaidExcLAEUSD],0)+ISNULL([InternalCedeLAEPaidUSD],0)) [InternalCedeClaimsPaidUSD],
				SUM([ClaimsPaidExcLAEUSD]) [ClaimsPaidExcLAEUSD],
				SUM([ExternalCedeClaimsPaidExcLAEUSD]) [ExternalCedeClaimsPaidExcLAEUSD],
				SUM([InternalCedeClaimsPaidExcLAEUSD]) [InternalCedeClaimsPaidExcLAEUSD],
				SUM([LAEPaidUSD]) [LAEPaidUSD],
				SUM([ExternalCedeLAEPaidUSD]) [ExternalCedeLAEPaidUSD],
				SUM([InternalCedeLAEPaidUSD]) [InternalCedeLAEPaidUSD],
				SUM(ISNULL([OutstandingClaimsExcLAEOrig],0)+ISNULL([OutstandingLAEOrig],0)) [OutstandingClaimsOrig],
				SUM(ISNULL([ExternalCedeOutstandingClaimsExcLAEOrig],0)+ISNULL([ExternalCedeOutstandingLAEOrig],0)) [ExternalCedeOutstandingClaimsOrig],
				SUM([OutstandingClaimsExcLAEOrig]) [OutstandingClaimsExcLAEOrig],
				SUM([ExternalCedeOutstandingClaimsExcLAEOrig]) [ExternalCedeOutstandingClaimsExcLAEOrig],
				SUM([OutstandingLAEOrig]) [OutstandingLAEOrig],
				SUM([ExternalCedeOutstandingLAEOrig]) [ExternalCedeOutstandingLAEOrig],
				SUM(ISNULL([OutstandingClaimsExcLAEUSD],0)+ISNULL([OutstandingLAEUSD],0)) [OutstandingClaimsUSD],
				SUM(ISNULL([ExternalCedeOutstandingClaimsExcLAEUSD],0)+ISNULL([ExternalCedeOutstandingLAEUSD],0)) [ExternalCedeOutstandingClaimsExcLAEUSD],
				SUM(ISNULL([InternalCedeOutstandingClaimsExcLAEUSD],0)+ISNULL([InternalCedeOutstandingLAEUSD],0)) [InternalCedeOutstandingClaimsExcLAEUSD],
				SUM([OutstandingClaimsExcLAEUSD]) [OutstandingClaimsExcLAEUSD],
				SUM([ExternalCedeOutstandingClaimsExcLAEUSD]) [ExternalCedeOutstandingClaimsExcLAEUSD],
				SUM([InternalCedeOutstandingClaimsExcLAEUSD]) [InternalCedeOutstandingClaimsExcLAEUSD],
				SUM([OutstandingLAEUSD]) [OutstandingLAEUSD],
				SUM([ExternalCedeOutstandingLAEUSD]) [ExternalCedeOutstandingLAEUSD],
				SUM([InternalCedeOutstandingLAEUSD]) [InternalCedeOutstandingLAEUSD]
		FROM #tmpClaim
		GROUP BY [InsertAuditKey],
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
				[RiskCodeKey]
		HAVING SUM([ClaimsPaidExcLAEUSD])  !=0
			OR SUM([ExternalCedeClaimsPaidExcLAEUSD])  !=0
			OR SUM([InternalCedeClaimsPaidExcLAEUSD])  !=0
			OR SUM([LAEPaidUSD])  !=0
			OR SUM([ExternalCedeLAEPaidUSD])  !=0
			OR SUM([InternalCedeLAEPaidUSD])  !=0
			OR SUM([OutstandingClaimsExcLAEOrig])  !=0
			OR SUM([ExternalCedeOutstandingClaimsExcLAEOrig])  !=0
			OR SUM([OutstandingLAEOrig])  !=0
			OR SUM([ExternalCedeOutstandingLAEOrig])  !=0
			OR SUM([OutstandingClaimsExcLAEUSD])  !=0
			OR SUM([ExternalCedeOutstandingClaimsExcLAEUSD])  !=0
			OR SUM([InternalCedeOutstandingClaimsExcLAEUSD])  !=0
			OR SUM([OutstandingLAEUSD])  !=0
			OR SUM([ExternalCedeOutstandingLAEUSD])  !=0
			OR SUM([InternalCedeOutstandingLAEUSD])  !=0
			
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		DROP TABLE #tmpClaim
		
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

