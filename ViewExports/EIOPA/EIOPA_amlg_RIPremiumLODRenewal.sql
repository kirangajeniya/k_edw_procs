

CREATE VIEW [amlg].[RIPremiumLODRenewal]
AS
SELECT rilod.RIPremiumLODRenewalKey
	,rilod.DataSourceKey
	,rilod.InsertAuditKey
	,1 AS TimeSeriesKey
	,rilod.YearKey
	,rilod.OriginalCurrencyKey
	,rilod.OrganisationKey
	,rilod.LedgerCodeKey
	,rilod.SolvencyClassKey
	,rilod.AccountingDateKey
	,rilod.ParticipantKey
	,rilod.SolvencyLocationKey
	,rilod.SCRLocationKey
	,rilod.RiskCodeKey
	,- 1 AS PolicyContractKey
	,lc.L01
	,rilod.RiPremiumLodRenewalInceptedUSD
	,rilod.RiPremiumLodRenewalBrokerageInceptedUSD
	,rilod.RiReserveLodRenewalInceptedUSD
	,rilod.RiPremiumLodRenewalCommittedUSD
	,rilod.RiPremiumLodRenewalBrokerageCommittedUSD
	,rilod.RiReserveLodRenewalCommittedUSD
	,rilod.RiReserveLodRenewalInceptedUSD * (1 - rilod.InternalCessionPercent) * rilod.ExternalBadDebtProvisionPercent AS BadDebtProvisionExternalCedeFutureReserveLodRenewalInceptedUSD
	,rilod.RiReserveLodRenewalCommittedUSD * (1 - rilod.InternalCessionPercent) * rilod.ExternalBadDebtProvisionPercent AS BadDebtProvisionExternalCedeFutureReserveLodRenewalUninceptedUSD
	,rilod.RiReserveLodRenewalInceptedUSD * rilod.InternalCessionPercent * rilod.InternalBadDebtProvisionPercent AS BadDebtProvisionInternalCedeFutureReserveLodRenewalInceptedUSD
	,rilod.RiReserveLodRenewalCommittedUSD * rilod.InternalCessionPercent * rilod.InternalBadDebtProvisionPercent AS BadDebtProvisionInternalCedeFutureReserveLodRenewalUninceptedUSD
FROM amlg.snapRIPremiumLODRenewal AS rilod
INNER JOIN amlg.dimAudit AS aud ON aud.AuditKey = rilod.InsertAuditKey
LEFT JOIN amlg.dimLedgerCode lc ON rilod.LedgerCodeKey = lc.LedgerCodeKey
WHERE (aud.IsLatest | aud.IsMajorVersion = 1)

