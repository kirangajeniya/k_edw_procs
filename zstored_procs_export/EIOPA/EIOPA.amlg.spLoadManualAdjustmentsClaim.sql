-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadManualAdjustmentsClaim


CREATE PROCEDURE [amlg].[spLoadManualAdjustmentsClaim]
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

		SELECT	@intAuditKey [InsertAuditKey],
				@DataSourceKey [DataSourceKey],
				ma.AdjustmentDescription [src_Code],
				ma.[InternalCessionPercent],
				ma.UnderwritingYear [YearKey],
				-1 [ClaimDetailKey],
				ccyOrig.CurrencyKey AS [OriginalCurrencyKey],
				sc.SolvencyClassKey,
				accdt.DateKey AccountingDateKey,
				@TodayDateKey [EdwDateKey],
				prt.ParticipantKey,
				loc.LocationKey AS [SolvencyLocationKey],
				loc.LocationKey AS [SCRLocationKey],
				ISNULL([rcc].[RiskCodeKey],-1) AS [RiskCodeKey],
				CONVERT(DECIMAL(18,4), (ma.ClaimsPaidExcLAEUSD/xr.ExchangeRate)*at.d_c) ClaimsPaidExcLAEOrig,
				CONVERT(DECIMAL(18,4), (ma.ExternalCedeClaimsPaidExcLAEUSD/xr.ExchangeRate)*at.d_c) ExternalCedeClaimsPaidExcLAEOrig,
				CONVERT(DECIMAL(18,4), (ma.InternalCedeClaimsPaidExcLAEUSD/xr.ExchangeRate)*at.d_c) InternalCedeClaimsPaidExcLAEOrig,
				CONVERT(DECIMAL(18,4), (ma.LAEPaidUSD/xr.ExchangeRate)*at.d_c) LAEPaidOrig,
				CONVERT(DECIMAL(18,4), (ma.ExternalCedeLAEPaidUSD/xr.ExchangeRate)*at.d_c) ExternalCedeLAEPaidOrig,
				CONVERT(DECIMAL(18,4), (ma.InternalCedeLAEPaidUSD/xr.ExchangeRate)*at.d_c) InternalCedeLAEPaidOrig,
				CONVERT(DECIMAL(18,4), ma.ClaimsPaidExcLAEUSD*at.d_c) ClaimsPaidExcLAEUSD,
				CONVERT(DECIMAL(18,4), ma.ExternalCedeClaimsPaidExcLAEUSD*at.d_c) ExternalCedeClaimsPaidExcLAEUSD,
				CONVERT(DECIMAL(18,4), ma.InternalCedeClaimsPaidExcLAEUSD*at.d_c) InternalCedeClaimsPaidExcLAEUSD,
				CONVERT(DECIMAL(18,4), ma.LAEPaidUSD*at.d_c) LAEPaidUSD,
				CONVERT(DECIMAL(18,4), ma.ExternalCedeLAEPaidUSD*at.d_c) ExternalCedeLAEPaidUSD,
				CONVERT(DECIMAL(18,4), ma.InternalCedeLAEPaidUSD*at.d_c) InternalCedeLAEPaidUSD,
				CONVERT(DECIMAL(18,4), (ma.OutstandingClaimsExcLAECurrentUSD/xr.ExchangeRate)*at.d_c) OutstandingClaimsExcLAEOrig,
				CONVERT(DECIMAL(18,4), (ma.ExternalCedeOutstandingClaimsExcLAECurrentUSD/xr.ExchangeRate)*at.d_c) ExternalCedeOutstandingClaimsExcLAEOrig,
				CONVERT(DECIMAL(18,4), (ma.InternalCedeOutstandingClaimsExcLAEUSD/xr.ExchangeRate)*at.d_c) InternalCedeOutstandingClaimsExcLAEOrig,
				CONVERT(DECIMAL(18,4), (ma.OutstandingLAECurrentUSD/xr.ExchangeRate)*at.d_c) OutstandingLAEOrig,
				CONVERT(DECIMAL(18,4), (ma.ExternalCedeOutstandingLAECurrentUSD/xr.ExchangeRate)*at.d_c) ExternalCedeOutstandingLAEOrig,
				CONVERT(DECIMAL(18,4), (ma.InternalCedeOutstandingLAEUSD/xr.ExchangeRate)*at.d_c) InternalCedeOutstandingLAEOrig,
				CONVERT(DECIMAL(18,4), ma.OutstandingClaimsExcLAEUSD*at.d_c) OutstandingClaimsExcLAEUSD,
				CONVERT(DECIMAL(18,4), ma.ExternalCedeOutstandingClaimsExcLAEUSD*at.d_c) ExternalCedeOutstandingClaimsExcLAEUSD,
				CONVERT(DECIMAL(18,4), ma.InternalCedeOutstandingClaimsExcLAEUSD*at.d_c) InternalCedeOutstandingClaimsExcLAEUSD,
				CONVERT(DECIMAL(18,4), ma.OutstandingLAEUSD*at.d_c) OutstandingLAEUSD,
				CONVERT(DECIMAL(18,4), ma.ExternalCedeOutstandingLAEUSD*at.d_c) ExternalCedeOutstandingLAEUSD,
				CONVERT(DECIMAL(18,4), ma.InternalCedeOutstandingLAEUSD*at.d_c) InternalCedeOutstandingLAEUSD,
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
		FROM	[stg].[ManualAdjustment] ma 
		JOIN	
		(
			SELECT 'Reverse' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
			UNION ALL
			SELECT 'Reverse' AS AdjType, 1 AS PeriodShift, -1.0 AS d_c
			UNION ALL
			SELECT 'Static' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
		) at ON at.AdjType = ma.ReversingStatic
		JOIN	[amlg].dimDate accdt ON DATEADD(month, at.PeriodShift, CONVERT(DATETIME, Period + '/01')) = accdt.Date 

		JOIN	[amlg].[dimDate] prd ON CONVERT(DATETIME, Period + '/01') = prd.Date 
		JOIN	[amlg].[dimCurrency] ccyOrig ON ccyOrig.CurrencyCode = ma.OriginalCurrency AND ccyOrig.IsCurrent = 1
		JOIN	[amlg].[fctExchangeRate] xr ON xr.CurrencyKey = ccyOrig.CurrencyKey
											AND xr.AccountingDateKey = prd.DateKey
		JOIN	[amlg].[dimLedger] ldg ON ma.[L01] = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
		JOIN	[amlg].[dimLocation] loc ON loc.Location = ma.SolvencyLocation AND loc.IsCurrent = 1
		JOIN	[amlg].[dimSolvencyClass] sc ON sc.[src_Code] = ma.[SolvencyClassCode] AND sc.[IsCurrent] = 1
		JOIN	[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[amlg].[dimParticipant] prt ON prt.ParticipantCode = ma.ParticipantCode	AND prt.IsCurrent = 1
		LEFT JOIN	[amlg].[dimRiskCode] rcc on ma.[RiskCode] = rcc.[RiskCode] AND rcc.[IsCurrent] = 1
		WHERE	ma.JurisdictionCode = @vchJurisdictionCode 
		AND     ma.EtlLogId = @stgManualAdjustmentEtlLogId
		AND		accdt.DateKey BETWEEN @StartDateKey AND @EndDateKey
		AND NOT (
				ISNULL(ma.ClaimsPaidExcLAEUSD,0) = 0
			AND	ISNULL(ma.ExternalCedeClaimsPaidExcLAEUSD,0) = 0
			AND	ISNULL(ma.InternalCedeClaimsPaidExcLAEUSD,0) = 0
			AND	ISNULL(ma.LAEPaidUSD,0) = 0
			AND	ISNULL(ma.ExternalCedeLAEPaidUSD,0) = 0
			AND	ISNULL(ma.InternalCedeLAEPaidUSD,0) = 0
			AND	ISNULL(ma.OutstandingClaimsExcLAEUSD,0) = 0
			AND	ISNULL(ma.OutstandingClaimsExcLAECurrentUSD,0) = 0
			AND	ISNULL(ma.ExternalCedeOutstandingClaimsExcLAEUSD,0) = 0
			AND	ISNULL(ma.ExternalCedeOutstandingClaimsExcLAECurrentUSD,0) = 0
			AND	ISNULL(ma.InternalCedeOutstandingClaimsExcLAEUSD,0) = 0
			AND	ISNULL(ma.OutstandingLAEUSD,0) = 0
			AND	ISNULL(ma.OutstandingLAECurrentUSD,0) = 0
			AND	ISNULL(ma.ExternalCedeOutstandingLAEUSD,0) = 0
			AND	ISNULL(ma.ExternalCedeOutstandingLAECurrentUSD,0) = 0 
			AND	ISNULL(ma.InternalCedeOutstandingLAEUSD,0) = 0 
				)

		SELECT	ma.*,
				pc.[PolicyContractKey],
				org.OrganisationKey,
				lc.LedgerCodeKey
		INTO	#tmpClaim
		FROM	#tmpMA ma
		JOIN	[amlg].[dimPolicyContract] pc ON pc.[HashValue] = ma.[pcHashValue] AND pc.[IsCurrent] = 1
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[HashValue] = ma.[lcHashValue]
		JOIN	[amlg].[dimOrganisation] org ON org.[HashValue] = ma.[orgHashValue]

		IF @bitMaintainHistory = 1 
		BEGIN
			INSERT INTO #tmpClaim WITH (TABLOCK)
			( 
				InsertAuditKey,
				DataSourceKey,
				src_Code,
				PolicyContractKey,
				YearKey,
				ClaimDetailKey,
				OriginalCurrencyKey,
				OrganisationKey,
				LedgerCodeKey,
				SolvencyClassKey,
				AccountingDateKey,
				EdwDateKey,
				ParticipantKey,
				SolvencyLocationKey,
				SCRLocationKey,
				[RiskCodeKey],
				[InternalCessionPercent],
				ClaimsPaidExcLAEOrig,
				ExternalCedeClaimsPaidExcLAEOrig,
				InternalCedeClaimsPaidExcLAEOrig,
				LAEPaidOrig,
				ExternalCedeLAEPaidOrig,
				InternalCedeLAEPaidOrig,
				ClaimsPaidExcLAEUSD,
				LAEPaidUSD,
				ExternalCedeClaimsPaidExcLAEUSD,
				ExternalCedeLAEPaidUSD,
				InternalCedeClaimsPaidExcLAEUSD,
				InternalCedeLAEPaidUSD,
				OutstandingClaimsExcLAEOrig,
				OutstandingLAEOrig,
				ExternalCedeOutstandingClaimsExcLAEOrig,
				ExternalCedeOutstandingLAEOrig,
				InternalCedeOutstandingClaimsExcLAEOrig,
				InternalCedeOutstandingLAEOrig,
				OutstandingClaimsExcLAEUSD,
				OutstandingLAEUSD,
				ExternalCedeOutstandingClaimsExcLAEUSD,
				ExternalCedeOutstandingLAEUSD,
				InternalCedeOutstandingClaimsExcLAEUSD,
				InternalCedeOutstandingLAEUSD
			)
			SELECT 
				@intAuditKey InsertAuditKey,
				clm.DataSourceKey,
				clm.src_Code,
				clm.PolicyContractKey,
				clm.YearKey,
				clm.ClaimDetailKey,
				clm.OriginalCurrencyKey,
				clm.OrganisationKey,
				clm.LedgerCodeKey,
				clm.SolvencyClassKey,
				clm.AccountingDateKey,
				@TodayDateKey,
				clm.ParticipantKey,
				clm.SolvencyLocationKey,
				clm.SCRLocationKey,
				clm.[RiskCodeKey],
				clm.[InternalCessionPercent],
				clm.ClaimsPaidExcLAEOrig *-1,
				clm.ExternalCedeClaimsPaidExcLAEOrig *-1,
				clm.InternalCedeClaimsPaidExcLAEOrig *-1,
				clm.LAEPaidOrig *-1,
				clm.ExternalCedeLAEPaidOrig *-1,
				clm.InternalCedeLAEPaidOrig *-1,
				ClaimsPaidExcLAEUSD *-1,
				LAEPaidUSD *-1,
				ExternalCedeClaimsPaidExcLAEUSD *-1,
				ExternalCedeLAEPaidUSD *-1,
				InternalCedeClaimsPaidExcLAEUSD *-1,
				InternalCedeLAEPaidUSD *-1,
				OutstandingClaimsExcLAEOrig *-1,
				OutstandingLAEOrig *-1,
				ExternalCedeOutstandingClaimsExcLAEOrig *-1,
				ExternalCedeOutstandingLAEOrig *-1,
				InternalCedeOutstandingClaimsExcLAEOrig *-1,
				InternalCedeOutstandingLAEOrig *-1,
				OutstandingClaimsExcLAEUSD *-1,
				OutstandingLAEUSD *-1,
				ExternalCedeOutstandingClaimsExcLAEUSD *-1,
				ExternalCedeOutstandingLAEUSD *-1,
				InternalCedeOutstandingClaimsExcLAEUSD *-1,
				InternalCedeOutstandingLAEUSD *-1
			FROM	[amlg].fctClaim clm
			JOIN	[amlg].dimLedgerCode lc ON lc.LedgerCodeKey = clm.LedgerCodeKey
			JOIN	[amlg].dimJurisdiction jur ON jur.JurisdictionKey = lc.JurisdictionKey AND jur.JurisdictionCode = @vchJurisdictionCode
			WHERE	clm.AccountingDateKey BETWEEN @StartDateKey AND @EndDateKey
			AND		clm.DataSourceKey = @DataSourceKey
		END
		ELSE
		BEGIN
			DELETE	clm
			FROM	[amlg].fctClaim clm
			JOIN	[amlg].dimLedgerCode lc ON lc.LedgerCodeKey = clm.LedgerCodeKey
			JOIN	[amlg].dimJurisdiction jur ON jur.JurisdictionKey = lc.JurisdictionKey AND jur.JurisdictionCode = @vchJurisdictionCode
			WHERE	clm.AccountingDateKey BETWEEN @StartDateKey AND @EndDateKey
			AND		clm.DataSourceKey = @DataSourceKey
		END

		INSERT INTO [amlg].fctClaim WITH (TABLOCK)
			( 
				InsertAuditKey,
				DataSourceKey,
				src_Code,
				PolicyContractKey,
				YearKey,
				ClaimDetailKey,
				OriginalCurrencyKey,
				OrganisationKey,
				LedgerCodeKey,
				SolvencyClassKey,
				AccountingDateKey,
				EdwDateKey,
				ParticipantKey,
				SolvencyLocationKey,
				SCRLocationKey,
				[RiskCodeKey],
				[InternalCessionPercent],
				ClaimsPaidOrig,
				ExternalCedeClaimsPaidOrig,
				InternalCedeClaimsPaidOrig,
				ClaimsPaidExcLAEOrig,
				ExternalCedeClaimsPaidExcLAEOrig,
				InternalCedeClaimsPaidExcLAEOrig,
				LAEPaidOrig,
				ExternalCedeLAEPaidOrig,
				InternalCedeLAEPaidOrig,
				ClaimsPaidUSD,
				ExternalCedeClaimsPaidUSD,
				InternalCedeClaimsPaidUSD,
				ClaimsPaidExcLAEUSD,
				ExternalCedeClaimsPaidExcLAEUSD,
				InternalCedeClaimsPaidExcLAEUSD,
				LAEPaidUSD,
				ExternalCedeLAEPaidUSD,
				InternalCedeLAEPaidUSD,
				OutstandingClaimsOrig,
				ExternalCedeOutstandingClaimsOrig,
				InternalCedeOutstandingClaimsOrig,
				OutstandingClaimsExcLAEOrig,
				ExternalCedeOutstandingClaimsExcLAEOrig,
				InternalCedeOutstandingClaimsExcLAEOrig,
				OutstandingLAEOrig,
				ExternalCedeOutstandingLAEOrig,
				InternalCedeOutstandingLAEOrig,
				OutstandingClaimsUSD,
				ExternalCedeOutstandingClaimsUSD,
				InternalCedeOutstandingClaimsUSD,
				OutstandingClaimsExcLAEUSD,
				ExternalCedeOutstandingClaimsExcLAEUSD,
				InternalCedeOutstandingClaimsExcLAEUSD,
				OutstandingLAEUSD,
				ExternalCedeOutstandingLAEUSD,
				InternalCedeOutstandingLAEUSD
			)
		SELECT 
				InsertAuditKey,
				DataSourceKey,
				src_Code,
				PolicyContractKey,
				YearKey,
				ClaimDetailKey,
				OriginalCurrencyKey,
				OrganisationKey,
				LedgerCodeKey,
				SolvencyClassKey,
				AccountingDateKey,
				EdwDateKey,
				ParticipantKey,
				SolvencyLocationKey,
				SCRLocationKey,
				[RiskCodeKey],
				[InternalCessionPercent],
				SUM(ISNULL(ClaimsPaidExcLAEOrig,0)+ISNULL(LAEPaidOrig,0)) ClaimsPaidOrig,
				SUM(ISNULL(ExternalCedeClaimsPaidExcLAEOrig,0)+ISNULL(ExternalCedeLAEPaidOrig,0)) ExternalCedeClaimsPaidOrig,
				SUM(ISNULL(InternalCedeClaimsPaidExcLAEOrig,0)+ISNULL(InternalCedeLAEPaidOrig,0)) InternalCedeClaimsPaidOrig,
				SUM(ClaimsPaidExcLAEOrig) ClaimsPaidExcLAEOrig,
				SUM(ExternalCedeClaimsPaidExcLAEOrig) ExternalCedeClaimsPaidExcLAEOrig,
				SUM(InternalCedeClaimsPaidExcLAEOrig) InternalCedeClaimsPaidExcLAEOrig,
				SUM(LAEPaidOrig) LAEPaidOrig,
				SUM(ExternalCedeLAEPaidOrig) ExternalCedeLAEPaidOrig,
				SUM(InternalCedeLAEPaidOrig) InternalCedeLAEPaidOrig,
				SUM(ISNULL(ClaimsPaidExcLAEUSD,0)+ISNULL(LAEPaidUSD,0)) ClaimsPaidUSD,
				SUM(ISNULL(ExternalCedeClaimsPaidExcLAEUSD,0)+ISNULL(ExternalCedeLAEPaidUSD,0)) ExternalCedeClaimsPaidUSD,
				SUM(ISNULL(InternalCedeClaimsPaidExcLAEUSD,0)+ISNULL(InternalCedeLAEPaidUSD,0)) InternalCedeClaimsPaidUSD,
				SUM(ClaimsPaidExcLAEUSD) ClaimsPaidExcLAEUSD,
				SUM(ExternalCedeClaimsPaidExcLAEUSD) ExternalCedeClaimsPaidExcLAEUSD,
				SUM(InternalCedeClaimsPaidExcLAEUSD) InternalCedeClaimsPaidExcLAEUSD,
				SUM(LAEPaidUSD) LAEPaidUSD,
				SUM(ExternalCedeLAEPaidUSD) ExternalCedeLAEPaidUSD,
				SUM(InternalCedeLAEPaidUSD) InternalCedeLAEPaidUSD,
				SUM(ISNULL(OutstandingClaimsExcLAEOrig,0)+ISNULL(OutstandingLAEOrig,0)) OutstandingClaimsOrig,
				SUM(ISNULL(ExternalCedeOutstandingClaimsExcLAEOrig,0)+ISNULL(ExternalCedeOutstandingLAEOrig,0)) ExternalCedeOutstandingClaimsOrig,
				SUM(ISNULL(InternalCedeOutstandingClaimsExcLAEOrig,0)+ISNULL(InternalCedeOutstandingLAEOrig,0)) InternalCedeOutstandingClaimsOrig,
				SUM(OutstandingClaimsExcLAEOrig) OutstandingClaimsExcLAEOrig,
				SUM(ExternalCedeOutstandingClaimsExcLAEOrig) ExternalCedeOutstandingClaimsExcLAEOrig,
				SUM(InternalCedeOutstandingClaimsExcLAEOrig) InternalCedeOutstandingClaimsExcLAEOrig,
				SUM(OutstandingLAEOrig) OutstandingLAEOrig,
				SUM(ExternalCedeOutstandingLAEOrig) ExternalCedeOutstandingLAEOrig,
				SUM(InternalCedeOutstandingLAEOrig) InternalCedeOutstandingLAEOrig,
				SUM(ISNULL(OutstandingClaimsExcLAEUSD,0)+ISNULL(OutstandingLAEUSD,0)) OutstandingClaimsUSD,
				SUM(ISNULL(ExternalCedeOutstandingClaimsExcLAEUSD,0)+ISNULL(ExternalCedeOutstandingLAEUSD,0)) ExternalCedeOutstandingClaimsUSD,
				SUM(ISNULL(InternalCedeOutstandingClaimsExcLAEUSD,0)+ISNULL(InternalCedeOutstandingLAEUSD,0)) InternalCedeOutstandingClaimsUSD,
				SUM(OutstandingClaimsExcLAEUSD) OutstandingClaimsExcLAEUSD,
				SUM(ExternalCedeOutstandingClaimsExcLAEUSD) ExternalCedeOutstandingClaimsExcLAEUSD,
				SUM(InternalCedeOutstandingClaimsExcLAEUSD) InternalCedeOutstandingClaimsExcLAEUSD,
				SUM(OutstandingLAEUSD) OutstandingLAEUSD,
				SUM(ExternalCedeOutstandingLAEUSD) ExternalCedeOutstandingLAEUSD,
				SUM(InternalCedeOutstandingLAEUSD) InternalCedeOutstandingLAEUSD
		FROM #tmpClaim
		GROUP BY InsertAuditKey,
				DataSourceKey,
				src_Code,
				PolicyContractKey,
				YearKey,
				ClaimDetailKey,
				OriginalCurrencyKey,
				OrganisationKey,
				LedgerCodeKey,
				SolvencyClassKey,
				AccountingDateKey,
				EdwDateKey,
				ParticipantKey,
				SolvencyLocationKey,
				SCRLocationKey,
				[RiskCodeKey],
				[InternalCessionPercent]
		HAVING SUM(ClaimsPaidExcLAEOrig)  !=0
			OR SUM(LAEPaidOrig)  !=0
			OR SUM(ClaimsPaidExcLAEUSD)  !=0
			OR SUM(ExternalCedeClaimsPaidExcLAEUSD)  !=0
			OR SUM(InternalCedeClaimsPaidExcLAEUSD)  !=0
			OR SUM(LAEPaidUSD)  !=0
			OR SUM(ExternalCedeLAEPaidUSD)  !=0
			OR SUM(InternalCedeLAEPaidUSD)  !=0
			OR SUM(OutstandingClaimsExcLAEOrig)  !=0
			OR SUM(ExternalCedeOutstandingClaimsExcLAEOrig)  !=0
			OR SUM(OutstandingLAEOrig)  !=0
			OR SUM(ExternalCedeOutstandingLAEOrig)  !=0
			OR SUM(OutstandingClaimsExcLAEUSD)  !=0
			OR SUM(ExternalCedeOutstandingClaimsExcLAEUSD)  !=0
			OR SUM(InternalCedeOutstandingClaimsExcLAEUSD)  !=0
			OR SUM(OutstandingLAEUSD)  !=0
			OR SUM(ExternalCedeOutstandingLAEUSD)  !=0
			OR SUM(InternalCedeOutstandingLAEUSD)  !=0
			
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

