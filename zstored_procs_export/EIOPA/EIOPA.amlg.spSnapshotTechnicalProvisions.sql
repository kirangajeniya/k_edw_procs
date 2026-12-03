-- Database: EIOPA
-- Schema: amlg
-- Procedure: spSnapshotTechnicalProvisions


CREATE PROCEDURE [amlg].[spSnapshotTechnicalProvisions]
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
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
	**		2020-07-08  Colin Daley			EDW-5059: Adding a Loss Pick update
	**		2021-05-14	Colin Daley			SD-145061: encoding the credit rating bodge for Lloyds - set XA to A Rating 
	**		2021-11-08	Colin Daley			SD-163584: adding orig currency versions of OSLR measures
	**		2022-08-24  Colin Daley         SD-192178: Adding L01 and LedgerCodeKey
	**		20220928 kebroderick SD-203740 Force hotfix deploy #HOTFIX#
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
				@vchInternalCedeParticipantCode VARCHAR(255),
				@pctDefaultICP DECIMAL(18,8),
				@vchMonthCode VARCHAR(255),
				@vchProcName VARCHAR(255) = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)

		SELECT @vchMonthCode = [MonthCode]
		FROM amlg.[dimDate]
		WHERE [DateKey] = @intDateKey

		EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intAuditKey OUTPUT, @vchProcName = @vchProcName

		SELECT	@intPreviousVersion = MAX(tp.[InsertAuditKey])
		FROM	[amlg].[snapTechnicalProvisions] tp
		JOIN	[amlg].[dimAudit] aud ON tp.[InsertAuditKey] = aud.[AuditKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = tp.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		WHERE	tp.[AccountingDateKey] = @intDateKey
		AND		aud.[IsLatest] = 1

		IF @vchJurisdictionCode = 'EIOPA'
		BEGIN
			SELECT	@vchInternalCedeParticipantCode = 'AWBDA',
					@pctDefaultICP = 0.85
		END
		IF @vchJurisdictionCode = 'LLOYDS'
		BEGIN
			SELECT	@vchInternalCedeParticipantCode = 'AWAC',
					@pctDefaultICP = 0.3
		END

		TRUNCATE TABLE [tmpdb].[TechnicalProvisions]

		EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intAuditKey OUTPUT, @vchProcName = @vchProcName

		SELECT	@intPreviousVersion = MAX(tp.[InsertAuditKey])
		FROM	[amlg].[snapTechnicalProvisions] tp
		JOIN	[amlg].[dimAudit] aud ON tp.[InsertAuditKey] = aud.[AuditKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = tp.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		WHERE	tp.[AccountingDateKey] = @intDateKey
		AND		aud.[IsLatest] = 1

		IF @vchJurisdictionCode = 'EIOPA'
		BEGIN
			SELECT	@vchInternalCedeParticipantCode = 'AWBDA',
					@pctDefaultICP = 0.85
		END
		IF @vchJurisdictionCode = 'LLOYDS'
		BEGIN
			SELECT	@vchInternalCedeParticipantCode = 'AWAC',
					@pctDefaultICP = 0.3
		END

		TRUNCATE TABLE [tmpdb].[TechnicalProvisions]

		INSERT INTO [tmpdb].[TechnicalProvisions]
				   ([DataSourceKey]
				   ,[InsertAuditKey]
				   ,[PolicyContractKey]
				   ,[YearKey]
				   ,[ClaimDetailKey]
				   ,[OriginalCurrencyKey]
				   ,[OrganisationKey]
				   ,[LedgerCodeKey]
				   ,[SolvencyClassKey]
				   ,[AccountingDateKey]
				   ,[ParticipantKey]
				   ,[SolvencyLocationKey]
				   ,[SCRLocationKey]
				   ,[RiskCodeKey]
				   ,[InternalCessionPercent]
				   ,[GrossWrittenPremiumUSD]
				   ,[ReinstatementPremiumUSD]
				   ,[ExternalCedeGrossWrittenPremiumUSD]
				   ,[InternalCedeGrossWrittenPremiumUSD]
				   ,[BrokerageUSD]
				   ,[CommissionUSD]
				   ,[ExternalCedeBrokerageUSD]
				   ,[ExternalCedeCommissionUSD]
				   ,[CedingCommissionUSD]
				   ,[InternalCedeCedingCommissionUSD]
				   ,[ICPCedingCommissionIncomeUSD]
				   ,[TaxUSD]
				   ,[ExternalCedeTaxUSD]
				   ,[MiscellaneousExpensesUSD]
				   ,[ClaimsPaidExcLAEUSD]
				   ,[ExternalCedeClaimsPaidExcLAEUSD]
				   ,[InternalCedeClaimsPaidExcLAEUSD]
				   ,[OutstandingClaimsExcLAECurrentUSD]
				   ,[ExternalCedeOutstandingClaimsExcLAECurrentUSD]
				   ,[OutstandingClaimsExcLAEUSD]
				   ,[ExternalCedeOutstandingClaimsExcLAEUSD]
				   ,[InternalCedeOutstandingClaimsExcLAEUSD]
				   ,[LAEPaidUSD]
				   ,[ExternalCedeLAEPaidUSD]
				   ,[InternalCedeLAEPaidUSD]
				   ,[OutstandingLAECurrentUSD]
				   ,[ExternalCedeOutstandingLAECurrentUSD]
				   ,[OutstandingLAEUSD]
				   ,[ExternalCedeOutstandingLAEUSD]
				   ,[InternalCedeOutstandingLAEUSD]
				   ,[ClaimsHandlingChargeUSD]
				   ,[UnearnedGrossWrittenPremiumCurrentUSD]
				   ,[ICPUnearnedGrossWrittenPremiumUSD]
				   ,[ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD]
				   ,[DeferredAcquisitionCostCurrentUSD]
				   ,[ExternalCedeDeferredAcquisitionCostCurrentUSD]
				   ,[UnearnedGrossWrittenPremiumUSD]
				   ,[ExternalCedeUnearnedGrossWrittenPremiumUSD]
				   ,[InternalCedeUnearnedGrossWrittenPremiumUSD]
				   ,[DeferredAcquisitionCostUSD]
				   ,[ExternalCedeDeferredAcquisitionCostUSD]
				   ,[DeferredAcquisitionCostCedingCommissionUSD]
				   ,[DeferredAcquisitionCostICPCedingCommissionIncomeUSD]
				   ,[GrossIBNRMajorLossUSD]
				   ,[GrossIBNRExcMajorLossUSD]
				   ,[GrossIBNRUSD]
				   ,[ExternalCedeIBNRMajorLossUSD]
				   ,[ExternalCedeIBNRExcMajorLossUSD]
				   ,[ExternalCedeIBNRUSD]
				   ,[InternalCedeIBNRMajorLossUSD]
				   ,[InternalCedeIBNRExcMajorLossUSD]
				   ,[InternalCedeIBNRUSD]
				   ,[ULAEReserveUSD]
				   ,[InternalCedeULAEReserveUSD]
				   ,[ExternalCedeRecoverableOutstandingClaimsCurrentUSD]
				   ,[InternalCedeRecoverableOutstandingClaimsCurrentUSD]
				   ,[ExternalCedeRecoverableIBNRUSD]
				   ,[InternalCedeRecoverableIBNRUSD]
				   ,[PolicyNumber]
				   ,[PolicySource]
				   ,[UnderwritingYearKey]
				   ,[LineOfBusinessCode]
				   ,[InsurerCode]
				   ,[DayPeriodStart]
				   ,[MasterAffiliateFlag]
				   ,[BranchCode]
				   ,[AffiliateBranchCode]
				   ,[ProductGroup]
				   ,[Department]
				   ,[PropertyCasualtyFlag]
				   ,[ActuarialLOB]
				   ,[AwwFlag]
				   ,[AffiliateDepartmentCode]
				   ,[USBusinessTypeFlag]
				   ,[MasterRegion]
				   ,[AffiliateRegion]

				   ,[OutstandingClaimsExcLAEOrig]
				   ,[OutstandingLAEOrig]
				   ,[ExternalCedeOutstandingClaimsExcLAEOrig]
				   ,[ExternalCedeOutstandingLAEOrig]
				   ,[InternalCedeOutstandingClaimsExcLAEOrig]
				   ,[InternalCedeOutstandingLAEOrig]
				   ,[L01])
		SELECT	fin.[DataSourceKey],
				@intAuditKey [InsertAuditKey],
				fin.[PolicyContractKey],
				fin.[YearKey],
				fin.[ClaimDetailKey],
				fin.[OriginalCurrencyKey],
				fin.[OrganisationKey],
				fin.[LedgerCodeKey],
				fin.[SolvencyClassKey],
				@intDateKey [AccountingDateKey],
				fin.[ParticipantKey],
				fin.[SolvencyLocationKey],
				fin.[SCRLocationKey],
				fin.[RiskCodeKey],
				ISNULL(fin.[InternalCessionPercent], @pctDefaultICP) [InternalCessionPercent],
		
				SUM([GrossWrittenPremiumUSD]) [GrossWrittenPremiumUSD],
				SUM([ReinstatementPremiumUSD]) [ReinstatementPremiumUSD],
				SUM([ExternalCedeGrossWrittenPremiumUSD]) [ExternalCedeGrossWrittenPremiumUSD],
				SUM([InternalCedeGrossWrittenPremiumUSD]) [InternalCedeGrossWrittenPremiumUSD],
				SUM([BrokerageUSD]) [BrokerageUSD],
				SUM([CommissionUSD]) [CommissionUSD],
				SUM([ExternalCedeBrokerageUSD]) [ExternalCedeBrokerageUSD],
				SUM([ExternalCedeCommissionUSD]) [ExternalCedeCommissionUSD],
				SUM([CedingCommissionUSD]) [CedingCommissionUSD],
				SUM([InternalCedeCedingCommissionUSD]) [InternalCedeCedingCommissionUSD],
				SUM([ICPCedingCommissionIncomeUSD]) [ICPCedingCommissionIncomeUSD],
				SUM([TaxUSD]) [TaxUSD],
				SUM([ExternalCedeTaxUSD]) [ExternalCedeTaxUSD],
				SUM([MiscellaneousExpensesUSD]) [MiscellaneousExpensesUSD],
				SUM([ClaimsPaidExcLAEUSD]) [ClaimsPaidExcLAEUSD],
				SUM([ExternalCedeClaimsPaidExcLAEUSD]) [ExternalCedeClaimsPaidExcLAEUSD],
				SUM([InternalCedeClaimsPaidExcLAEUSD]) [InternalCedeClaimsPaidExcLAEUSD],
				SUM([OutstandingClaimsExcLAEOrig]*xr.ExchangeRate) [OutstandingClaimsExcLAECurrentUSD],
				SUM([ExternalCedeOutstandingClaimsExcLAEOrig]*xr.ExchangeRate) [ExternalCedeOutstandingClaimsExcLAECurrentUSD],
				SUM([OutstandingClaimsExcLAEUSD]) [OutstandingClaimsExcLAEUSD],
				SUM([ExternalCedeOutstandingClaimsExcLAEUSD]) [ExternalCedeOutstandingClaimsExcLAEUSD],
				SUM([InternalCedeOutstandingClaimsExcLAEUSD]) [InternalCedeOutstandingClaimsExcLAEUSD],
				SUM([LAEPaidUSD]) [LAEPaidUSD],
				SUM([ExternalCedeLAEPaidUSD]) [ExternalCedeLAEPaidUSD],
				SUM([InternalCedeLAEPaidUSD]) [InternalCedeLAEPaidUSD],
				SUM([OutstandingLAEOrig]*xr.ExchangeRate) [OutstandingLAECurrentUSD],
				SUM([ExternalCedeOutstandingLAEOrig]*xr.ExchangeRate) [ExternalCedeOutstandingLAECurrentUSD],
				SUM([OutstandingLAEUSD]) [OutstandingLAEUSD],
				SUM([ExternalCedeOutstandingLAEUSD]) [ExternalCedeOutstandingLAEUSD],
				SUM([InternalCedeOutstandingLAEUSD]) [InternalCedeOutstandingLAEUSD],
				SUM([ClaimsHandlingChargeUSD]) [ClaimsHandlingChargeUSD],
				SUM([UnearnedGrossWrittenPremiumOrig]*xr.ExchangeRate) [UnearnedGrossWrittenPremiumCurrentUSD],
				SUM([UnearnedGrossWrittenPremiumUSD]*-[InternalCessionPercent]) [ICPUnearnedGrossWrittenPremiumUSD],
				SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig]*xr.ExchangeRate) [ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD],
				SUM([DeferredAcquisitionCostOrig]*xr.ExchangeRate) [DeferredAcquisitionCostCurrentUSD],
				SUM([ExternalCedeDeferredAcquisitionCostOrig]*xr.ExchangeRate) [ExternalCedeDeferredAcquisitionCostCurrentUSD],
				SUM([UnearnedGrossWrittenPremiumUSD]) [UnearnedGrossWrittenPremiumUSD],
				SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
				SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]) [InternalCedeUnearnedGrossWrittenPremiumUSD],
				SUM([DeferredAcquisitionCostUSD]) [DeferredAcquisitionCostUSD],
				SUM([ExternalCedeDeferredAcquisitionCostUSD]) [ExternalCedeDeferredAcquisitionCostUSD],
				SUM([DeferredAcquisitionCostCedingCommissionUSD]) [DeferredAcquisitionCostCedingCommissionUSD],
				SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD]) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				SUM([GrossIBNRMajorLossUSD]) [GrossIBNRMajorLossUSD],
				CASE @vchJurisdictionCode WHEN 'LLOYDS' THEN SUM([GrossIBNROrig]*xr.ExchangeRate) ELSE SUM([GrossIBNRExcMajorLossUSD]) END  [GrossIBNRExcMajorLossUSD],
				CASE @vchJurisdictionCode WHEN 'LLOYDS' THEN SUM([GrossIBNROrig]*xr.ExchangeRate) ELSE SUM([GrossIBNRUSD]) END [GrossIBNRUSD],
				SUM([ExternalCedeIBNRMajorLossUSD]) [ExternalCedeIBNRMajorLossUSD],
				CASE @vchJurisdictionCode WHEN 'LLOYDS' THEN SUM([ExternalCedeIBNROrig]*xr.ExchangeRate) ELSE SUM([ExternalCedeIBNRExcMajorLossUSD]) END [ExternalCedeIBNRExcMajorLossUSD],
				CASE @vchJurisdictionCode WHEN 'LLOYDS' THEN SUM([ExternalCedeIBNROrig]*xr.ExchangeRate) ELSE SUM([ExternalCedeIBNRUSD]) END [ExternalCedeIBNRUSD],
				SUM([InternalCedeIBNRMajorLossUSD]) [InternalCedeIBNRMajorLossUSD],
				SUM([InternalCedeIBNRExcMajorLossUSD]) [InternalCedeIBNRExcMajorLossUSD],
				SUM([InternalCedeIBNRUSD]) [InternalCedeIBNRUSD],
				CASE @vchJurisdictionCode WHEN 'LLOYDS' THEN SUM([ULAEReserveOrig]*xr.ExchangeRate) ELSE SUM([ULAEReserveUSD]) END [ULAEReserveUSD],
				SUM([InternalCedeULAEReserveUSD]) [InternalCedeULAEReserveUSD],
		
				SUM(((ISNULL([ExternalCedeOutstandingClaimsExcLAEOrig],0)+ISNULL([ExternalCedeOutstandingLAEOrig],0))*xr.ExchangeRate)*(1-ISNULL([InternalCessionPercent],@pctDefaultICP))) [ExternalCedeRecoverableOutstandingClaimsCurrentUSD],
				SUM(ISNULL([InternalCedeOutstandingClaimsExcLAEUSD],0)+ISNULL([InternalCedeOutstandingLAEUSD],0)+((ISNULL([ExternalCedeOutstandingClaimsExcLAEOrig],0)+ISNULL([ExternalCedeOutstandingLAEOrig],0))*xr.ExchangeRate*ISNULL([InternalCessionPercent],@pctDefaultICP))) [InternalCedeRecoverableOutstandingClaimsCurrentUSD],
				SUM(CASE @vchJurisdictionCode WHEN 'LLOYDS' THEN [ExternalCedeIBNROrig]*xr.ExchangeRate ELSE [ExternalCedeIBNRUSD] END *(1-ISNULL([InternalCessionPercent],@pctDefaultICP))) [ExternalCedeRecoverableIBNRUSD],
				SUM(ISNULL([InternalCedeIBNRUSD],0) + (ISNULL(CASE @vchJurisdictionCode WHEN 'LLOYDS' THEN [ExternalCedeIBNROrig]*xr.ExchangeRate ELSE [ExternalCedeIBNRUSD] END ,0)*ISNULL([InternalCessionPercent],@pctDefaultICP))) [InternalCedeRecoverableIBNRUSD],
		
				pc.[PolicyNumber],
				pc.[PolicySource],
				pc.[UnderwritingYearKey],
				lob.[LineOfBusinessCode],
				ins.[InsurerCode],
				accdt.[DayPeriodStart],
				org.[MasterAffiliateFlag],
				org.[BranchCode],
				org.[AffiliateBranchCode],
				org.[ProductGroup],
				org.[Department],
				org.[PropertyCasualtyFlag], --[T9Code]
				org.[ActuarialLOB],
				org.[AwwFlag],
				org.[AffiliateDepartmentCode],
				org.[USBusinessTypeFlag],
				org.[MasterRegion],
				org.[AffiliateRegion],

				SUM([OutstandingClaimsExcLAEOrig]) [OutstandingClaimsExcLAEOrig],
				SUM([OutstandingLAEOrig]) [OutstandingLAEOrig],
				SUM([ExternalCedeOutstandingClaimsExcLAEOrig]) [ExternalCedeOutstandingClaimsExcLAEOrig],
				SUM([ExternalCedeOutstandingLAEOrig]) [ExternalCedeOutstandingLAEOrig],
				SUM([InternalCedeOutstandingClaimsExcLAEOrig]) [InternalCedeOutstandingClaimsExcLAEOrig],
				SUM([InternalCedeOutstandingLAEOrig]) [InternalCedeOutstandingLAEOrig],
				lc.[L01]			
		FROM	[amlg].[Financials] fin
		JOIN	[amlg].[dimPolicyContract] pc ON pc.[PolicyContractKey] = fin.[PolicyContractKey]
		JOIN	[amlg].[dimOrganisation] org ON fin.[OrganisationKey] = org.[OrganisationKey]
		JOIN	[amlg].[dimLineOfBusiness] lob ON lob.[LineOfBusinessKey] = org.[LineOfBusinessKey]
		JOIN	[amlg].[dimInsurer] ins ON ins.[InsurerKey] = org.[InsurerKey]
		JOIN	[amlg].[dimBranch] isb ON isb.[BranchKey] = org.[IssuingBranchKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = fin.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[amlg].[dimDate] accdt ON  accdt.[DateKey] = @intDateKey
		JOIN	[amlg].[dimDate] xrdt ON  accdt.[MonthPeriodStart] = xrdt.[Date]
		LEFT JOIN	[amlg].[fctExchangeRate] xr ON xr.[AccountingDateKey] = xrdt.[DateKey] AND xr.CurrencyKey = fin.OriginalCurrencyKey
		WHERE	fin.[AccountingDateKey] = @intDateKey
		GROUP BY fin.[DataSourceKey],
				fin.[PolicyContractKey],
				fin.[YearKey],
				fin.[ClaimDetailKey],
				fin.[OriginalCurrencyKey],
				fin.[OrganisationKey],
				fin.[LedgerCodeKey],
				fin.[SolvencyClassKey],
				fin.[ParticipantKey],
				fin.[SolvencyLocationKey],
				fin.[SCRLocationKey],
				fin.[RiskCodeKey],
				fin.[InternalCessionPercent],
				--ebdpp.[Bad Debt Provision Percent],
				--ibdpp.[Bad Debt Provision Percent],
				pc.[PolicyNumber],
				pc.[PolicySource],
				pc.[UnderwritingYearKey],
				lob.LineOfBusinessCode,
				ins.InsurerCode,
				accdt.[DayPeriodStart],
				org.[MasterAffiliateFlag],
				org.[BranchCode],
				org.[AffiliateBranchCode],
				org.[ProductGroup],
				org.[Department],
				org.[PropertyCasualtyFlag], --[T9Code]
				org.[ActuarialLOB],
				org.[AwwFlag],
				org.[AffiliateDepartmentCode],
				org.[USBusinessTypeFlag],
				org.[MasterRegion],
				org.[AffiliateRegion],
				lc.[L01]			

		/*
		Load Non TiRS BBNI from snapshot - TIRS comes from underlying fact tables seperately
		*/		
		INSERT INTO [tmpdb].[TechnicalProvisions]
		( 
			[DataSourceKey],
			[InsertAuditKey],
			[PolicyContractKey],
			[YearKey],
			[ClaimDetailKey],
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
	
			[CommittedGrossWrittenPremiumUSD],
			[ICPCommittedGrossWrittenPremiumUSD],
			[CommittedExternalCedeGrossWrittenPremiumUSD],
			[CommittedInternalCedeGrossWrittenPremiumUSD],
			[CommittedAcquisitionCostUSD],
			[CommittedExternalCedeAcquisitionCostUSD],
			[CommittedInternalCedeAcquisitionCostUSD],
			[CommittedInternalCedeCedingCommissionUSD],
			[CommittedICPCedingCommissionIncomeUSD],
	
			[PolicyNumber],
			[PolicySource],
			[UnderwritingYearKey],
			[LineOfBusinessCode],
			[InsurerCode],
			[DayPeriodStart],
			[MasterAffiliateFlag],
			[BranchCode],
			[AffiliateBranchCode],
			[ProductGroup],
			[Department],
			[PropertyCasualtyFlag], 
			[ActuarialLOB],
			[AwwFlag],
			[AffiliateDepartmentCode],
			[USBusinessTypeFlag],
			[MasterRegion],
			[AffiliateRegion],
			[L01]
		)			
		SELECT	bbni.[DataSourceKey],
				@intAuditKey [InsertAuditKey],
				bbni.[PolicyContractKey],
				bbni.[YearKey],
				-1,
				bbni.[OriginalCurrencyKey],
				bbni.[OrganisationKey],
				bbni.[LedgerCodeKey],
				bbni.[SolvencyClassKey],
				@intDateKey [AccountingDateKey],
				bbni.[ParticipantKey],
				bbni.[SolvencyLocationKey],
				bbni.[SCRLocationKey],
				bbni.[RiskCodeKey],
				ISNULL(bbni.[InternalCessionPercent], @pctDefaultICP) [InternalCessionPercent],
				SUM(bbni.[GrossWrittenPremiumUSD]) [CommittedGrossWrittenPremiumUSD],
				SUM(bbni.[GrossWrittenPremiumUSD]*-[InternalCessionPercent]) [ICPCommittedGrossWrittenPremiumUSD],
				SUM([ExternalCedeGrossWrittenPremiumUSD]) [CommittedExternalCedeGrossWrittenPremiumUSD],
				SUM([InternalCedeGrossWrittenPremiumUSD]) [CommittedInternalCedeGrossWrittenPremiumUSD],
				SUM(ISNULL([BrokerageUSD], 0) + ISNULL([CommissionUSD], 0) + ISNULL([TaxUSD], 0) + ISNULL([MiscellaneousExpensesUSD], 0)) [CommittedAcquisitionCostUSD],
				SUM(ISNULL([ExternalCedeAcquisitionCostUSD],0)) [CommittedExternalCedeAcquisitionCostUSD],
				SUM(ISNULL([InternalCedeAcquisitionCostUSD],0)) [CommittedInternalCedeAcquisitionCostUSD],
				SUM(ISNULL([InternalCedeCedingCommissionUSD],0)) [CommittedInternalCedeCedingCommissionUSD],
				SUM(ISNULL([ICPCedingCommissionIncomeUSD],0)) [CommittedICPCedingCommissionIncomeUSD],
		
				pc.[PolicyNumber],
				pc.[PolicySource],
				pc.[UnderwritingYearKey],
				lob.[LineOfBusinessCode],
				ins.[InsurerCode],
				accdt.[DayPeriodStart],
				org.[MasterAffiliateFlag],
				org.[BranchCode],
				org.[AffiliateBranchCode],
				org.[ProductGroup],
				org.[Department],
				org.[PropertyCasualtyFlag], --[T9Code]
				org.[ActuarialLOB],
				org.[AwwFlag],
				org.[AffiliateDepartmentCode],
				org.[USBusinessTypeFlag],
				org.[MasterRegion],
				org.[AffiliateRegion],
				lc.[L01]
		FROM	[amlg].[snapBoundButNotIncepted] bbni
		JOIN	[amlg].[dimAudit] aud ON aud.[AuditKey] = bbni.[InsertAuditKey] AND aud.[IsLatest] = 1
		JOIN	[amlg].[dimPolicyContract] pc ON pc.[PolicyContractKey] = bbni.[PolicyContractKey]
		JOIN	[amlg].[dimOrganisation] org ON bbni.[OrganisationKey] = org.[OrganisationKey]
		JOIN	[amlg].[dimLineOfBusiness] lob ON lob.[LineOfBusinessKey] = org.[LineOfBusinessKey]
		JOIN	[amlg].[dimInsurer] ins ON ins.[InsurerKey] = org.[InsurerKey]
		JOIN	[amlg].[dimBranch] isb ON isb.[BranchKey] = org.[IssuingBranchKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = bbni.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[amlg].[dimDate] accdt ON  accdt.[DateKey] = bbni.[AccountingDateKey]
		WHERE	[accdt].[MonthCode] = @vchMonthCode
		GROUP BY bbni.[DataSourceKey],
				bbni.[PolicyContractKey],
				bbni.[YearKey],
				bbni.[OriginalCurrencyKey],
				bbni.[OrganisationKey],
				bbni.[LedgerCodeKey],
				bbni.[SolvencyClassKey],
				bbni.[ParticipantKey],
				bbni.[SolvencyLocationKey],
				bbni.[SCRLocationKey],
				bbni.[RiskCodeKey],
				bbni.[InternalCessionPercent],
	
				pc.[PolicyNumber],
				pc.[PolicySource],
				pc.[UnderwritingYearKey],
				lob.[LineOfBusinessCode],
				ins.[InsurerCode],
				accdt.[DayPeriodStart],
				org.[MasterAffiliateFlag],
				org.[BranchCode],
				org.[AffiliateBranchCode],
				org.[ProductGroup],
				org.[Department],
				org.[PropertyCasualtyFlag], --[T9Code]
				org.[ActuarialLOB],
				org.[AwwFlag],
				org.[AffiliateDepartmentCode],
				org.[USBusinessTypeFlag],
				org.[MasterRegion],
				org.[AffiliateRegion],
				lc.[L01]


		INSERT INTO [tmpdb].[TechnicalProvisions]
		( 
			[DataSourceKey],
			[InsertAuditKey],
			[PolicyContractKey],
			[YearKey],
			[ClaimDetailKey],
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
			[NetWrittenPremiumDueUSD],
			[NetWrittenPremiumNotYetDueUSD],
			[AcquisitionCostNotYetDueUSD],
			[EarnedGrossWrittenPremiumNotYetDueUSD],
			[IncurredAcquisitionCostNotYetDueUSD],
			[UnearnedGrossWrittenPremiumNotYetDueUSD],
			[ICPUnearnedGrossWrittenPremiumNotYetDueUSD],
			[DeferredAcquisitionCostNotYetDueUSD],
			[ExternalCedeGrossWrittenPremiumNotYetDueUSD],
			[ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
			[InternalCedeGrossWrittenPremiumNotYetDueUSD],
			[InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
			[OutwardsReinsurancePremiumNotYetDueUSD],
			[OutwardsReinsurancePremiumDueUSD],
			[OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
			[OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
			[OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
			[OutwardsReinsuranceAcquisitionCostDueUSD],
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
			[OutwardsReinsuranceIncurredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],
			[PolicyNumber],
			[PolicySource],
			[UnderwritingYearKey],
			[LineOfBusinessCode],
			[InsurerCode],
			[DayPeriodStart],
			[MasterAffiliateFlag],
			[BranchCode],
			[AffiliateBranchCode],
			[ProductGroup],
			[Department],
			[PropertyCasualtyFlag], 
			[ActuarialLOB],
			[AwwFlag],
			[AffiliateDepartmentCode],
			[USBusinessTypeFlag],
			[MasterRegion],
			[AffiliateRegion],
			[L01]
		)			
		SELECT	fip.[DataSourceKey],
				@intAuditKey [InsertAuditKey],
				fip.[PolicyContractKey],
				fip.[YearKey],
				-1,
				fip.[OriginalCurrencyKey],
				fip.[OrganisationKey],
				fip.[LedgerCodeKey],
				fip.[SolvencyClassKey],
				@intDateKey [AccountingDateKey],
				fip.[ParticipantKey],
				fip.[SolvencyLocationKey],
				fip.[SCRLocationKey],
				fip.[RiskCodeKey],
				ISNULL(fip.[InternalCessionPercent], @pctDefaultICP) [InternalCessionPercent],
	
				SUM([GrossWrittenPremiumNotYetDueUSD]) [GrossWrittenPremiumNotYetDueUSD],
				SUM([NetWrittenPremiumDueUSD]) [NetWrittenPremiumDueUSD],
				SUM([NetWrittenPremiumNotYetDueUSD]) [NetWrittenPremiumNotYetDueUSD],
				SUM([AcquisitionCostNotYetDueUSD]) [AcquisitionCostNotYetDueUSD],
				SUM([EarnedGrossWrittenPremiumNotYetDueUSD]) [EarnedGrossWrittenPremiumNotYetDueUSD],
				SUM([IncurredAcquisitionCostNotYetDueUSD]) [IncurredAcquisitionCostNotYetDueUSD],
				SUM([UnearnedGrossWrittenPremiumNotYetDueUSD]) [UnearnedGrossWrittenPremiumNotYetDueUSD],
				SUM([ICPUnearnedGrossWrittenPremiumNotYetDueUSD]) [ICPUnearnedGrossWrittenPremiumNotYetDueUSD],
				SUM([DeferredAcquisitionCostNotYetDueUSD]) [DeferredAcquisitionCostNotYetDueUSD],
				SUM([ExternalCedeGrossWrittenPremiumNotYetDueUSD]) [ExternalCedeGrossWrittenPremiumNotYetDueUSD],
				SUM([ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD]) [ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				SUM([InternalCedeGrossWrittenPremiumNotYetDueUSD]) [InternalCedeGrossWrittenPremiumNotYetDueUSD],
				SUM([InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD]) [InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				SUM([OutwardsReinsurancePremiumNotYetDueUSD]) [OutwardsReinsurancePremiumNotYetDueUSD],
				SUM([OutwardsReinsurancePremiumDueUSD]) [OutwardsReinsurancePremiumDueUSD],
				SUM([OutwardsReinsuranceUnearnedPremiumNotYetDueUSD]) [OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
				SUM([OutwardsReinsuranceEarnedPremiumNotYetDueUSD]) [OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
				SUM([OutwardsReinsuranceAcquisitionCostNotYetDueUSD]) [OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
				SUM([OutwardsReinsuranceAcquisitionCostDueUSD]) [OutwardsReinsuranceAcquisitionCostDueUSD],
				SUM([OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD]) [OutwardsReinsuranceDeferredAcquisitionCostNotYetDueUSD],
				SUM([OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD]) [OutwardsReinsuranceIncurredAcquisitionCostNotYetDueUSD],
				SUM([OutwardsReinsuranceInternalCedePremiumNotYetDueUSD]) [OutwardsReinsuranceInternalCedePremiumNotYetDueUSD],
				SUM([OutwardsReinsuranceInternalCedeUnearnedPremiumNotYetDueUSD]) [OutwardsReinsuranceInternalCedeUnearnedPremiumNotYetDueUSD],
				SUM([OutwardsReinsuranceInternalCedeEarnedPremiumNotYetDueUSD]) [OutwardsReinsuranceInternalCedeEarnedPremiumNotYetDueUSD],
				SUM([OutwardsReinsuranceInternalCedeCedingCommissionNotYetDueUSD]) [OutwardsReinsuranceInternalCedeCedingCommissionNotYetDueUSD],
				SUM([OutwardsReinsuranceDeferredAcquisitionCostCedingCommissionNotYetDueUSD]) [OutwardsReinsuranceDeferredAcquisitionCostCedingCommissionNotYetDueUSD],
				SUM([OutwardsReinsuranceIncurredAcquisitionCostCedingCommissionNotYetDueUSD]) [OutwardsReinsuranceIncurredAcquisitionCostCedingCommissionNotYetDueUSD],
				SUM([OutwardsReinsuranceICPCedingCommissionIncomeNotYetDueUSD]) [OutwardsReinsuranceICPCedingCommissionIncomeNotYetDueUSD],
				SUM([OutwardsReinsuranceDeferredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD]) [OutwardsReinsuranceDeferredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],
				SUM([OutwardsReinsuranceIncurredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD]) [OutwardsReinsuranceIncurredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],
		
				pc.[PolicyNumber],
				pc.[PolicySource],
				pc.[UnderwritingYearKey],
				lob.[LineOfBusinessCode],
				ins.[InsurerCode],
				accdt.[DayPeriodStart],
				org.[MasterAffiliateFlag],
				org.[BranchCode],
				org.[AffiliateBranchCode],
				org.[ProductGroup],
				org.[Department],
				org.[PropertyCasualtyFlag], --[T9Code]
				org.[ActuarialLOB],
				org.[AwwFlag],
				org.[AffiliateDepartmentCode],
				org.[USBusinessTypeFlag],
				org.[MasterRegion],
				org.[AffiliateRegion],
				lc.[L01]
		FROM	[amlg].[snapFutureInceptedPremium] fip
		JOIN	[amlg].[dimAudit] aud ON aud.[AuditKey] = fip.[InsertAuditKey] AND aud.[IsLatest] = 1
		JOIN	[amlg].[dimPolicyContract] pc ON pc.[PolicyContractKey] = fip.[PolicyContractKey]
		JOIN	[amlg].[dimOrganisation] org ON fip.[OrganisationKey] = org.[OrganisationKey]
		JOIN	[amlg].[dimLineOfBusiness] lob ON lob.[LineOfBusinessKey] = org.[LineOfBusinessKey]
		JOIN	[amlg].[dimInsurer] ins ON ins.[InsurerKey] = org.[InsurerKey]
		JOIN	[amlg].[dimBranch] isb ON isb.[BranchKey] = org.[IssuingBranchKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = fip.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[amlg].[dimDate] accdt ON  accdt.[DateKey] = fip.[AccountingDateKey]
		WHERE	fip.[AccountingDateKey] = @intDateKey
		GROUP BY fip.[DataSourceKey],
				fip.[PolicyContractKey],
				fip.[YearKey],
				fip.[OriginalCurrencyKey],
				fip.[OrganisationKey],
				fip.[LedgerCodeKey],
				fip.[SolvencyClassKey],
				fip.[ParticipantKey],
				fip.[SolvencyLocationKey],
				fip.[SCRLocationKey],
				fip.[RiskCodeKey],
				fip.[InternalCessionPercent],
	
				pc.[PolicyNumber],
				pc.[PolicySource],
				pc.[UnderwritingYearKey],
				lob.[LineOfBusinessCode],
				ins.[InsurerCode],
				accdt.[DayPeriodStart],
				org.[MasterAffiliateFlag],
				org.[BranchCode],
				org.[AffiliateBranchCode],
				org.[ProductGroup],
				org.[Department],
				org.[PropertyCasualtyFlag], --[T9Code]
				org.[ActuarialLOB],
				org.[AwwFlag],
				org.[AffiliateDepartmentCode],
				org.[USBusinessTypeFlag],
				org.[MasterRegion],
				org.[AffiliateRegion],
				lc.[L01]

		----------------------------------------------------------------------------------
		UPDATE STATISTICS [tmpdb].[TechnicalProvisions]

		IF @vchJurisdictionCode = 'Lloyds'
		BEGIN
			UPDATE	tmp
			SET 	[ExternalBadDebtProvisionPercent] = ebdpp.[Bad Debt Provision Percent],
					[InternalBadDebtProvisionPercent] = ibdpp.[Bad Debt Provision Percent]
			FROM	[tmpdb].[TechnicalProvisions] tmp
			JOIN	[amlg].[dimOrganisation] org ON tmp.[OrganisationKey] = org.[OrganisationKey]
			LEFT JOIN	[MDS].[mdm].[Class_Of_Business] cob ON CONVERT(VARCHAR(255), cob.[Code]) COLLATE DATABASE_DEFAULT = ISNULL(NULLIF(org.[LloydsClassOfBusinessCode],''), '[BLANK]')
			LEFT JOIN	[amlg].[dimParticipant] epart ON tmp.[ParticipantKey] = epart.[ParticipantKey] 
			LEFT JOIN	[amlg].[dimCreditQuality] ecq ON epart.[CreditQualityKey] = ecq.[SKey]
			LEFT JOIN	[MDS].[mdm].[Credit_Rating_Sub_Rating] ecrsr ON ecq.[Rating] = CONVERT(VARCHAR(255), ecrsr.[Code]) COLLATE DATABASE_DEFAULT
			LEFT JOIN	[MDS].[mdm].[Bad_Debt_Provision_Percent] ebdpp ON ebdpp.[Tail_Id] = cob.[Tail_Id]
																	AND CONVERT(VARCHAR(255), ebdpp.[Jurisdiction_Code]) COLLATE DATABASE_DEFAULT = @vchJurisdictionCode
																	-- SD-145061: encoding the credit rating bodge for Lloyds - set XA to A Rating 
																	AND CONVERT(VARCHAR(255), ebdpp.[Credit Rating_Code]) COLLATE DATABASE_DEFAULT = CONVERT(VARCHAR(255), CASE WHEN ecrsr.[Code] = 'XA' AND @vchJurisdictionCode = 'LLoyds' THEN 'A' ELSE ecrsr.[Credit Rating_Code] END) COLLATE DATABASE_DEFAULT
			LEFT JOIN	[amlg].[dimParticipant] ipart ON ipart.[ParticipantCode] = @vchInternalCedeParticipantCode AND ipart.[IsCurrent] = 1
			LEFT JOIN	[amlg].[dimCreditQuality] icq ON ipart.[CreditQualityKey] = icq.[SKey]
			LEFT JOIN	[MDS].[mdm].[Credit_Rating_Sub_Rating] icrsr ON icq.[Rating] = CONVERT(VARCHAR(255), icrsr.[Code]) COLLATE DATABASE_DEFAULT
			LEFT JOIN	[MDS].[mdm].[Bad_Debt_Provision_Percent] ibdpp ON ibdpp.[Tail_Id] = cob.[Tail_Id] 
																	AND CONVERT(VARCHAR(255), ibdpp.[Jurisdiction_Code]) COLLATE DATABASE_DEFAULT = @vchJurisdictionCode
																	-- SD-145061: encoding the credit rating bodge for Lloyds - set XA to A Rating 
																	AND CONVERT(VARCHAR(255), ibdpp.[Credit Rating_Code]) COLLATE DATABASE_DEFAULT = CONVERT(VARCHAR(255), CASE WHEN icrsr.[Code] = 'XA' AND @vchJurisdictionCode = 'LLoyds' THEN 'A' ELSE icrsr.[Credit Rating_Code] END) COLLATE DATABASE_DEFAULT

		END 
		ELSE 
		BEGIN
			UPDATE	tmp
			SET 	[ExternalBadDebtProvisionPercent] = ebdpp.[Bad Debt Provision Percent],
					[InternalBadDebtProvisionPercent] = ibdpp.[Bad Debt Provision Percent]
			FROM	[tmpdb].[TechnicalProvisions] tmp
			JOIN	[amlg].[dimOrganisation] org ON tmp.[OrganisationKey] = org.[OrganisationKey]
			LEFT JOIN	[MDS].[mdm].[Product_Group] pg ON CONVERT(VARCHAR(255), pg.[Name]) COLLATE DATABASE_DEFAULT = ISNULL(NULLIF(org.[ProductGroup],''), '[BLANK]')
			LEFT JOIN	[amlg].[dimParticipant] epart ON tmp.[ParticipantKey] = epart.[ParticipantKey] 
			LEFT JOIN	[amlg].[dimCreditQuality] ecq ON epart.[CreditQualityKey] = ecq.[SKey]
			LEFT JOIN	[MDS].[mdm].[Credit_Rating_Sub_Rating] ecrsr ON ecq.[Rating] = CONVERT(VARCHAR(255), ecrsr.[Code]) COLLATE DATABASE_DEFAULT
			LEFT JOIN	[MDS].[mdm].[Bad_Debt_Provision_Percent] ebdpp ON ebdpp.[Tail_Id] = pg.[Tail_Id]
																	AND CONVERT(VARCHAR(255), ebdpp.[Jurisdiction_Code]) COLLATE DATABASE_DEFAULT = @vchJurisdictionCode
																	AND CONVERT(VARCHAR(255), ebdpp.[Credit Rating_Code]) COLLATE DATABASE_DEFAULT = CONVERT(VARCHAR(255), ecrsr.[Credit Rating_Code]) COLLATE DATABASE_DEFAULT
			LEFT JOIN	[amlg].[dimParticipant] ipart ON ipart.[ParticipantCode] = @vchInternalCedeParticipantCode AND ipart.[IsCurrent] = 1
			LEFT JOIN	[amlg].[dimCreditQuality] icq ON ipart.[CreditQualityKey] = icq.[SKey]
			LEFT JOIN	[MDS].[mdm].[Credit_Rating_Sub_Rating] icrsr ON icq.[Rating] = CONVERT(VARCHAR(255), icrsr.[Code]) COLLATE DATABASE_DEFAULT
			LEFT JOIN	[MDS].[mdm].[Bad_Debt_Provision_Percent] ibdpp ON ibdpp.[Tail_Id] = pg.[Tail_Id] 
																	AND CONVERT(VARCHAR(255), ibdpp.[Jurisdiction_Code]) COLLATE DATABASE_DEFAULT = @vchJurisdictionCode
																	AND CONVERT(VARCHAR(255), ibdpp.[Credit Rating_Code]) COLLATE DATABASE_DEFAULT = CONVERT(VARCHAR(255), icrsr.[Credit Rating_Code]) COLLATE DATABASE_DEFAULT
		END

		---------------------Loss Picks--------------------------------------------------------------------

		UPDATE 	snp
		SET		[LossPickPercent] = lp.LossPickPercent,
				[LossPickPercentCeded] = ISNULL(lp.LossPickPercentCeded, lp.LossPickPercent), 
				[CatLoad] = lp.[CatLoad],
				[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = snp.[LedgerCodeKey]
		JOIN	IBNR.dbo.LossPick lp ON		 snp.YearKey=lp.YearOfAccount
									AND
									( 
										(		snp.LineOfBusinessCode=lp.LossPickT2Code COLLATE DATABASE_DEFAULT
											--AND snp.PropertyCasualtyFlag=ISNULL(lp.PropCasFlag, snp.PropertyCasualtyFlag) COLLATE DATABASE_DEFAULT
											AND snp.InsurerCode=lp.InsurerCode
											and snp.BranchCode=lp.LossPickT7Code
										)		
										OR
										(
												lc.[L01] = lp.[L01] COLLATE DATABASE_DEFAULT
											AND lc.[l03] = lp.[L03] COLLATE DATABASE_DEFAULT
											AND lc.[L06] = lp.[L06] COLLATE DATABASE_DEFAULT
										)
									)
		WHERE	lp.LossPickSource='LLOYDS'		
		AND		lp.LossPickEndPeriod='9999/12'  -- (Just filter on end period since the loss picks use year of account and shouldn't 'expire'


		-- Override loss picks based on actuarial lob etc.
		UPDATE 	snp
		SET		[LossPickPercent] = lp.LossPickPercent,
				[LossPickPercentCeded] = ISNULL(lp.LossPickPercentCeded, lp.LossPickPercent),
				[CatLoad] = lp.[CatLoad],
				[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	IBNR.dbo.LossPick lp ON	snp.ActuarialLOB=lp.ActuarialLOB 
									AND	snp.YearKey=lp.YearOfAccount
		WHERE	lp.LossPickSource = 'LLOYDS OVERRIDE'
		AND		lp.LossPickEndPeriod='9999/12'  -- (Just filter on end period since the loss picks use year of account and shouldn't 'expire'


		-- GENIUS INTERNATIONAL
		UPDATE 	snp
		SET		[LossPickPercent] = lp.LossPickPercent,
				[LossPickPercentCeded] = ISNULL(lp.LossPickPercentCeded, lp.LossPickPercent),
				[CatLoad] = lp.[CatLoad],
				[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	IBNR.dbo.LossPick lp ON		snp.LineOfBusinessCode = lp.LossPickT2Code COLLATE DATABASE_DEFAULT AND
											snp.BranchCode=lp.LossPickT7Code COLLATE DATABASE_DEFAULT AND
											snp.[DayPeriodStart] >= lp.LossPickStartDate AND
											snp.[DayPeriodStart] <= lp.LossPickEndDate
		WHERE	lp.LossPickSource='GENIUS' AND snp.PolicySource IN ('GENIUS','DRAGON') --OK to use Genius records for Dragon SME
		AND		snp.InsurerCode NOT IN ('AWAL','AWLL')
		AND NOT (AwwFlag = 'Y' and MasterAffiliateFlag='A' and MasterRegion= 'USA' and AffiliateRegion='INT')
		

			-- GENIUS US
		UPDATE snp
		SET	[LossPickPercent] = lp.LossPickPercent,
			[LossPickPercentCeded] = ISNULL(lp.LossPickPercentCeded, lp.LossPickPercent),
			[CatLoad] = lp.[CatLoad],
			[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	IBNR.dbo.LossPick lp ON		
				snp.USBusinessTypeFlag=lp.LossPickT1Code COLLATE DATABASE_DEFAULT AND
				snp.LineOfBusinessCode=lp.LossPickT2Code COLLATE DATABASE_DEFAULT AND
				snp.[DayPeriodStart] >= lp.LossPickStartDate AND
				snp.[DayPeriodStart] <= lp.LossPickEndDate
		WHERE
			LossPickSource='GENIUS US' AND snp.PolicySource='GENIUS'
			AND snp.InsurerCode NOT IN ('AWAL','AWLL')
			AND snp.BranchCode NOT IN ('BDA', 'BERMUDA')
			AND NOT (AwwFlag = 'Y' and MasterAffiliateFlag='A' and MasterRegion= 'USA' and AffiliateRegion='INT')
	
	
		-- DRAGON Added into Genius T2/T7 lookup
		UPDATE snp
		SET	[LossPickPercent] = lp.LossPickPercent,
			[LossPickPercentCeded]=lp.LossPickPercentCeded, 
			[CatLoad] = lp.[CatLoad],
			[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	IBNR.dbo.LossPick lp ON		snp.USBusinessTypeFlag=lp.LossPickT1Code COLLATE DATABASE_DEFAULT 
									AND		snp.LineOfBusinessCode=lp.LossPickT2Code COLLATE DATABASE_DEFAULT
									AND		snp.BranchCode=lp.LossPickT7Code COLLATE DATABASE_DEFAULT
									AND		snp.[DayPeriodStart] >= lp.LossPickStartDate
									AND		snp.[DayPeriodStart] <= lp.LossPickEndDate
		WHERE	lp.LossPickSource='DRAGON' AND snp.PolicySource='DRAGON'
		AND NOT (AwwFlag = 'Y' and MasterAffiliateFlag='A' and MasterRegion= 'USA' and AffiliateRegion='INT')


		-- AWW Update USA MASTER AND INTERNATION AFFILIATES
		UPDATE snp
		SET	[LossPickPercent] = lp.LossPickPercent,
			[LossPickPercentCeded] = ISNULL(lp.LossPickPercentCeded, lp.LossPickPercent),
			[CatLoad] = lp.[CatLoad],
			[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	IBNR.dbo.LossPick lp ON		
				snp.ActuarialLOB=lp.ActuarialLOB and
				snp.[DayPeriodStart] >= lp.LossPickStartDate AND
				snp.[DayPeriodStart] <= lp.LossPickEndDate
		WHERE	LossPickSource='AWW' 
		AND		(AwwFlag = 'Y' and MasterAffiliateFlag='A' and MasterRegion= 'USA' and AffiliateRegion='INT')

		-- AWW Update Master Affiliate 'S' (EDW-5059)
		UPDATE 	snp
		SET	[LossPickPercent] = lp.LossPickPercent,
			[LossPickPercentCeded] = ISNULL(lp.LossPickPercentCeded, lp.LossPickPercent),
			[CatLoad] = lp.[CatLoad],
			[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	IBNR.dbo.LossPick lp ON		
				snp.[ActuarialLOB] = lp.[ActuarialLOB] COLLATE DATABASE_DEFAULT AND
				snp.[DayPeriodStart] >= lp.LossPickStartDate AND
				snp.[DayPeriodStart] <= lp.LossPickEndDate
		WHERE	LossPickSource='AWW' 
		AND		(AwwFlag = 'Y'	AND MasterAffiliateFlag = 'S' AND MasterRegion ='USA' AND AffiliateRegion = 'INT')

		-- AWW Update for Genius INT with same region Master/Affiliate
		UPDATE 	snp
		SET	[LossPickPercent] = lp.LossPickPercent,
			[LossPickPercentCeded] = ISNULL(lp.LossPickPercentCeded, lp.LossPickPercent),
			[CatLoad] = lp.[CatLoad],
			[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	IBNR.dbo.LossPick lp ON		
				snp.[AffiliateDepartmentCode] = lp.LossPickT2Code COLLATE DATABASE_DEFAULT AND
				snp.[AffiliateBranchCode]=lp.LossPickT7Code COLLATE DATABASE_DEFAULT AND
				snp.[DayPeriodStart] >= lp.LossPickStartDate AND
				snp.[DayPeriodStart] <= lp.LossPickEndDate
		WHERE	LossPickSource='GENIUS' AND snp.PolicySource='GENIUS'
		AND		(AwwFlag = 'Y' and MasterAffiliateFlag='A' and ((MasterRegion='INT' OR AffiliateBranchCode IN ('BERMUDA','BDA')) AND AffiliateRegion='INT'))

		-- Canada specfic loss picks
		UPDATE 	snp
		SET	[LossPickPercent] = lp.LossPickPercent,
			[LossPickPercentCeded] = ISNULL(lp.LossPickPercentCeded, lp.LossPickPercent),
			[CatLoad] = lp.[CatLoad],
			[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	IBNR.dbo.LossPick lp ON		
				snp.ActuarialLOB=lp.ActuarialLOB and
				snp.[DayPeriodStart] >= lp.LossPickStartDate AND
				snp.[DayPeriodStart] <= lp.LossPickEndDate
		WHERE
			LossPickSource='CANADA' 

		-- Apply the current loss picks
		UPDATE 	snp
		SET	[LossPickPercent] = lp.LossPickPercent,
			[LossPickPercentCeded] = ISNULL(lp.LossPickPercentCeded, lp.LossPickPercent),
			[CatLoad] = lp.[CatLoad],
			[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = snp.[LedgerCodeKey]
		JOIN	[IBNR].[dbo].[LossPick] lp ON	
							(
									snp.InsurerCode = lp.InsurerCode	COLLATE DATABASE_DEFAULT			
								AND snp.BranchCode = lp.LossPickT7Code	COLLATE DATABASE_DEFAULT			
								AND snp.LineOfBusinessCode = lp.LossPickT2Code COLLATE DATABASE_DEFAULT
							)
							OR
							(
									lc.[L01] = lp.[L01] COLLATE DATABASE_DEFAULT
								AND lc.[l03] = lp.[L03] COLLATE DATABASE_DEFAULT
								AND lc.[L06] = lp.[L06] COLLATE DATABASE_DEFAULT
							)
		WHERE
			lp.LossPickSource='TIRS'	
			AND snp.[DayPeriodStart] BETWEEN REPLACE(lp.LossPickStartDate,'/','0') and REPLACE(lp.LossPickEndDate,'/','0')


		-- Override loss picks based on actuarial lob etc.
		UPDATE 	snp
		SET	[LossPickPercent] = lp.LossPickPercent,
			[LossPickPercentCeded] = ISNULL(lp.LossPickPercentCeded, lp.LossPickPercent),
			[CatLoad] = lp.[CatLoad],
			[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	IBNR.dbo.LossPick lp ON		
				snp.ActuarialLOB=lp.ActuarialLOB and
				snp.[DayPeriodStart] >= lp.LossPickStartDate AND
				snp.[DayPeriodStart] <= lp.LossPickEndDate
		WHERE
			LossPickSource = 'OVERRIDE'


		-- Override loss picks based on specific policy
		UPDATE 	snp
		SET	[LossPickPercent] = lp.LossPickPercent,
			[LossPickPercentCeded] = ISNULL(lp.LossPickPercentCeded, lp.LossPickPercent), 
			[CatLoad] = lp.[CatLoad],
			[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	IBNR.dbo.LossPick lp ON		
				snp.PolicyNumber=lp.PolicyNumber and
				snp.[DayPeriodStart] >= lp.LossPickStartDate AND
				snp.[DayPeriodStart] <= lp.LossPickEndDate
		WHERE
			LossPickSource IN ('POLICY')


		UPDATE 	snp
		SET		[LossPickPercent] = lp.[LossPickPercent],
				[LossPickPercentCeded] = ISNULL(lp.[LossPickPercentCeded], lp.[LossPickPercent]),
				[CatLoad] = NULL,
				[ULAEPercent] = lp.[ULAEPercent]
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	amlg.dimDataSource ds	ON ds.DataSourceKey = snp.DataSourceKey
		JOIN	amlg.snapLossPick lp	ON	snp.AccountingDateKey = lp.AccountingDateKey
										AND snp.LedgerCodeKey = lp.LedgerCodeKey
		JOIN	[amlg].[dimAudit] aud	ON lp.[InsertAuditKey] = aud.[AuditKey]	AND	aud.[IsLatest] = 1
		WHERE	ds.[DataSourceName] IN ('Manual Adjustment', 'Manual Adjustment Future Cashflows')


		UPDATE 	snp
		SET		[LossPickPercent] = ISNULL(lpo.[LossPickPercent], snp.[LossPickPercent]),
				[LossPickPercentCeded] = ISNULL(lpo.[LossPickPercentCeded], snp.[LossPickPercentCeded]),
				[CatLoad] = NULL,
				[ULAEPercent] = ISNULL(lpo.[ULAEPercent], snp.[ULAEPercent])
		FROM	[tmpdb].[TechnicalProvisions] snp 
		JOIN	[amlg].[dimJurisdiction] jur		ON jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[amlg].[snapLossPickOverride] lpo	ON	jur.[JurisdictionKey] = lpo.[JurisdictionKey] 
													AND snp.[AccountingDateKey] = lpo.[AccountingDateKey]
													AND	snp.[YearKey] = lpo.[YearKey]
													AND	snp.[ActuarialLOB] = lpo.[ActuarialLOB]
		JOIN	[amlg].[dimAudit] aud ON lpo.[InsertAuditKey] = aud.[AuditKey] AND aud.[IsLatest] = 1

		-- End loss Picks

		INSERT INTO [amlg].[snapTechnicalProvisions] WITH (TABLOCK)
		( 
			[InsertAuditKey],
			[DataSourceKey],
			[PolicyContractKey],
			[YearKey],
			[ClaimDetailKey],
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
	
			[LossPickPercent],
			[LossPickPercentCatAdjusted],
			[LossPickPercentCeded],
			[LossPickPercentcededCatAdjusted],
			[ULAEPercent],
			[ExternalBadDebtProvisionPercent],
			[InternalBadDebtProvisionPercent],
    
			[GrossWrittenPremiumUSD],
			[ReinstatementPremiumUSD],
			[ExternalCedeGrossWrittenPremiumUSD],
			[InternalCedeGrossWrittenPremiumUSD],
			[BrokerageUSD],
			[CommissionUSD],
			[ExternalCedeBrokerageUSD],
			[ExternalCedeCommissionUSD],
			[CedingCommissionUSD],
			[InternalCedeCedingCommissionUSD],
			[ICPCedingCommissionIncomeUSD],
			[TaxUSD],
			[ExternalCedeTaxUSD],
			[MiscellaneousExpensesUSD],
			[ClaimsPaidUSD],
			[ExternalCedeClaimsPaidUSD],
			[InternalCedeClaimsPaidUSD],
			[OutstandingClaimsCurrentUSD],
			[ExternalCedeOutstandingClaimsCurrentUSD],
			[InternalCedeOutstandingClaimsUSD],
			[ClaimsPaidExcLAEUSD],
			[ExternalCedeClaimsPaidExcLAEUSD],
			[InternalCedeClaimsPaidExcLAEUSD],
			[OutstandingClaimsExcLAECurrentUSD],
			[ExternalCedeOutstandingClaimsExcLAECurrentUSD],
			[OutstandingClaimsExcLAEUSD],
			[ExternalCedeOutstandingClaimsExcLAEUSD],
			[InternalCedeOutstandingClaimsExcLAEUSD],
			[LAEPaidUSD],
			[ExternalCedeLAEPaidUSD],
			[InternalCedeLAEPaidUSD],
			[OutstandingLAECurrentUSD],
			[ExternalCedeOutstandingLAECurrentUSD],
			[OutstandingLAEUSD],
			[ExternalCedeOutstandingLAEUSD],
			[InternalCedeOutstandingLAEUSD],
			[ClaimsHandlingChargeUSD],
			[UnearnedGrossWrittenPremiumCurrentUSD],
			[ICPUnearnedGrossWrittenPremiumUSD],
			[ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD],
			[DeferredAcquisitionCostCurrentUSD],
			[ExternalCedeDeferredAcquisitionCostCurrentUSD],
			[UnearnedGrossWrittenPremiumUSD],
			[ExternalCedeUnearnedGrossWrittenPremiumUSD],
			[InternalCedeUnearnedGrossWrittenPremiumUSD],
			[DeferredAcquisitionCostUSD],
			[ExternalCedeDeferredAcquisitionCostUSD],
			[DeferredAcquisitionCostCedingCommissionUSD],
			[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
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
			[InternalCedeULAEReserveUSD],
			[ExternalCedeRecoverableOutstandingClaimsCurrentUSD],
			[InternalCedeRecoverableOutstandingClaimsCurrentUSD],
			[ExternalCedeRecoverableIBNRUSD],
			[InternalCedeRecoverableIBNRUSD],
			[CommittedGrossWrittenPremiumUSD],
			[ICPCommittedGrossWrittenPremiumUSD],
			[CommittedExternalCedeGrossWrittenPremiumUSD],
			[CommittedInternalCedeGrossWrittenPremiumUSD],
			[CommittedAcquisitionCostUSD],
			[CommittedExternalCedeAcquisitionCostUSD],
			[CommittedInternalCedeAcquisitionCostUSD],
			[CommittedInternalCedeCedingCommissionUSD],
			[CommittedICPCedingCommissionIncomeUSD],
			[GrossWrittenPremiumNotYetDueUSD],
			[NetWrittenPremiumNotYetDueUSD],
			[NetWrittenPremiumDueUSD],
			[AcquisitionCostNotYetDueUSD],
			[EarnedGrossWrittenPremiumNotYetDueUSD],
			[IncurredAcquisitionCostNotYetDueUSD],
			[UnearnedGrossWrittenPremiumNotYetDueUSD],
			[ICPUnearnedGrossWrittenPremiumNotYetDueUSD],
			[DeferredAcquisitionCostNotYetDueUSD],
			[ExternalCedeGrossWrittenPremiumNotYetDueUSD],
			[ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
			[InternalCedeGrossWrittenPremiumNotYetDueUSD],
			[InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
			[OutwardsReinsurancePremiumNotYetDueUSD],
			[OutwardsReinsurancePremiumDueUSD],
			[OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
			[OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
			[OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
			[OutwardsReinsuranceAcquisitionCostDueUSD],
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
			[OutwardsReinsuranceIncurredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],
			[OutstandingClaimsOrig],
			[ExternalCedeOutstandingClaimsOrig],
			[InternalCedeOutstandingClaimsOrig],
			[L01]
		)
		SELECT	@intAuditKey,
				[DataSourceKey],
				[PolicyContractKey],
				[YearKey],
				[ClaimDetailKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				@intDateKey,
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent],
	
				[LossPickPercent],
				CONVERT(DECIMAL(18,8), [LossPickPercent]+ISNULL([CatLoad],0)) [LossPickPercentCatAdjusted],
				[LossPickPercentCeded],
				CONVERT(DECIMAL(18,8), [LossPickPercentCeded]+ISNULL([CatLoad],0)) [LossPickPercentCededCatAdjusted],
				[ULAEPercent],
				[ExternalBadDebtProvisionPercent],
				[InternalBadDebtProvisionPercent],
		
				[GrossWrittenPremiumUSD],
				[ReinstatementPremiumUSD],
				[ExternalCedeGrossWrittenPremiumUSD],
				[InternalCedeGrossWrittenPremiumUSD],
				[BrokerageUSD],
				[CommissionUSD],
				[ExternalCedeBrokerageUSD],
				[ExternalCedeCommissionUSD],
				[CedingCommissionUSD],
				[InternalCedeCedingCommissionUSD],
				[ICPCedingCommissionIncomeUSD],
				[TaxUSD],
				[ExternalCedeTaxUSD],
				[MiscellaneousExpensesUSD],
				[ClaimsPaidUSD] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([ClaimsPaidExcLAEUSD], 0) + ISNULL([LAEPaidUSD], 0), 0)),
				[ExternalCedeClaimsPaidUSD] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([ExternalCedeClaimsPaidExcLAEUSD], 0) + ISNULL([ExternalCedeLAEPaidUSD], 0), 0)),
				[InternalCedeClaimsPaidUSD] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([InternalCedeClaimsPaidExcLAEUSD], 0) + ISNULL([InternalCedeLAEPaidUSD], 0), 0)),
				[OutstandingClaimsCurrentUSD] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([OutstandingClaimsExcLAECurrentUSD], 0) + ISNULL([OutstandingLAECurrentUSD], 0), 0)),
				[ExternalCedeOutstandingClaimsCurrentUSD] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([ExternalCedeOutstandingClaimsExcLAECurrentUSD], 0) + ISNULL([ExternalCedeOutstandingLAECurrentUSD], 0), 0)),
				[InternalCedeOutstandingClaimsUSD] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([InternalCedeOutstandingClaimsExcLAEUSD], 0) + ISNULL([InternalCedeOutstandingLAEUSD], 0), 0)),
				[ClaimsPaidExcLAEUSD],
				[ExternalCedeClaimsPaidExcLAEUSD],
				[InternalCedeClaimsPaidExcLAEUSD],
				[OutstandingClaimsExcLAECurrentUSD],
				[ExternalCedeOutstandingClaimsExcLAECurrentUSD],
				[OutstandingClaimsExcLAEUSD],
				[ExternalCedeOutstandingClaimsExcLAEUSD],
				[InternalCedeOutstandingClaimsExcLAEUSD],
				[LAEPaidUSD],
				[ExternalCedeLAEPaidUSD],
				[InternalCedeLAEPaidUSD],
				[OutstandingLAECurrentUSD],
				[ExternalCedeOutstandingLAECurrentUSD],
				[OutstandingLAEUSD],
				[ExternalCedeOutstandingLAEUSD],
				[InternalCedeOutstandingLAEUSD],
				[ClaimsHandlingChargeUSD],
				[UnearnedGrossWrittenPremiumCurrentUSD],
				[ICPUnearnedGrossWrittenPremiumUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD],
				[DeferredAcquisitionCostCurrentUSD],
				[ExternalCedeDeferredAcquisitionCostCurrentUSD],
				[UnearnedGrossWrittenPremiumUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumUSD],
				[InternalCedeUnearnedGrossWrittenPremiumUSD],
				[DeferredAcquisitionCostUSD],
				[ExternalCedeDeferredAcquisitionCostUSD],
				[DeferredAcquisitionCostCedingCommissionUSD],
				[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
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
				[InternalCedeULAEReserveUSD],
				[ExternalCedeRecoverableOutstandingClaimsCurrentUSD],
				[InternalCedeRecoverableOutstandingClaimsCurrentUSD],
				[ExternalCedeRecoverableIBNRUSD],
				[InternalCedeRecoverableIBNRUSD],
				[CommittedGrossWrittenPremiumUSD],
				[ICPCommittedGrossWrittenPremiumUSD],
				[CommittedExternalCedeGrossWrittenPremiumUSD],
				[CommittedInternalCedeGrossWrittenPremiumUSD],
				[CommittedAcquisitionCostUSD],
				[CommittedExternalCedeAcquisitionCostUSD],
				[CommittedInternalCedeAcquisitionCostUSD],
				[CommittedInternalCedeCedingCommissionUSD],
				[CommittedICPCedingCommissionIncomeUSD],
				[GrossWrittenPremiumNotYetDueUSD],
				[NetWrittenPremiumNotYetDueUSD],
				[NetWrittenPremiumDueUSD],
				[AcquisitionCostNotYetDueUSD],
				[EarnedGrossWrittenPremiumNotYetDueUSD],
				[IncurredAcquisitionCostNotYetDueUSD],
				[UnearnedGrossWrittenPremiumNotYetDueUSD],
				[ICPUnearnedGrossWrittenPremiumNotYetDueUSD],
				[DeferredAcquisitionCostNotYetDueUSD],
				[ExternalCedeGrossWrittenPremiumNotYetDueUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				[InternalCedeGrossWrittenPremiumNotYetDueUSD],
				[InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
				[OutwardsReinsurancePremiumNotYetDueUSD],
				[OutwardsReinsurancePremiumDueUSD],
				[OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
				[OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
				[OutwardsReinsuranceAcquisitionCostDueUSD],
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
				[OutwardsReinsuranceIncurredAcquisitionCostICPCedingCommissionIncomeNotYetDueUSD],
				[OutstandingClaimsOrig] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([OutstandingClaimsExcLAEOrig], 0) + ISNULL([OutstandingLAEOrig], 0), 0)),
				[ExternalCedeOutstandingClaimsOrig] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([ExternalCedeOutstandingClaimsExcLAEOrig], 0) + ISNULL([ExternalCedeOutstandingLAEOrig], 0), 0)),
				[InternalCedeOutstandingClaimsOrig] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([InternalCedeOutstandingClaimsExcLAEOrig], 0) + ISNULL([InternalCedeOutstandingLAEOrig], 0), 0)),
				[L01]
		FROM	[tmpdb].[TechnicalProvisions]
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		IF NOT @intPreviousVersion IS NULL
		BEGIN
			UPDATE	[amlg].[dimAudit]
			SET		[IsLatest] = 0
			WHERE	[AuditKey] = @intPreviousVersion
		END

		UPDATE STATISTICS [amlg].[snapTechnicalProvisions]
				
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

