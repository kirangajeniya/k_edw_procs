
CREATE VIEW [amlg].[BoundButNotIncepted] WITH SCHEMABINDING
AS

SELECT	bbni.[BoundButNotInceptedKey],
		bbni.[InsertAuditKey],
		1 [TimeSeriesKey],
		bbni.[DataSourceKey],
		bbni.[PolicyContractKey],
		bbni.[YearKey],
		bbni.[OriginalCurrencyKey],
		bbni.[OrganisationKey],
		bbni.[LedgerCodeKey],
		lc.[L01],
		bbni.[SolvencyClassKey],
		bbni.[AccountingDateKey],
		bbni.[EdwDateKey],
		bbni.[SettlementDueDateKey],
		bbni.[ParticipantKey],
		bbni.[SolvencyLocationKey],
		bbni.[SCRLocationKey],
		bbni.[RiskCodeKey],
		bbni.[GrossWrittenPremiumOrig],
		bbni.[BrokerageOrig],
		bbni.[CommissionOrig],
		bbni.[TaxOrig],
		bbni.[MiscellaneousExpensesOrig],
		bbni.[AcquisitionCostOrig],
		bbni.[NetWrittenPremiumOrig],
		bbni.[GrossWrittenPremiumUSD],
		bbni.[BrokerageUSD],
		bbni.[CommissionUSD],
		bbni.[TaxUSD],
		bbni.[MiscellaneousExpensesUSD],
		bbni.[AcquisitionCostUSD],
		bbni.[NetWrittenPremiumUSD],
		bbni.[InternalCessionPercent],
		bbni.[ExternalCedeGrossWrittenPremiumUSD],
		bbni.[InternalCedeGrossWrittenPremiumUSD],
		bbni.[ExternalCedeBrokerageUSD],
		bbni.[ExternalCedeCommissionUSD],
		bbni.[ExternalCedeTaxUSD],
		bbni.[ExternalCedeMiscellaneousExpensesUSD],
		bbni.[ExternalCedeAcquisitionCostUSD],
		bbni.[InternalCedeAcquisitionCostUSD],
		bbni.[CedingCommissionUSD],
		bbni.[InternalCedeCedingCommissionUSD],
		bbni.[ICPCedingCommissionIncomeUSD],
		bbni.[LossAdjustmentExpensesOrig],
		bbni.[LossAdjustmentExpensesUSD]
FROM	[amlg].[snapBoundButNotIncepted] bbni
JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = bbni.[InsertAuditKey] 
LEFT JOIN amlg.dimLedgerCode lc ON bbni.LedgerCodeKey = lc.LedgerCodeKey
WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 1


