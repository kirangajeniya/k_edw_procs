-- Database: EIOPA
-- Schema: amlg
-- Procedure: spSnapshotFutureInceptedPremium


CREATE PROCEDURE [amlg].[spSnapshotFutureInceptedPremium]
	(
		@vchJurisdictionCode VARCHAR(255),
		@intDateKey INT
	)
AS

SET NOCOUNT ON


	/*****************************************************************************
	**		Name:	[amlg].[spSnapshotFutureInceptedPremium]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.snapFutureInceptedPremium
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-07-04	Max Hill			Adding more caution around earnings data quality. Avoid assuming Earned - Unearned = Premium or that Earned will be zero if Premium = 0
	**		2020-08-16	Colin Daley			EDW-4115 Adding Websure Receivables 
	**		2020-10-16  Colin Daley			EDW-6188: Amending query for Websure Receivables to filter out Payables
	**		2021-04-01  Colin Daley         SD-145060: As part of automating adjustment upload, use latest set of data from staging tables
	**		2021-09-01	Colin Daley			SD-163503: Genius Receivables Source Change - excluding from a filter in receivables section 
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
		@vdt_data_datetime = CONVERT(DATETIME,CONVERT(VARCHAR(8),@intDateKey),112)

BEGIN TRY 
	--BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @intPreviousVersion INT,
				@intAuditKey INT,
				@intManualAdjustment SMALLINT,
				@intEDW SMALLINT,
				@dtPeriodEnd DATETIME,
				@dtPeriodClose DATETIME,
				@vchMonthCode VARCHAR(255),
				@vchPeriod VARCHAR(255),
				@vchProcName VARCHAR(255) = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
				@stgFutureInceptedPremiumEtlLogId int = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.FutureInceptedPremium stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode AND CONVERT(CHAR(8), stg.[AsAtDate], 112) = CONVERT(CHAR(8), @intDateKey)),
				@stgFutureInceptedReinsurancePremiumEtlLogId int = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.FutureInceptedReinsurancePremium stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode AND CONVERT(CHAR(8), stg.[AsAtDate], 112) = CONVERT(CHAR(8), @intDateKey))
				
		EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intAuditKey OUTPUT, @vchProcName=@vchProcName

		SELECT	@intPreviousVersion = MAX(snap.[InsertAuditKey])
		FROM	[amlg].[snapFutureInceptedPremium] snap
		JOIN	[amlg].[dimAudit] aud ON snap.[InsertAuditKey] = aud.[AuditKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = snap.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		WHERE	snap.[AccountingDateKey] = @intDateKey
		AND		aud.[IsLatest] = 1
		AND NOT snap.[DataSourceKey] = 12

		SELECT	@intManualAdjustment = [DataSourceKey]
		FROM	[amlg].[dimDataSource]
		WHERE	[DataSourceName] = 'Manual Adjustment'

		SELECT	@intEdw = [DataSourceKey]
		FROM	[amlg].[dimDataSource]
		WHERE	[DataSourceName] = 'EDW'

		SELECT	@vchMonthCode = [MonthCode],
				@vchPeriod = REPLACE([MonthCode], 'M', '/'),
				@dtPeriodEnd = [Date]
		FROM	[amlg].[dimDate]
		WHERE	[DateKey] = @intDateKey

		SELECT	@dtPeriodClose = [CloseDate]
		FROM	[EDW_PREPROD].[dbo].[LOOKUP_MONTH_END]
		WHERE	[ReportingMonth] = @vchPeriod

		--SELECT	@dtPeriodClose = @dtPeriodEnd

		IF OBJECT_ID('tempdb..#monthEnds') IS NOT NULL
			DROP TABLE #monthEnds

		SELECT * 
		INTO #monthEnds
		FROM 
		(
		SELECT closeDate = 17530101, prevMonthNum = 'All Months'
		UNION
		SELECT CONVERT(INT,CONVERT(CHAR(8),CloseDate,112)),prevMonthNum = CONVERT(VARCHAR(20),RANK() OVER (ORDER BY closeDate DESC))
		FROM [EDW_PREPROD].[dbo].[LOOKUP_MONTH_END] WHERE CloseDate < @dtPeriodClose
		) a


		/* Check that we are Day 1  
		SELECT *
		FROM [EDW_PREPROD].[dbo].[LOOKUP_MONTH_END]
		WHERE ReportingMonth >= '2016/09'
		*/
		
		TRUNCATE TABLE [tmpdb].[FutureInceptedPremium]

		-- all Lloyds direct data comes from the adjustment file so exclude
		INSERT INTO [tmpdb].[FutureInceptedPremium]
			(
				[DataSourceKey],
				[PolicyNumber],
				[OriginalCurrencyCode],
				[NetWrittenPremiumDueUSD],
				[NetWrittenPremiumNotYetDueUSD]
		   )
		SELECT 	@intEdw [DataSourceKey],
				mpd.[PLCY_NBR] COLLATE DATABASE_DEFAULT [PolicyNumber],
				oc.[ORIG_CURR_CD] COLLATE DATABASE_DEFAULT [OriginalCurrencyCode],
				CASE WHEN da.[SettlementDue_DT] <= @dtPeriodEnd THEN da.[TOT_UNALLOCATED_USD] END [NetWrittenPremiumDueUSD],
				CASE WHEN da.[SettlementDue_DT] > @dtPeriodEnd THEN da.[TOT_UNALLOCATED_USD] END [NetWrittenPremiumNotYetDueUSD]
		FROM	[EIOPA].[stg].[RS_DIRECT_ACCOUNT] AS da
		JOIN	[EIOPA].[amlg].[dimLedger] ldg ON CONVERT(VARCHAR(255), da.[L01]) COLLATE DATABASE_DEFAULT = ldg.[LedgerCode]
		JOIN	[EIOPA].[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = ldg.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] AS mpd ON mpd.BE_ID COLLATE DATABASE_DEFAULT = da.DIRECT_MSTR_PLCY_OID COLLATE DATABASE_DEFAULT
		JOIN	[EDW_PREPROD].[dbo].[MAP_TRANSACTION_TYPE_EDW] tt ON tt.BE_ID COLLATE DATABASE_DEFAULT = da.TXN_TYPE_OID COLLATE DATABASE_DEFAULT AND tt.END_DATE = '9999/12/31'
		JOIN	[EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY] oc ON oc.BE_ID COLLATE DATABASE_DEFAULT = da.ORIG_ORIG_CURR_OID COLLATE DATABASE_DEFAULT AND oc.END_DATE = '9999/12/31'
		JOIN	[EDW_PREPROD].[dbo].[MAP_TIME] acc ON acc.BE_ID COLLATE DATABASE_DEFAULT = da.ACCOUNTING_PERIOD_MONTH__ COLLATE DATABASE_DEFAULT
		JOIN	[EDW_PREPROD].[dbo].[MAP_ACCT_MSTR_EDW] mame ON mame.BE_ID COLLATE DATABASE_DEFAULT = da.ACCT_MSTR_OID
		WHERE   @vchJurisdictionCode <> 'Lloyds' -- exclude lloyds data (to be taken 100% from the adjustments file) 
		AND		tt.TXN_TYPE_CD IN ('PRM', 'APR', 'ADJ', 'RET')
		AND		acc.[Month_Code] <= @vchMonthCode
		AND		da.[ProcessPeriod] = @intDateKey
		--AND	NOT	mame.MJR_AC_TYPE_NAME = 'Profit and Loss' -- Filter in report but irrelevant to EIOPA/Lloyds
		--AND	NOT	mame.ACCT_CD IN ('AWACONAW','LEXN0001','WOFF') -- Filter in report but irrelevant to EIOPA/Lloyds
		AND		(mame.MNR_AC_TYPE_NAME = 'Broker/Intermediary' OR mpd.source_key = 2) -- SD-163503: Genius receivables excluded from filter 
		AND NOT da.[TOT_UNALLOCATED_USD] = 0
		AND NOT mpd.Source_Key = 11

		-- Websure
		INSERT INTO [tmpdb].[FutureInceptedPremium]
			(
				[DataSourceKey],
				[PolicyNumber],
				[OriginalCurrencyCode],
				[NetWrittenPremiumDueUSD],
				[NetWrittenPremiumNotYetDueUSD]
		   )
		SELECT 	@intEdw [DataSourceKey],
				mpd.[PLCY_NBR] COLLATE DATABASE_DEFAULT [PolicyNumber],
				oc.[ORIG_CURR_CD] COLLATE DATABASE_DEFAULT [OriginalCurrencyCode],
				CASE WHEN da.[SettlementDue_DT] <= @dtPeriodEnd THEN da.[TOT_UNALLOCATED_USD] END [NetWrittenPremiumDueUSD],
				CASE WHEN da.[SettlementDue_DT] > @dtPeriodEnd THEN da.[TOT_UNALLOCATED_USD] END [NetWrittenPremiumNotYetDueUSD]
		FROM	[EIOPA].[stg].[RS_DIRECT_ACCOUNT] AS da
		JOIN	[EIOPA].[amlg].[dimLedger] ldg ON CONVERT(VARCHAR(255), da.[L01]) COLLATE DATABASE_DEFAULT = ldg.[LedgerCode]
		JOIN	[EIOPA].[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = ldg.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] AS mpd ON mpd.BE_ID COLLATE DATABASE_DEFAULT = da.DIRECT_MSTR_PLCY_OID COLLATE DATABASE_DEFAULT
		JOIN	[EDW_PREPROD].[dbo].[MAP_TRANSACTION_TYPE_EDW] tt ON tt.BE_ID COLLATE DATABASE_DEFAULT = da.TXN_TYPE_OID COLLATE DATABASE_DEFAULT AND tt.END_DATE = '9999/12/31'
		JOIN	[EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY] oc ON oc.BE_ID COLLATE DATABASE_DEFAULT = da.ORIG_ORIG_CURR_OID COLLATE DATABASE_DEFAULT AND oc.END_DATE = '9999/12/31'
		JOIN	[EDW_PREPROD].[dbo].[MAP_TIME] acc ON acc.BE_ID COLLATE DATABASE_DEFAULT = da.ACCOUNTING_PERIOD_MONTH__ COLLATE DATABASE_DEFAULT
		JOIN	[EDW_PREPROD].[dbo].[MAP_ACCT_MSTR_EDW] mame ON mame.BE_ID COLLATE DATABASE_DEFAULT = da.ACCT_MSTR_OID
		WHERE   @vchJurisdictionCode <> 'Lloyds' -- exclude lloyds data (to be taken 100% from the adjustments file) 
		AND		acc.[Month_Code] <= @vchMonthCode
		AND		da.[ProcessPeriod] = @intDateKey
		AND mpd.Source_Key = 11
		-- filter out Payables - Websure Receivables are all cash or journal (CSH, JNL)
		AND NOT tt.[TXN_TYPE_CD] IN ('PRM', 'APR', 'ADJ', 'RET', 'WP', 'CED')

		/* Lloyd's to stay manual
		UNION ALL

		SELECT  COALESCE(mpd.PLCY_NBR, mc.CONTRACT_NBR, '$NOOID') COLLATE DATABASE_DEFAULT [PolicyNumber],
				llpd.[PremiumCCY] [OriginalCurrencyCode],
				CASE WHEN DueDate <= @dtPeriodEnd THEN [NetOutstandingDebtUSD] END [NetWrittenPremiumDueUSD],
				CASE WHEN DueDate > @dtPeriodEnd THEN [NetOutstandingDebtUSD] END [NetWrittenPremiumNotYetDueUSD]
		FROM	[EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_POLICY_DEBT] llpd
		JOIN	[SRC_LLOYDS_DB].[dbo].[PolicySection] ps ON llpd.[lOriginalPolicySectionKey] = ps.[lPolicySectionKey]
		JOIN	[SRC_LLOYDS_DB].[dbo].[Policy] p ON p.lpolicykey = ps.lpolicykey
		LEFT JOIN 	[EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW] AS mc ON mc.CONTRACT_NBR = p.[sPolicyNo] COLLATE DATABASE_DEFAULT OR mc.CONTRACT_REFERENCE = p.[sPolicyReference] COLLATE DATABASE_DEFAULT AND mc.END_DATE = '9999-12-31'
		LEFT JOIN	[EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] AS mpd ON mpd.[SECT_TYPE] = llpd.[SectionReference] COLLATE DATABASE_DEFAULT AND mpd.END_DATE = '9999-12-31' AND PLCY_SECT_DET = '$NOOID' AND COV = '$NOOID'
		WHERE	llpd.[InstalmentInceptionDate] < @dtPeriodEnd
		AND		@vchJurisdictionCode = 'Lloyds'
		*/

		INSERT INTO [tmpdb].[FutureInceptedPremium]
			(
				[DataSourceKey],
				[PolicyNumber],
				[OriginalCurrencyCode],
				[NetWrittenPremiumDueUSD],
				[NetWrittenPremiumNotYetDueUSD]
		   )
		SELECT  @intEdw [DataSourceKey],
				ContractNumber COLLATE DATABASE_DEFAULT [PolicyNumber] ,
				ATB.[Original Currency Code] COLLATE DATABASE_DEFAULT  [OriginalCurrencyCode],
				--CASE WHEN ATB.[Days Overdue] >  0 THEN ATB.[Net OC] END [NetWrittenPremiumDueOC],
				--CASE WHEN ATB.[Days Overdue] <= 0 THEN ATB.[Net OC] END [NetWrittenPremiumNotYetDueOC],

				SUM(CASE WHEN ATB.[Days Overdue] >  0 THEN ATB.[Net USD] END) [NetWrittenPremiumDueUSD],
				SUM(CASE WHEN ATB.[Days Overdue] <= 0 THEN ATB.[Net USD] END) [NetWrittenPremiumNotYetDueUSD]
		FROM EDW_PREPROD.dbo.GET_TIRS_ATB_SOLII_KEY( 
				@dtPeriodEnd
			) ATB 
		JOIN	[EIOPA].[amlg].[dimLedger] ldg ON CONVERT(VARCHAR(255), ATB.[L01 Legal Entity]) COLLATE DATABASE_DEFAULT = ldg.[LedgerCode]
		JOIN	[EIOPA].[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = ldg.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		WHERE   @vchJurisdictionCode <> 'Lloyds' -- exclude lloyds data (to be taken 100% from the adjustments file) 
		GROUP BY ContractNumber ,
				ATB.[Original Currency Code] 
		
		INSERT INTO [tmpdb].[FutureInceptedPremium]
			(
				[DataSourceKey],
				[PolicyNumber],
				[OriginalCurrencyCode],
				[NetWrittenPremiumDueUSD],
				[NetWrittenPremiumNotYetDueUSD]
		   )
		SELECT  @intManualAdjustment [DataSourceKey],
				[PolicyNumber],
				[OriginalCurrencyCode],
				[NetWrittenPremiumDueUSD],
				[NetWrittenPremiumNotYetDueUSD]
		FROM	stg.FutureInceptedPremium fip
		WHERE	fip.[AsAtDate] = @dtPeriodEnd
		AND		fip.[JurisdictionCode] = @vchJurisdictionCode
		AND		fip.EtlLogId = @stgFutureInceptedPremiumEtlLogId

		UPDATE STATISTICS [tmpdb].[FutureInceptedPremium]

		TRUNCATE TABLE [tmpdb].[Financials]

		INSERT INTO	[tmpdb].[Financials] (
			[PolicyNumber],
			[CurrencyCode],
			[YearKey],
			[DataSourceKey],
			[PolicyContractKey],
			[OriginalCurrencyKey],
			[OrganisationKey],
			[LedgerCodeKey],
			[SolvencyClassKey],
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[ParticipantCode],
			[InternalCessionPercent],
			[GrossWrittenPremiumUSD],
			[AcquisitionCostUSD],
			[NetWrittenPremiumUSD],
			[EarnedGrossWrittenPremiumUSD],
			[IncurredAcquisitionCostUSD],
			[UnearnedGrossWrittenPremiumUSD],
			[DeferredAcquisitionCostUSD],
			[ExternalCedeGrossWrittenPremiumUSD],
			[ExternalCedeUnearnedGrossWrittenPremiumUSD],
			[InternalCedeGrossWrittenPremiumUSD],
			[InternalCedeUnearnedGrossWrittenPremiumUSD],
			[ExternalCedeEarnedGrossWrittenPremiumUSD],
			[ExternalCedeAcquisitionCostUSD],
			[ExternalCedeDeferredAcquisitionCostUSD],
			[ExternalCedeIncurredAcquisitionCostUSD],
			[InternalCedeEarnedGrossWrittenPremiumUSD],
			[InternalCedeCedingCommissionUSD],
			[DeferredAcquisitionCostCedingCommissionUSD],
			[IncurredAcquisitionCostCedingCommissionUSD],
			[ICPCedingCommissionIncomeUSD],
			[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
			[IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
		)
		SELECT		pc.[PolicyNumber],
					oc.[CurrencyCode],
					fin.[YearKey],
					fin.[DataSourceKey],
					fin.[PolicyContractKey],
					fin.[OriginalCurrencyKey],
					fin.[OrganisationKey],
					fin.[LedgerCodeKey],
					fin.[SolvencyClassKey],
					fin.[ParticipantKey],
					fin.[SolvencyLocationKey],
					fin.[SCRLocationKey],
					fin.[RiskCodeKey],
					part.[ParticipantCode],
					fin.[InternalCessionPercent],
					SUM(fin.[GrossWrittenPremiumUSD]) [GrossWrittenPremiumUSD],
					SUM(fin.[AcquisitionCostUSD]) [AcquisitionCostUSD],
					SUM(fin.[NetWrittenPremiumUSD]) [NetWrittenPremiumUSD],
					SUM(fin.[EarnedGrossWrittenPremiumUSD]) [EarnedGrossWrittenPremiumUSD],
					SUM(fin.[IncurredAcquisitionCostUSD]) [IncurredAcquisitionCostUSD],
					SUM(fin.[UnearnedGrossWrittenPremiumUSD]) [UnearnedGrossWrittenPremiumUSD],
					SUM(fin.[DeferredAcquisitionCostUSD]) [DeferredAcquisitionCostUSD],
					SUM(fin.[ExternalCedeGrossWrittenPremiumUSD]) [ExternalCedeGrossWrittenPremiumUSD],
					SUM(fin.[ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
					SUM(fin.[InternalCedeGrossWrittenPremiumUSD]) [InternalCedeGrossWrittenPremiumUSD],
					SUM(fin.[InternalCedeUnearnedGrossWrittenPremiumUSD]) [InternalCedeUnearnedGrossWrittenPremiumUSD],

					SUM(fin.[ExternalCedeEarnedGrossWrittenPremiumUSD]) [ExternalCedeEarnedGrossWrittenPremiumUSD],
					SUM(fin.[ExternalCedeAcquisitionCostUSD]) [ExternalCedeAcquisitionCostUSD],
					SUM(fin.[ExternalCedeDeferredAcquisitionCostUSD]) [ExternalCedeDeferredAcquisitionCostUSD],
					SUM(fin.[ExternalCedeIncurredAcquisitionCostUSD]) [ExternalCedeIncurredAcquisitionCostUSD],

					SUM(fin.[InternalCedeEarnedGrossWrittenPremiumUSD]) [InternalCedeEarnedGrossWrittenPremiumUSD],
					SUM(fin.[InternalCedeCedingCommissionUSD]) [InternalCedeCedingCommissionUSD],
					SUM(fin.[DeferredAcquisitionCostCedingCommissionUSD]) [DeferredAcquisitionCostCedingCommissionUSD],
					SUM(fin.[IncurredAcquisitionCostCedingCommissionUSD]) [IncurredAcquisitionCostCedingCommissionUSD],
					SUM(fin.[ICPCedingCommissionIncomeUSD]) [ICPCedingCommissionIncomeUSD],
					SUM(fin.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD]) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
					SUM(fin.[IncurredAcquisitionCostICPCedingCommissionIncomeUSD]) [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]

		FROM		[amlg].[Financials] fin
		JOIN		[amlg].[dimPolicyContract] pc ON pc.[PolicyContractKey] = fin.[PolicyContractKey]
		JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = fin.[LedgerCodeKey]
		JOIN		[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN		[amlg].[dimCurrency] oc ON fin.[OriginalCurrencyKey] = oc.[CurrencyKey]
		JOIN		[amlg].[dimParticipant] part ON part.[ParticipantKey] = fin.[ParticipantKey]
		WHERE		fin.[AccountingDateKey] = @intDateKey
		GROUP BY	pc.[PolicyNumber],
					oc.[CurrencyCode],
					fin.[YearKey],
					fin.[DataSourceKey],
					fin.[PolicyContractKey],
					fin.[OriginalCurrencyKey],
					fin.[OrganisationKey],
					fin.[LedgerCodeKey],
					fin.[SolvencyClassKey],
					fin.[ParticipantKey],
					fin.[SolvencyLocationKey],
					fin.[SCRLocationKey],
					fin.[RiskCodeKey],
					part.[ParticipantCode],
					fin.[InternalCessionPercent]
	
		UPDATE STATISTICS [tmpdb].[Financials]

		INSERT INTO [amlg].[snapFutureInceptedPremium] WITH (TABLOCK)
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
				[ICPUnearnedGrossWrittenPremiumNotYetDueUSD],
				[DeferredAcquisitionCostNotYetDueUSD],
				[ExternalCedeGrossWrittenPremiumNotYetDueUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				[InternalCedeGrossWrittenPremiumNotYetDueUSD],
				[InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				[NetWrittenPremiumDueUSD]
			)
		SELECT	@intAuditKey [InsertAuditKey],
				fip.[DataSourceKey],
				edw.[PolicyContractKey],
				edw.[YearKey],
				edw.[OriginalCurrencyKey],
				edw.[OrganisationKey],
				edw.[LedgerCodeKey],
				edw.[SolvencyClassKey],
				@intDateKey [AccountingDateKey],
				edw.[ParticipantKey],
				edw.[SolvencyLocationKey],
				edw.[SCRLocationKey],
				edw.[RiskCodeKey],
				edw_agg.[InternalCessionPercent],
				(fip.[NetWrittenPremiumNotYetDueUSD]*edw.[GrossWrittenPremiumUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [GrossWrittenPremiumNotYetDueUSD],
				(fip.[NetWrittenPremiumNotYetDueUSD]*edw.[AcquisitionCostUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [AcquisitionCostNotYetDueUSD],
				(fip.[NetWrittenPremiumNotYetDueUSD]*edw.[NetWrittenPremiumUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [NetWrittenPremiumNotYetDueUSD],
				(fip.[NetWrittenPremiumNotYetDueUSD]*edw.[EarnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [EarnedGrossWrittenPremiumNotYetDueUSD],
				(fip.[NetWrittenPremiumNotYetDueUSD]*edw.[IncurredAcquisitionCostUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [IncurredAcquisitionCostNotYetDueUSD],
				(-fip.[NetWrittenPremiumNotYetDueUSD]*edw.[UnearnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [UnearnedGrossWrittenPremiumNotYetDueUSD],
				(-fip.[NetWrittenPremiumNotYetDueUSD]*edw.[ICPUnearnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [ICPUnearnedGrossWrittenPremiumNotYetDueUSD],
				(-fip.[NetWrittenPremiumNotYetDueUSD]*edw.[DeferredAcquisitionCostUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [DeferredAcquisitionCostNotYetDueUSD],
				(fip.[NetWrittenPremiumNotYetDueUSD]*edw.[ExternalCedeGrossWrittenPremiumUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [ExternalCedeGrossWrittenPremiumNotYetDueUSD],
				(-fip.[NetWrittenPremiumNotYetDueUSD]*edw.[ExternalCedeUnearnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				(fip.[NetWrittenPremiumNotYetDueUSD]*edw.[InternalCedeGrossWrittenPremiumUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [InternalCedeGrossWrittenPremiumNotYetDueUSD],
				(-fip.[NetWrittenPremiumNotYetDueUSD]*edw.[InternalCedeUnearnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				(fip.[NetWrittenPremiumDueUSD]*edw.[NetWrittenPremiumUSD])/NULLIF(edw_agg.[NetWrittenPremiumUSD],0) [NetWrittenPremiumDueUSD]
		FROM	[tmpdb].[FutureInceptedPremium] fip
		JOIN
		(	
			SELECT		pc.[PolicyNumber],
						oc.[CurrencyCode],
						SUM(uw.[GrossWrittenPremiumUSD]*[InternalCessionPercent])/NULLIF(SUM([GrossWrittenPremiumUSD]),0) [InternalCessionPercent],
						SUM(uw.[NetWrittenPremiumUSD]) [NetWrittenPremiumUSD]
			FROM		[amlg].[fctUnderwriting] uw
			JOIN		[amlg].[dimPolicyContract] pc ON pc.[PolicyContractKey] = uw.[PolicyContractKey]
			JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = uw.[LedgerCodeKey]
			JOIN		[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN		[amlg].[dimCurrency] oc ON uw.[OriginalCurrencyKey] = oc.[CurrencyKey]
			JOIN		[amlg].[dimDataSource] ds ON ds.[DataSourceKey] = uw.[DataSourceKey] AND ds.[DataSourceName] IN ('EDW', 'Policy Specific Adjustment')
			WHERE		uw.[AccountingDateKey] <= @intDateKey
			AND NOT		ISNULL(uw.[NetWrittenPremiumUSD],0) = 0
			GROUP BY	pc.[PolicyNumber],
						oc.[CurrencyCode]
			) edw_agg ON edw_agg.[PolicyNumber] = fip.[PolicyNumber]
					AND	edw_agg.[CurrencyCode] = fip.[OriginalCurrencyCode]
		JOIN
		(	
			SELECT		fin.[PolicyNumber],
						fin.[CurrencyCode],
						fin.[YearKey],
						fin.[DataSourceKey],
						fin.[PolicyContractKey],
						fin.[OriginalCurrencyKey],
						fin.[OrganisationKey],
						fin.[LedgerCodeKey],
						fin.[SolvencyClassKey],
						fin.[ParticipantKey],
						fin.[SolvencyLocationKey],
						fin.[SCRLocationKey],
						fin.[RiskCodeKey],
						SUM(fin.[GrossWrittenPremiumUSD]) [GrossWrittenPremiumUSD],
						SUM(fin.[AcquisitionCostUSD]) [AcquisitionCostUSD],
						SUM(fin.[NetWrittenPremiumUSD]) [NetWrittenPremiumUSD],
						SUM(fin.[EarnedGrossWrittenPremiumUSD]) [EarnedGrossWrittenPremiumUSD],
						SUM(fin.[IncurredAcquisitionCostUSD]) [IncurredAcquisitionCostUSD],
						SUM(fin.[UnearnedGrossWrittenPremiumUSD]) [UnearnedGrossWrittenPremiumUSD],
						SUM(fin.[UnearnedGrossWrittenPremiumUSD] * -[InternalCessionPercent]) [ICPUnearnedGrossWrittenPremiumUSD],
						SUM(fin.[DeferredAcquisitionCostUSD]) [DeferredAcquisitionCostUSD],
						SUM(fin.[ExternalCedeGrossWrittenPremiumUSD]) [ExternalCedeGrossWrittenPremiumUSD],
						SUM(fin.[ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
						SUM(fin.[InternalCedeGrossWrittenPremiumUSD]) [InternalCedeGrossWrittenPremiumUSD],
						SUM(fin.[InternalCedeUnearnedGrossWrittenPremiumUSD]) [InternalCedeUnearnedGrossWrittenPremiumUSD]
			FROM		[tmpdb].[Financials] fin
			JOIN		[amlg].[dimDataSource] ds ON ds.[DataSourceKey] = fin.[DataSourceKey] AND ds.[DataSourceName] IN ('EDW', 'Policy Specific Adjustment')
			GROUP BY	fin.[PolicyNumber],
						fin.[CurrencyCode],
						fin.[YearKey],
						fin.[DataSourceKey],
						fin.[PolicyContractKey],
						fin.[OriginalCurrencyKey],
						fin.[OrganisationKey],
						fin.[LedgerCodeKey],
						fin.[SolvencyClassKey],
						fin.[ParticipantKey],
						fin.[SolvencyLocationKey],
						fin.[SCRLocationKey],
						fin.[RiskCodeKey]
			HAVING		SUM(fin.[GrossWrittenPremiumUSD]) != 0
			OR			SUM(fin.[AcquisitionCostUSD]) != 0
			OR			SUM(fin.[NetWrittenPremiumUSD]) != 0
			OR			SUM(fin.[EarnedGrossWrittenPremiumUSD]) != 0
			OR			SUM(fin.[IncurredAcquisitionCostUSD]) != 0
			OR			SUM(fin.[UnearnedGrossWrittenPremiumUSD]) != 0
			OR			SUM(fin.[DeferredAcquisitionCostUSD]) != 0
			OR			SUM(fin.[ExternalCedeGrossWrittenPremiumUSD]) != 0
			OR			SUM(fin.[ExternalCedeUnearnedGrossWrittenPremiumUSD]) != 0
			OR			SUM(fin.[InternalCedeGrossWrittenPremiumUSD]) != 0
			OR			SUM(fin.[InternalCedeUnearnedGrossWrittenPremiumUSD]) != 0
		) edw ON edw.[PolicyNumber] = fip.[PolicyNumber]
			AND	edw.[CurrencyCode] = fip.[OriginalCurrencyCode]
			
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
		
		-------------------------------External Cede Payables--------------------------------------------------


		INSERT INTO [amlg].[snapFutureInceptedPremium] WITH (TABLOCK)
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
				[OutwardsReinsurancePremiumNotYetDueUSD],
				[OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
				[OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],
				[OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],
				[OutwardsReinsurancePremiumDueUSD],
				[OutwardsReinsuranceAcquisitionCostDueUSD]
			)
		SELECT	@intAuditKey [InsertAuditKey],
				firp.[DataSourceKey],
				ISNULL(pc.[PolicyContractKey], -1) [PolicyContractKey],
				ISNULL(pc.[UnderwritingYearKey], -1) [YearKey],
				ISNULL(cur.[CurrencyKey], -1) [OriginalCurrencyKey],
				ISNULL(pc.[OrganisationKey], -1) [OrganisationKey],
				lc.[LedgerCodeKey],
				CASE 
					WHEN @vchJurisdictionCode = 'Lloyds' THEN ISNULL([risksplits].[SolvencyClassKey],-1) -- use mop and risk code split to get the key
					ELSE ISNULL(sc.SolvencyClassKey, CASE WHEN s2.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)] IS NULL THEN -1 ELSE 0 END) 
				END [SolvencyClassKey],
				@intDateKey [AccountingDateKey],
				ISNULL(part.[ParticipantKey], -1) [ParticipantKey],
				CASE
					WHEN @vchJurisdictionCode = 'Lloyds' THEN ISNULL([risksplits].[SolvencyLocationKey],-1) -- use mop and risk code split to get the key
				ELSE 
				COALESCE(	NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'Direct' AND sc.[IsLocalisedRisk] = 1 THEN pc.[RiskLocationKey] END,-1),
							NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'Direct' AND sc.[IsLocalisedRisk] = 1 THEN pc.[AssuredLocationKey] END,-1),
							NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'RI' THEN pc.[AssuredLocationKey] END,-1),
							br.LocationKey
							)
				END		  
							[SolvencyLocationKey],
				COALESCE(	NULLIF(CASE WHEN rcnt.[SolvencyRegionKey] < 1 THEN -1 ELSE pc.[RiskLocationKey] END,-1),
							NULLIF(CASE WHEN acnt.[SolvencyRegionKey] < 1 THEN -1 ELSE pc.[AssuredLocationKey] END,-1),
							br.LocationKey
							) 	[SCRLocationKey],
				ISNULL([risksplits].[RiskCodeKey],-1) AS [RiskCodeKey],
				edw_agg.[InternalCessionPercent],
				firp.[OutwardsReinsurancePremiumNotYetDueUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [OutwardsReinsurancePremiumNotYetDueUSD],
				(firp.[OutwardsReinsurancePremiumNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0) = 0 THEN -1.0 ELSE edw_agg.[ExternalCedeUnearnedGrossWrittenPremiumUSD] END/ISNULL(NULLIF(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0),1.0)) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
				(firp.[OutwardsReinsurancePremiumNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0) = 0 THEN 0.0 ELSE edw_agg.[ExternalCedeEarnedGrossWrittenPremiumUSD] END)/NULLIF(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
				firp.[OutwardsReinsuranceAcquisitionCostNotYetDueUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
				(firp.[OutwardsReinsuranceAcquisitionCostNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[ExternalCedeAcquisitionCostUSD],0) = 0 THEN -1.0 ELSE edw_agg.[ExternalCedeDeferredAcquisitionCostUSD] END/ISNULL(NULLIF(edw_agg.[ExternalCedeAcquisitionCostUSD],0),1.0)) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],
				(firp.[OutwardsReinsuranceAcquisitionCostNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[ExternalCedeAcquisitionCostUSD],0) = 0 THEN 0.0 ELSE edw_agg.[ExternalCedeIncurredAcquisitionCostUSD] END)/NULLIF(edw_agg.[ExternalCedeAcquisitionCostUSD], 0) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],
				firp.[OutwardsReinsurancePremiumDueUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [OutwardsReinsurancePremiumDueUSD],
				firp.[OutwardsReinsuranceAcquisitionCostDueUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [OutwardsReinsuranceAcquisitionCostDueUSD]
		FROM	
			(	SELECT 	@intEdw [DataSourceKey],
						mpd.[PLCY_NBR] COLLATE DATABASE_DEFAULT [PolicyNumber],
						curk.[ORIG_CURR_CD] COLLATE DATABASE_DEFAULT [OriginalCurrencyCode],
						CONVERT(VARCHAR(255), da.[DIRECT_MSTR_PLCY_OID]) COLLATE DATABASE_DEFAULT [PolicyContract_src_Code],
						CONVERT(VARCHAR(255), curk.[BE_ID]) COLLATE DATABASE_DEFAULT [OriginalCurrency_src_Code],
						CONVERT(VARCHAR(36), HASHBYTES('SHA1',
							ISNULL([L01], '') + '|' +
							ISNULL([L02], '') + '|' +
							ISNULL([L03], '') + '|' +
							ISNULL([L04], '') + '|' +
							ISNULL([L05], '') + '|' +
							ISNULL([L06], '') + '|' +
							ISNULL([L07], '') + '|' +
							ISNULL([L08], '') + '|' +
							ISNULL([L09], '') + '|' +
							ISNULL([L10], '') + '|' +
							ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
								)) [LedgerCode_HashValue],
						[solvency_II_regulatory_key],
						CONVERT(VARCHAR(255), part.PART_CD) COLLATE DATABASE_DEFAULT [Participant_src_Code],
						--[TRANSACTIONICP] [InternalCessionPercent], Not useful
						SUM(CASE WHEN tt.TXN_TYPE_CD = 'WP' AND da.[SettlementDue_DT] > @dtPeriodEnd THEN da.[TOT_UNALLOCATED_USD] END) [OutwardsReinsurancePremiumNotYetDueUSD],
						SUM(CASE WHEN tt.TXN_TYPE_CD = 'CED' AND da.[SettlementDue_DT] > @dtPeriodEnd THEN da.[TOT_UNALLOCATED_USD] END) [OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
						SUM(CASE WHEN tt.TXN_TYPE_CD = 'WP' AND da.[SettlementDue_DT] <= @dtPeriodEnd THEN da.[TOT_UNALLOCATED_USD] END) [OutwardsReinsurancePremiumDueUSD],
						SUM(CASE WHEN tt.TXN_TYPE_CD = 'CED' AND da.[SettlementDue_DT] <= @dtPeriodEnd THEN da.[TOT_UNALLOCATED_USD] END) [OutwardsReinsuranceAcquisitionCostDueUSD]
				FROM	[EIOPA].[stg].[RS_DIRECT_ACCOUNT] AS da
				JOIN	[EIOPA].[amlg].[dimLedger] ldg ON CONVERT(VARCHAR(255), da.[L01]) COLLATE DATABASE_DEFAULT = ldg.[LedgerCode]
				JOIN	[EIOPA].[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = ldg.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				JOIN	[EDW_PREPROD].[dbo].[MAP_TRANSACTION_TYPE_EDW] tt ON tt.BE_ID COLLATE DATABASE_DEFAULT = da.TXN_TYPE_OID COLLATE DATABASE_DEFAULT AND tt.END_DATE = '9999/12/31'
				JOIN	[EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] AS mpd ON mpd.BE_ID COLLATE DATABASE_DEFAULT = da.DIRECT_MSTR_PLCY_OID COLLATE DATABASE_DEFAULT
				JOIN	[EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY] oc ON oc.BE_ID COLLATE DATABASE_DEFAULT = da.ORIG_ORIG_CURR_OID COLLATE DATABASE_DEFAULT AND oc.END_DATE = '9999/12/31'
				JOIN	[EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] curk ON oc.[ORIG_CURR_CD] = curk.[ORIG_CURR_CD]
				JOIN	[EDW_PREPROD].[dbo].[MAP_TIME] acc ON acc.BE_ID COLLATE DATABASE_DEFAULT = da.ACCOUNTING_PERIOD_MONTH__ COLLATE DATABASE_DEFAULT
				JOIN	[EDW_PREPROD].[dbo].[MAP_ACCT_MSTR_EDW] mame on mame.BE_ID COLLATE DATABASE_DEFAULT = da.ACCT_MSTR_OID
				JOIN	[EDW_PREPROD].[dbo].[MAP_PARTICIPANT_EDW] part on part.BE_ID COLLATE DATABASE_DEFAULT = da.PART_OID
				WHERE   acc.[Month_Code] <= @vchMonthCode
				AND		da.[ProcessPeriod] = @intDateKey
				AND		mame.[MJR_AC_TYPE_NAME] <> 'Profit and Loss'
				AND NOT mame.[ACCT_CD] in ('AWACONAW','LEXN0001','WOFF') --blindly copied from AGED DEBT OUTWARD ANALYSIS report
				AND		mame.[MNR_AC_TYPE_NAME] = 'Reinsurer'
				AND NOT da.[TOT_UNALLOCATED_USD] = 0
				AND		tt.TXN_TYPE_CD IN ('WP', 'CED')
				GROUP BY mpd.[PLCY_NBR] COLLATE DATABASE_DEFAULT,
						curk.[ORIG_CURR_CD] COLLATE DATABASE_DEFAULT,
						CONVERT(VARCHAR(255), da.[DIRECT_MSTR_PLCY_OID]) COLLATE DATABASE_DEFAULT,
						CONVERT(VARCHAR(255), curk.[BE_ID]) COLLATE DATABASE_DEFAULT,
						CONVERT(VARCHAR(36), HASHBYTES('SHA1',
							ISNULL([L01], '') + '|' +
							ISNULL([L02], '') + '|' +
							ISNULL([L03], '') + '|' +
							ISNULL([L04], '') + '|' +
							ISNULL([L05], '') + '|' +
							ISNULL([L06], '') + '|' +
							ISNULL([L07], '') + '|' +
							ISNULL([L08], '') + '|' +
							ISNULL([L09], '') + '|' +
							ISNULL([L10], '') + '|' +
							ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
								)),
						[solvency_II_regulatory_key],
						CONVERT(VARCHAR(255), part.PART_CD) COLLATE DATABASE_DEFAULT
			) firp
		LEFT JOIN
			(	
				SELECT		uw.[PolicyNumber],
							uw.[CurrencyCode],
							SUM(uw.[ExternalCedeGrossWrittenPremiumUSD]*[InternalCessionPercent])/NULLIF(SUM([ExternalCedeGrossWrittenPremiumUSD]),0) [InternalCessionPercent],--we need a blended % as no icp stamped on rs_direct_account
							ISNULL(SUM(uw.[ExternalCedeEarnedGrossWrittenPremiumUSD]),0)-ISNULL(SUM(uw.[ExternalCedeUnearnedGrossWrittenPremiumUSD]),0) [ExternalCedeGrossWrittenPremiumUSD],
							SUM(uw.[ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
							SUM(uw.[ExternalCedeEarnedGrossWrittenPremiumUSD]) [ExternalCedeEarnedGrossWrittenPremiumUSD],
							ISNULL(SUM(uw.[ExternalCedeIncurredAcquisitionCostUSD]),0)-ISNULL(SUM(uw.[ExternalCedeDeferredAcquisitionCostUSD]),0) [ExternalCedeAcquisitionCostUSD],
							SUM(uw.[ExternalCedeDeferredAcquisitionCostUSD]) [ExternalCedeDeferredAcquisitionCostUSD],
							SUM(uw.[ExternalCedeIncurredAcquisitionCostUSD]) [ExternalCedeIncurredAcquisitionCostUSD]
				FROM		[tmpdb].[Financials] uw
				GROUP BY	uw.[PolicyNumber],
							uw.[CurrencyCode]
				HAVING		SUM(uw.[ExternalCedeUnearnedGrossWrittenPremiumUSD]) != 0
					OR		SUM(uw.[ExternalCedeEarnedGrossWrittenPremiumUSD]) != 0
					OR		SUM(uw.[ExternalCedeDeferredAcquisitionCostUSD]) != 0
					OR		SUM(uw.[ExternalCedeIncurredAcquisitionCostUSD]) != 0
		) edw_agg ON edw_agg.[PolicyNumber] = firp.[PolicyNumber]
					AND edw_agg.[CurrencyCode] = firp.[OriginalCurrencyCode]
		JOIN	[amlg].[dimPolicyContract] pc ON pc.[src_Code] = firp.[PolicyContract_src_Code] AND pc.IsCurrent = 1
		JOIN	[amlg].[dimLocation] rloc ON rloc.[LocationKey] = pc.[RiskLocationKey]
		JOIN	[amlg].[dimCountry] rcnt ON rloc.[CountryKey] = rcnt.[CountryKey]
		JOIN	[amlg].[dimLocation] aloc ON aloc.[LocationKey] = pc.[AssuredLocationKey]
		JOIN	[amlg].[dimCountry] acnt ON aloc.[CountryKey] = acnt.[CountryKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[HashValue] = firp.[LedgerCode_HashValue]
		JOIN	[amlg].[dimOrganisation] org ON pc.[OrganisationKey] = org.[OrganisationKey]
		JOIN	[amlg].[dimBranch] br ON br.[BranchKey] = org.[IssuingBranchKey]
		LEFT JOIN [amlg].[dimCurrency] cur ON  cur.[src_Code] = firp.[OriginalCurrency_src_Code] AND cur.IsCurrent = 1
		LEFT JOIN [amlg].[dimParticipant] part ON  part.[src_Code] = firp.[Participant_src_Code] AND part.IsCurrent = 1
		LEFT JOIN [EDW_PREPROD].[dbo].[solvency_II_regulatory_lookup] s2 ON s2.[solvency_II_regulatory_key] = firp.[solvency_II_regulatory_key]
		LEFT JOIN [amlg].[dimSolvencyClass] sc ON s2.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)] COLLATE DATABASE_DEFAULT = sc.[SolvencyClass] AND sc.[IsCurrent] = 1
		LEFT JOIN [amlg].[brdgeRiskSplit] risksplits on pc.PolicyContractKey = risksplits.PolicyContractKey
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()		

		INSERT INTO [amlg].[snapFutureInceptedPremium] WITH (TABLOCK)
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
				[OutwardsReinsurancePremiumNotYetDueUSD],
				[OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
				[OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],
				[OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],
				[OutwardsReinsurancePremiumDueUSD],
				[OutwardsReinsuranceAcquisitionCostDueUSD]
			)
		SELECT	@intAuditKey [InsertAuditKey],
				firp.[DataSourceKey],
				edw.[PolicyContractKey],
				edw.[YearKey],
				edw.[OriginalCurrencyKey],
				edw.[OrganisationKey],
				edw.[LedgerCodeKey],
				edw.[SolvencyClassKey],
				@intDateKey [AccountingDateKey],
				part.[ParticipantKey],
				edw.[SolvencyLocationKey],
				edw.[SCRLocationKey],
				edw.[RiskCodeKey],
				edw.[InternalCessionPercent],
				(firp.[OutwardsReinsurancePremiumNotYetDueUSD] * CASE WHEN ISNULL(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0)=0 THEN edw.default_numerator ELSE edw.[ExternalCedeGrossWrittenPremiumUSD] END)/ISNULL(NULLIF(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0), edw_agg.default_denominator) [OutwardsReinsurancePremiumNotYetDueUSD],
				(firp.[OutwardsReinsurancePremiumNotYetDueUSD] * CASE WHEN ISNULL(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0)=0 THEN -edw.default_numerator ELSE edw.[ExternalCedeUnearnedGrossWrittenPremiumUSD] END)/ISNULL(NULLIF(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0), edw_agg.default_denominator) [OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
				(firp.[OutwardsReinsurancePremiumNotYetDueUSD] * CASE WHEN ISNULL(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0)=0 THEN 0.0 ELSE edw.[ExternalCedeEarnedGrossWrittenPremiumUSD] END)/NULLIF(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0) [OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
				(firp.[OutwardsReinsuranceAcquisitionCostNotYetDueUSD] * CASE WHEN ISNULL(edw_agg.[ExternalCedeAcquisitionCostUSD],0)=0 THEN edw.default_numerator ELSE edw.[ExternalCedeAcquisitionCostUSD] END)/ISNULL(NULLIF(edw_agg.[ExternalCedeAcquisitionCostUSD],0), edw_agg.default_denominator) [OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
				(firp.[OutwardsReinsuranceAcquisitionCostNotYetDueUSD] * CASE WHEN ISNULL(edw_agg.[ExternalCedeAcquisitionCostUSD],0)=0 THEN -edw.default_numerator ELSE edw.[ExternalCedeDeferredAcquisitionCostUSD] END)/ISNULL(NULLIF(edw_agg.[ExternalCedeAcquisitionCostUSD],0), edw_agg.default_denominator) [OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],
				(firp.[OutwardsReinsuranceAcquisitionCostNotYetDueUSD] * CASE WHEN ISNULL(edw_agg.[ExternalCedeAcquisitionCostUSD],0)=0 THEN 0.0 ELSE edw.[ExternalCedeIncurredAcquisitionCostUSD] END)/NULLIF(edw_agg.[ExternalCedeAcquisitionCostUSD], 0) [OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],
				(firp.[OutwardsReinsurancePremiumDueUSD] * CASE WHEN ISNULL(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0)=0 THEN edw.default_numerator ELSE edw.[ExternalCedeGrossWrittenPremiumUSD] END)/ISNULL(NULLIF(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0), edw_agg.default_denominator) [OutwardsReinsurancePremiumDueUSD],
				(firp.[OutwardsReinsuranceAcquisitionCostDueUSD] * CASE WHEN ISNULL(edw_agg.[ExternalCedeAcquisitionCostUSD],0)=0 THEN edw.default_numerator ELSE edw.[ExternalCedeAcquisitionCostUSD] END)/ISNULL(NULLIF(edw_agg.[ExternalCedeAcquisitionCostUSD],0), edw_agg.default_denominator) [OutwardsReinsuranceAcquisitionCostDueUSD]
		FROM	
			(	
				SELECT  @intManualAdjustment [DataSourceKey],
						[PolicyNumber],
						[OriginalCurrencyCode],
						[ParticipantCode],
						[OutwardsReinsurancePremiumNotYetDueUSD],
						[OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
						[OutwardsReinsurancePremiumDueUSD],
						[OutwardsReinsuranceAcquisitionCostDueUSD]
				FROM	stg.FutureInceptedReinsurancePremium
				WHERE	[AsAtDate] = @dtPeriodEnd
				AND		[JurisdictionCode] = @vchJurisdictionCode
				AND		ETLLogId = @stgFutureInceptedReinsurancePremiumEtlLogId
			) firp
		JOIN
			(	
				SELECT	uw.[PolicyNumber],
						uw.[CurrencyCode],
						--uw.[ParticipantCode],
						COUNT(*) default_denominator,
						ISNULL(SUM(uw.[ExternalCedeEarnedGrossWrittenPremiumUSD]),0)-ISNULL(SUM(uw.[ExternalCedeUnearnedGrossWrittenPremiumUSD]),0) [ExternalCedeGrossWrittenPremiumUSD],
						SUM(uw.[ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
						SUM(uw.[ExternalCedeEarnedGrossWrittenPremiumUSD]) [ExternalCedeEarnedGrossWrittenPremiumUSD],
						ISNULL(SUM(uw.[ExternalCedeIncurredAcquisitionCostUSD]),0)-ISNULL(SUM(uw.[ExternalCedeDeferredAcquisitionCostUSD]),0) [ExternalCedeAcquisitionCostUSD],
						SUM(uw.[ExternalCedeDeferredAcquisitionCostUSD]) [ExternalCedeDeferredAcquisitionCostUSD],
						SUM(uw.[ExternalCedeIncurredAcquisitionCostUSD]) [ExternalCedeIncurredAcquisitionCostUSD]
				FROM		[tmpdb].[Financials] uw
				GROUP BY	uw.[PolicyNumber],
							uw.[CurrencyCode]
		) edw_agg ON edw_agg.[PolicyNumber] = firp.[PolicyNumber]
					AND edw_agg.[CurrencyCode] = firp.[OriginalCurrencyCode]
					--AND edw_agg.[ParticipantCode] = firp.[ParticipantCode]
		JOIN
		(	
			SELECT		uw.[PolicyNumber],
						uw.[YearKey],
						uw.[CurrencyCode],
						--uw.[ParticipantCode],
						uw.[DataSourceKey],
						uw.[PolicyContractKey],
						uw.[OriginalCurrencyKey],
						uw.[OrganisationKey],
						uw.[LedgerCodeKey],
						uw.[SolvencyClassKey],
						--uw.[ParticipantKey],
						uw.[SolvencyLocationKey],
						uw.[SCRLocationKey],
						uw.[RiskCodeKey],
						uw.[InternalCessionPercent],
						COUNT(*) default_numerator,
						ISNULL(SUM(uw.[ExternalCedeEarnedGrossWrittenPremiumUSD]),0)-ISNULL(SUM(uw.[ExternalCedeUnearnedGrossWrittenPremiumUSD]),0) [ExternalCedeGrossWrittenPremiumUSD],
						SUM(uw.[ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
						SUM(uw.[ExternalCedeEarnedGrossWrittenPremiumUSD]) [ExternalCedeEarnedGrossWrittenPremiumUSD],
						ISNULL(SUM(uw.[ExternalCedeIncurredAcquisitionCostUSD]),0)-ISNULL(SUM(uw.[ExternalCedeDeferredAcquisitionCostUSD]),0) [ExternalCedeAcquisitionCostUSD],
						SUM(uw.[ExternalCedeDeferredAcquisitionCostUSD]) [ExternalCedeDeferredAcquisitionCostUSD],
						SUM(uw.[ExternalCedeIncurredAcquisitionCostUSD]) [ExternalCedeIncurredAcquisitionCostUSD]
			FROM		[tmpdb].[Financials] uw
			GROUP BY	uw.[PolicyNumber],
						uw.[YearKey],
						uw.[CurrencyCode],
						--uw.[ParticipantCode],
						uw.[DataSourceKey],
						uw.[PolicyContractKey],
						uw.[OriginalCurrencyKey],
						uw.[OrganisationKey],
						uw.[LedgerCodeKey],
						uw.[SolvencyClassKey],
						--uw.[ParticipantKey],
						uw.[SolvencyLocationKey],
						uw.[SCRLocationKey],
						uw.[RiskCodeKey],
						uw.[InternalCessionPercent]
		) edw ON edw.[PolicyNumber] = firp.[PolicyNumber]
				AND edw.[CurrencyCode] = firp.[OriginalCurrencyCode]
				--AND edw.[ParticipantCode] = firp.[ParticipantCode]
		JOIN	[amlg].[dimParticipant] part ON part.[ParticipantCode] = firp.[ParticipantCode] AND part.[IsCurrent] = 1
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()		

		/* For Lloyd's assume the last 3 months movement of External Cede Premium is payable but not yet due*/
		IF @vchJurisdictionCode = 'Lloyds'
		BEGIN
			INSERT INTO [amlg].[snapFutureInceptedPremium] WITH (TABLOCK)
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
					[OutwardsReinsurancePremiumNotYetDueUSD],
					[OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
					[OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
					[OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
					[OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],
					[OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],
					[OutwardsReinsurancePremiumDueUSD],
					[OutwardsReinsuranceAcquisitionCostDueUSD]
				)
			SELECT	@intAuditKey [InsertAuditKey],
					firp.[DataSourceKey],
					firp.[PolicyContractKey],
					firp.[YearKey],
					firp.[OriginalCurrencyKey],
					firp.[OrganisationKey],
					firp.[LedgerCodeKey],
					firp.[SolvencyClassKey],
					@intDateKey [AccountingDateKey],
					firp.[ParticipantKey],
					firp.[SolvencyLocationKey],
					firp.[SCRLocationKey],
					firp.[RiskCodeKey],
					firp.[InternalCessionPercent],
					CASE WHEN ISNULL(edw_agg.[ExternalCedeGrossWrittenPremiumUSD], 0) != 0 
						THEN (firp.[OutwardsReinsurancePremiumNotYetDueUSD]*edw_agg.[ExternalCedeGrossWrittenPremiumUSD])/NULLIF(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0)
						ELSE (firp.[OutwardsReinsurancePremiumNotYetDueUSD]*ISNULL(NULLIF(edw_agg.[GrossWrittenPremiumUSD],0),1.0))/ISNULL(NULLIF(edw_agg.[GrossWrittenPremiumUSD],0),1.0)
						END [OutwardsReinsurancePremiumNotYetDueUSD],
					CASE WHEN ISNULL(edw_agg.[ExternalCedeGrossWrittenPremiumUSD], 0) != 0 
						THEN (firp.[OutwardsReinsurancePremiumNotYetDueUSD]*edw_agg.[ExternalCedeUnearnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0)
						ELSE (firp.[OutwardsReinsurancePremiumNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[GrossWrittenPremiumUSD],0)=0 THEN -1.0 ELSE edw_agg.[UnearnedGrossWrittenPremiumUSD] END)/ISNULL(NULLIF(edw_agg.[GrossWrittenPremiumUSD],0),1.0)
						END [OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
					CASE WHEN ISNULL(edw_agg.[ExternalCedeGrossWrittenPremiumUSD], 0) != 0 
						THEN (firp.[OutwardsReinsurancePremiumNotYetDueUSD]*edw_agg.[ExternalCedeEarnedGrossWrittenPremiumUSD])/NULLIF(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0)
						ELSE (firp.[OutwardsReinsurancePremiumNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[GrossWrittenPremiumUSD],0)=0 THEN 0.0 ELSE edw_agg.[EarnedGrossWrittenPremiumUSD] END)/ISNULL(NULLIF(edw_agg.[GrossWrittenPremiumUSD],0),1.0)
						END [OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
					CASE WHEN ISNULL(edw_agg.[ExternalCedeAcquisitionCostUSD], 0) != 0 
						THEN (firp.[OutwardsReinsuranceAcquisitionCostNotYetDueUSD]*edw_agg.[ExternalCedeAcquisitionCostUSD])/NULLIF(edw_agg.[ExternalCedeAcquisitionCostUSD],0)
						ELSE (firp.[OutwardsReinsuranceAcquisitionCostNotYetDueUSD]*ISNULL(NULLIF(edw_agg.[AcquisitionCostUSD],0),1.0))/ISNULL(NULLIF(edw_agg.[AcquisitionCostUSD],0),1.0)
						END [OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
					CASE WHEN ISNULL(edw_agg.[ExternalCedeAcquisitionCostUSD], 0) != 0 
						THEN (firp.[OutwardsReinsuranceAcquisitionCostNotYetDueUSD]*edw_agg.[ExternalCedeDeferredAcquisitionCostUSD])/NULLIF(edw_agg.[ExternalCedeAcquisitionCostUSD],0) 
						ELSE (firp.[OutwardsReinsuranceAcquisitionCostNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[AcquisitionCostUSD],0)=0 THEN -1.0 ELSE edw_agg.[DeferredAcquisitionCostUSD] END)/ISNULL(NULLIF(edw_agg.[AcquisitionCostUSD],0),1.0)
						END [OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],
					CASE WHEN ISNULL(edw_agg.[ExternalCedeAcquisitionCostUSD], 0) != 0 
						THEN (firp.[OutwardsReinsuranceAcquisitionCostNotYetDueUSD]*edw_agg.[ExternalCedeIncurredAcquisitionCostUSD])/NULLIF(edw_agg.[ExternalCedeAcquisitionCostUSD], 0)
						ELSE (firp.[OutwardsReinsuranceAcquisitionCostNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[AcquisitionCostUSD],0)=0 THEN 0.0 ELSE edw_agg.[IncurredAcquisitionCostUSD] END)/ISNULL(NULLIF(edw_agg.[AcquisitionCostUSD],0),1.0)
						END  [OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],
					CASE WHEN ISNULL(edw_agg.[ExternalCedeGrossWrittenPremiumUSD], 0) != 0 
						THEN (firp.[OutwardsReinsurancePremiumDueUSD]*edw_agg.[ExternalCedeGrossWrittenPremiumUSD])/NULLIF(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0)
						ELSE (firp.[OutwardsReinsurancePremiumDueUSD]*ISNULL(NULLIF(edw_agg.[GrossWrittenPremiumUSD],0),1.0))/ISNULL(NULLIF(edw_agg.[GrossWrittenPremiumUSD],0),1.0)
						END [OutwardsReinsurancePremiumDueUSD],
					CASE WHEN ISNULL(edw_agg.[ExternalCedeAcquisitionCostUSD], 0) != 0 
						THEN (firp.[OutwardsReinsuranceAcquisitionCostDueUSD]*edw_agg.[ExternalCedeAcquisitionCostUSD])/NULLIF(edw_agg.[ExternalCedeAcquisitionCostUSD],0)
						ELSE (firp.[OutwardsReinsuranceAcquisitionCostDueUSD]*ISNULL(NULLIF(edw_agg.[AcquisitionCostUSD],0),1.0))/ISNULL(NULLIF(edw_agg.[AcquisitionCostUSD],0),1.0)
						END  [OutwardsReinsuranceAcquisitionCostDueUSD]
			FROM	
				(	
					SELECT		pc.[PolicyNumber],
								uw.[YearKey],
								cur.[CurrencyCode],
								--uw.[ParticipantCode],
								uw.[DataSourceKey],
								uw.[PolicyContractKey],
								uw.[OriginalCurrencyKey],
								uw.[OrganisationKey],
								uw.[LedgerCodeKey],
								uw.[SolvencyClassKey],
								uw.[ParticipantKey],
								uw.[SolvencyLocationKey],
								uw.[SCRLocationKey],
								uw.[RiskCodeKey],
								uw.[InternalCessionPercent],
								[OutwardsReinsurancePremiumNotYetDueUSD] = SUM(uw.[ExternalCedeGrossWrittenPremiumUSD]),
								[OutwardsReinsuranceAcquisitionCostNotYetDueUSD] = CONVERT(DECIMAL(18,4), SUM(ISNULL(uw.[ExternalCedeBrokerageUSD],0) + ISNULL(uw.[ExternalCedeCommissionUSD],0) + ISNULL(uw.[CedingCommissionUSD],0))),
								[OutwardsReinsurancePremiumDueUSD] = CONVERT(DECIMAL(18,4), 0),
								[OutwardsReinsuranceAcquisitionCostDueUSD] = CONVERT(DECIMAL(18,4), 0)
					FROM		[amlg].[fctUnderwriting] uw
					JOIN		[amlg].[dimPolicyContract] pc ON pc.[PolicyContractKey] = uw.[PolicyContractKey]
					JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = uw.[LedgerCodeKey]
					JOIN		[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
					JOIN		[amlg].[dimCurrency] cur ON cur.[CurrencyKey] = uw.[OriginalCurrencyKey]
					--JOIN		[amlg].[dimParticipant] part ON part.[ParticipantKey] = uw.[ParticipantKey]
					WHERE		uw.[AccountingDateKey] >= CONVERT(INT, CONVERT(VARCHAR(6), DATEADD(MONTH, -2, @dtPeriodEnd),112)+'00') AND uw.[AccountingDateKey] <= @intDateKey
					GROUP BY	pc.[PolicyNumber],
								uw.[YearKey],
								cur.[CurrencyCode],
								--uw.[ParticipantCode],
								uw.[DataSourceKey],
								uw.[PolicyContractKey],
								uw.[OriginalCurrencyKey],
								uw.[OrganisationKey],
								uw.[LedgerCodeKey],
								uw.[SolvencyClassKey],
								uw.[ParticipantKey],
								uw.[SolvencyLocationKey],
								uw.[SCRLocationKey],
								uw.[RiskCodeKey],
								uw.[InternalCessionPercent]
					HAVING		SUM(ISNULL(uw.[ExternalCedeGrossWrittenPremiumUSD],0)) != 0
					OR			SUM(ISNULL(uw.[ExternalCedeBrokerageUSD],0)) != 0
					OR			SUM(ISNULL(uw.[ExternalCedeCommissionUSD],0)) != 0
					OR			SUM(ISNULL(uw.[CedingCommissionUSD],0)) != 0
				) firp
			LEFT JOIN
				(	
					SELECT		uw.[PolicyNumber],
								uw.[CurrencyCode],
								--uw.[ParticipantCode],
								ISNULL(SUM(uw.[ExternalCedeEarnedGrossWrittenPremiumUSD]),0)-ISNULL(SUM(uw.[ExternalCedeUnearnedGrossWrittenPremiumUSD]),0) [ExternalCedeGrossWrittenPremiumUSD],
								SUM(uw.[ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
								SUM(uw.[ExternalCedeEarnedGrossWrittenPremiumUSD]) [ExternalCedeEarnedGrossWrittenPremiumUSD],
								ISNULL(SUM(uw.[ExternalCedeIncurredAcquisitionCostUSD]),0)-ISNULL(SUM(uw.[ExternalCedeDeferredAcquisitionCostUSD]),0) [ExternalCedeAcquisitionCostUSD],
								SUM(uw.[ExternalCedeDeferredAcquisitionCostUSD]) [ExternalCedeDeferredAcquisitionCostUSD],
								SUM(uw.[ExternalCedeIncurredAcquisitionCostUSD]) [ExternalCedeIncurredAcquisitionCostUSD],
								ISNULL(SUM(uw.[EarnedGrossWrittenPremiumUSD]),0)-ISNULL(SUM(uw.[UnearnedGrossWrittenPremiumUSD]),0) [GrossWrittenPremiumUSD],
								SUM(uw.[UnearnedGrossWrittenPremiumUSD]) [UnearnedGrossWrittenPremiumUSD],
								SUM(uw.[EarnedGrossWrittenPremiumUSD]) [EarnedGrossWrittenPremiumUSD],
								ISNULL(SUM(uw.[IncurredAcquisitionCostUSD]),0)-ISNULL(SUM(uw.[DeferredAcquisitionCostUSD]),0) [AcquisitionCostUSD],
								SUM(uw.[DeferredAcquisitionCostUSD]) [DeferredAcquisitionCostUSD],
								SUM(uw.[IncurredAcquisitionCostUSD]) [IncurredAcquisitionCostUSD]
					FROM		[tmpdb].[Financials] uw
					GROUP BY	uw.[PolicyNumber],
								uw.[CurrencyCode]
					HAVING		SUM(uw.[ExternalCedeUnearnedGrossWrittenPremiumUSD]) != 0
						OR		SUM(uw.[ExternalCedeEarnedGrossWrittenPremiumUSD]) != 0
						OR		SUM(uw.[ExternalCedeDeferredAcquisitionCostUSD]) != 0
						OR		SUM(uw.[ExternalCedeIncurredAcquisitionCostUSD]) != 0
						OR		SUM(uw.[UnearnedGrossWrittenPremiumUSD]) != 0
						OR		SUM(uw.[EarnedGrossWrittenPremiumUSD]) != 0
						OR		SUM(uw.[DeferredAcquisitionCostUSD]) != 0
						OR		SUM(uw.[IncurredAcquisitionCostUSD])!= 0
			) edw_agg ON edw_agg.[PolicyNumber] = firp.[PolicyNumber]
						AND edw_agg.[CurrencyCode] = firp.[CurrencyCode]
						--AND edw_agg.[ParticipantCode] = firp.[ParticipantCode]

			SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
		END
		
		
		---- Not yet due
		IF OBJECT_ID('tempdb..#edwNotYetDue') IS NOT NULL
			DROP TABLE #edwNotYetDue


		SELECT		pc.[PolicyNumber],
					uw.[YearKey],
					uw.[DataSourceKey],
					uw.[PolicyContractKey],
					uw.[OriginalCurrencyKey],
					uw.[OrganisationKey],
					uw.[LedgerCodeKey],
					uw.[SolvencyClassKey],
					uw.[ParticipantKey],
					uw.[SolvencyLocationKey],
					uw.[SCRLocationKey],
					uw.[RiskCodeKey],
					uw.[InternalCessionPercent],
					SUM([InternalCedeGrossWrittenPremiumUSD]) AS OutwardsReinsuranceInternalCedeGrossWrittenPremiumNotYetDueUSD,
					SUM([InternalCedeCedingCommissionUSD]) AS OutwardsReinsuranceInternalCedeCedingCommissionNotYetDueUSD,
					SUM([ICPCedingCommissionIncomeUSD])  AS OutwardsReinsuranceICPCedingCommissionIncomeNotYetDueUSD
		INTO		#edwNotYetDue
		FROM		[amlg].[fctUnderwriting] uw
		JOIN		[amlg].[dimPolicyContract] pc ON pc.[PolicyContractKey] = uw.[PolicyContractKey]
		JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = uw.[LedgerCodeKey]
		JOIN		[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN		[amlg].[dimDataSource] ds ON ds.[DataSourceKey] = uw.[DataSourceKey] 
		LEFT JOIN	[MDS].[mdm].[Not_Yet_Due_Number_Of_Months] nyd ON nyd.[Jurisdiction_Name] = @vchJurisdictionCode AND nyd.[Year Of Account] = UW.YearKey
		WHERE		uw.[AccountingDateKey] >= CASE WHEN nyd.[Number Of Months Not Yet Due] = 'ALL MONTHS' THEN 00000000 ELSE CONVERT(INT, CONVERT(VARCHAR(6), DATEADD(MONTH, 1-ISNULL(CONVERT(INT, nyd.[Number Of Months Not Yet Due]), 2), @dtPeriodEnd),112)+'00') END
		AND			uw.[AccountingDateKey] <= @intDateKey
		GROUP BY	pc.PolicyNumber,
					uw.YearKey,
					uw.DataSourceKey,
					uw.PolicyContractKey,
					uw.OriginalCurrencyKey,
					uw.OrganisationKey,
					uw.LedgerCodeKey,
					uw.SolvencyClassKey,
					uw.ParticipantKey,
					uw.SolvencyLocationKey,
					uw.SCRLocationKey,
					uw.[RiskCodeKey],
					uw.[InternalCessionPercent]
		HAVING		SUM(uw.[InternalCedeGrossWrittenPremiumUSD]) != 0
		OR			SUM(uw.[InternalCedeCedingCommissionUSD]) != 0
		OR			SUM(uw.[ICPCedingCommissionIncomeUSD]) != 0
		
		

		INSERT INTO [amlg].[snapFutureInceptedPremium] WITH (TABLOCK)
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
				firicp.[DataSourceKey],
				firicp.[PolicyContractKey],
				firicp.[YearKey],
				firicp.[OriginalCurrencyKey],
				firicp.[OrganisationKey],
				firicp.[LedgerCodeKey],
				firicp.[SolvencyClassKey],
				@intDateKey [AccountingDateKey],
				firicp.[ParticipantKey],
				firicp.[SolvencyLocationKey],
				firicp.[SCRLocationKey],
				firicp.[RiskCodeKey],
				firicp.[InternalCessionPercent],
				(firicp.[OutwardsReinsuranceInternalCedeGrossWrittenPremiumNotYetDueUSD]*ISNULL(NULLIF(edw_agg.[InternalCedeGrossWrittenPremiumUSD],0),1.0))/ISNULL(NULLIF(edw_agg.[InternalCedeGrossWrittenPremiumUSD],0),1.0) [OutwardsReinsuranceInternalCedePremiumNotYetDueUSD],
				(firicp.[OutwardsReinsuranceInternalCedeGrossWrittenPremiumNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[InternalCedeGrossWrittenPremiumUSD],0)=0 THEN -1.0 ELSE edw_agg.[InternalCedeUnearnedGrossWrittenPremiumUSD] END)/ISNULL(NULLIF(edw_agg.[InternalCedeGrossWrittenPremiumUSD],0),1.0) [OutwardsReinsuranceInternalCedeUnearnedPremiumNotYetDueUSD],
				(firicp.[OutwardsReinsuranceInternalCedeGrossWrittenPremiumNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[InternalCedeGrossWrittenPremiumUSD],0)=0 THEN 0.0 ELSE edw_agg.[InternalCedeEarnedGrossWrittenPremiumUSD] END)/ISNULL(NULLIF(edw_agg.[InternalCedeGrossWrittenPremiumUSD],0),1.0) [OutwardsReinsuranceInternalCedeEarnedPremiumNotYetDueUSD],
				(firicp.[OutwardsReinsuranceInternalCedeCedingCommissionNotYetDueUSD]*ISNULL(NULLIF(edw_agg.[InternalCedeCedingCommissionUSD],0),1.0))/ISNULL(NULLIF(edw_agg.[InternalCedeCedingCommissionUSD],0),1.0) [OutwardsReinsuranceInternalCedeCedingCommissionNotYetDueUSD],
				(firicp.[OutwardsReinsuranceInternalCedeCedingCommissionNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[InternalCedeCedingCommissionUSD],0)=0 THEN -1.0 ELSE edw_agg.[DeferredAcquisitionCostCedingCommissionUSD] END)/ISNULL(NULLIF(edw_agg.[InternalCedeCedingCommissionUSD],0),1.0) [OutwardsReinsuranceDeferredAcquisitionCostCedingCommissionNotYetDueUSD],
				(firicp.[OutwardsReinsuranceInternalCedeCedingCommissionNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[InternalCedeCedingCommissionUSD],0)=0 THEN 0.0 ELSE edw_agg.[IncurredAcquisitionCostCedingCommissionUSD] END)/ISNULL(NULLIF(edw_agg.[InternalCedeCedingCommissionUSD],0),1.0) [OutwardsReinsuranceIncurredAcquisitionCostCedingCommissionNotYetDueUSD],
				(firicp.[OutwardsReinsuranceICPCedingCommissionIncomeNotYetDueUSD]*ISNULL(NULLIF(edw_agg.[ICPCedingCommissionIncomeUSD],0),1.0))/ISNULL(NULLIF(edw_agg.[ICPCedingCommissionIncomeUSD],0),1.0) [OutwardsReinsuranceICPCedingCommissionIncomeNotYetDueUSD],
				(firicp.[OutwardsReinsuranceICPCedingCommissionIncomeNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[ICPCedingCommissionIncomeUSD],0)=0 THEN -1.0 ELSE edw_agg.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD] END)/ISNULL(NULLIF(edw_agg.[ICPCedingCommissionIncomeUSD],0),1.0) [OutwardsReinsuranceDeferredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],
				(firicp.[OutwardsReinsuranceICPCedingCommissionIncomeNotYetDueUSD]*CASE WHEN ISNULL(edw_agg.[ICPCedingCommissionIncomeUSD],0)=0 THEN 0.0 ELSE edw_agg.[IncurredAcquisitionCostICPCedingCommissionIncomeUSD] END)/ISNULL(NULLIF(edw_agg.[ICPCedingCommissionIncomeUSD],0),1.0) [OutwardsReinsuranceIncurredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD]

		FROM	
			#edwNotYetDue firicp
		JOIN
			(
			SELECT		pc.[PolicyNumber],
						SUM(ISNULL(earn.[InternalCedeEarnedGrossWrittenPremiumUSD],0)-ISNULL(earn.[InternalCedeUnearnedGrossWrittenPremiumUSD],0)) [InternalCedeGrossWrittenPremiumUSD],
						SUM(earn.[InternalCedeEarnedGrossWrittenPremiumUSD]) [InternalCedeEarnedGrossWrittenPremiumUSD],
						SUM(earn.[InternalCedeUnearnedGrossWrittenPremiumUSD]) [InternalCedeUnearnedGrossWrittenPremiumUSD],
						SUM(ISNULL(earn.[IncurredAcquisitionCostCedingCommissionUSD],0)-ISNULL(earn.[DeferredAcquisitionCostCedingCommissionUSD],0)) [InternalCedeCedingCommissionUSD],
						SUM(earn.[DeferredAcquisitionCostCedingCommissionUSD]) [DeferredAcquisitionCostCedingCommissionUSD],
						SUM(earn.[IncurredAcquisitionCostCedingCommissionUSD]) [IncurredAcquisitionCostCedingCommissionUSD],
						SUM(ISNULL(earn.[IncurredAcquisitionCostICPCedingCommissionIncomeUSD],0)-ISNULL(earn.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0)) [ICPCedingCommissionIncomeUSD],
						SUM(earn.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD]) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
						SUM(earn.[IncurredAcquisitionCostICPCedingCommissionIncomeUSD]) [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			FROM		[amlg].[fctEarnings] earn
			JOIN		[amlg].[dimPolicyContract] pc ON pc.[PolicyContractKey] = earn.[PolicyContractKey]
			JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = earn.[LedgerCodeKey]
			JOIN		[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN		[amlg].[dimDataSource] ds ON ds.[DataSourceKey] = earn.[DataSourceKey] AND ds.[DataSourceName] IN ('EDW', 'Policy Specific Adjustment')
			WHERE		earn.[AccountingDateKey] <= @intDateKey
			GROUP BY	pc.[PolicyNumber]	
			) edw_agg ON edw_agg.[PolicyNumber] = firicp.[PolicyNumber]
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
		

		IF NOT @intPreviousVersion IS NULL
		BEGIN
			UPDATE	[amlg].[dimAudit]
			SET		[IsLatest] = 0
			WHERE	[AuditKey] = @intPreviousVersion
		END

		UPDATE STATISTICS [amlg].[snapFutureInceptedPremium]

	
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

