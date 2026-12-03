

CREATE VIEW [amlg].[FutureInceptedPremium]
AS


SELECT	[FutureInceptedPremiumKey],
		fip.InsertAuditKey,
		1 [TimeSeriesKey],
		[DataSourceKey],
		[PolicyContractKey],
		[YearKey],
		[OriginalCurrencyKey],
		[OrganisationKey],
		fip.[LedgerCodeKey],
		lc.[L01],
		[SolvencyClassKey],
		[AccountingDateKey],
		[ParticipantKey],
		[SolvencyLocationKey],
		[SCRLocationKey],
		[InternalCessionPercent],
		[RiskCodeKey],
		[GrossWrittenPremiumNotYetDueUSD],
		[AcquisitionCostNotYetDueUSD],
		[NetWrittenPremiumNotYetDueUSD],
		[EarnedGrossWrittenPremiumNotYetDueUSD],
		[IncurredAcquisitionCostNotYetDueUSD],
		[UnearnedGrossWrittenPremiumNotYetDueUSD],
		[DeferredAcquisitionCostNotYetDueUSD],
		[ExternalCedeGrossWrittenPremiumNotYetDueUSD],
		[InternalCedeGrossWrittenPremiumNotYetDueUSD],
		[OutwardsReinsurancePremiumNotYetDueUSD],
		[OutwardsReinsuranceAcquisitionCostNotYetDueUSD],
		[ExternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
		[InternalCedeUnearnedGrossWrittenPremiumNotYetDueUSD],
		[OutwardsReinsuranceUnearnedPremiumNotYetDueUSD],
		[OutwardsReinsuranceEarnedPremiumNotYetDueUSD],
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
		[NetWrittenPremiumDueUSD],
		[OutwardsReinsurancePremiumDueUSD],
		[OutwardsReinsuranceAcquisitionCostDueUSD],
		[ICPUnearnedGrossWrittenPremiumNotYetDueUSD]
FROM	[amlg].[snapFutureInceptedPremium] fip
JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = fip.[InsertAuditKey]
LEFT JOIN amlg.dimLedgerCode lc ON fip.LedgerCodeKey = lc.LedgerCodeKey
WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 1

