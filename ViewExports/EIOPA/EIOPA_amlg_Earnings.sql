

CREATE VIEW [amlg].[Earnings]
AS

SELECT	[EarningsKey],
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
		/*Current USD to be revalued in cube*/
		[EarnedGrossWrittenPremiumOrig] [EarnedGrossWrittenPremiumCurrentUSD],
		[UnearnedGrossWrittenPremiumOrig] [UnearnedGrossWrittenPremiumCurrentUSD],
		[IncurredAcquisitionCostOrig] [IncurredAcquisitionCostCurrentUSD],
		[DeferredAcquisitionCostOrig] [DeferredAcquisitionCostCurrentUSD],
		[EarnedNetWrittenPremiumOrig] [EarnedNetWrittenPremiumCurrentUSD],
		[UnearnedNetWrittenPremiumOrig] [UnearnedNetWrittenPremiumCurrentUSD],
		[ExternalCedeUnearnedGrossWrittenPremiumOrig] [ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD],
		[ExternalCedeDeferredAcquisitionCostOrig] [ExternalCedeDeferredAcquisitionCostCurrentUSD],
		[DeferredAcquisitionCostCedingCommissionOrig] [DeferredAcquisitionCostCedingCommissionCurrentUSD],
		/*Current USD to be revalued in cube*/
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
		[InternalCedeDeferredAcquisitionCostUSD] = ISNULL([DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0) + ISNULL([DeferredAcquisitionCostCedingCommissionUSD],0),
		[DeferredAcquisitionCostCedingCommissionUSD],
		[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
		[DeferredAcquisitionCostCedingCommissionOrig],
		[DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
		[IncurredAcquisitionCostCedingCommissionUSD],
		[IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
  FROM [amlg].[fctEarnings]





