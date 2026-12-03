

CREATE VIEW [amlg].[PrudenceMarginInReserves]
AS

SELECT	[PrudenceMarginInReservesKey],
		[DataSourceKey],
		pmir.[InsertAuditKey],
		1 [TimeSeriesKey],
		[PolicyContractKey],
		[YearKey],
		[OriginalCurrencyKey],
		[OrganisationKey],
		pmir.[LedgerCodeKey],
		lc.[L01],
		[SolvencyClassKey],
		[AccountingDateKey],
		[ParticipantKey],
		[SolvencyLocationKey],
		[SCRLocationKey],
		[RiskCodeKey],
		[GrossPrudenceMarginInReservesUSD],
		[ExternalCedePrudenceMarginInReservesUSD],
		[InternalCedePrudenceMarginInReservesUSD],
		[ExternalCedeRecoverablePrudenceMarginInReserveUSD] = CONVERT(NUMERIC(19,4), [ExternalCedePrudenceMarginInReservesUSD]*(1-ISNULL([InternalCessionPercent],0))),
		[InternalCedeRecoverablePrudenceMarginInReserveUSD] = CONVERT(NUMERIC(19,4), (ISNULL([ExternalCedePrudenceMarginInReservesUSD],0)*ISNULL([InternalCessionPercent],0)+ISNULL([InternalCedePrudenceMarginInReservesUSD],0))),
		[BadDebtProvisionExternalCedePrudenceMarginInReserveUSD] = CONVERT(NUMERIC(19,4), ([ExternalCedePrudenceMarginInReservesUSD]*(1-ISNULL([InternalCessionPercent],0)) * [ExternalBadDebtProvisionPercent])),
		[BadDebtProvisionInternalCedePrudenceMarginInReserveUSD] = CONVERT(NUMERIC(19,4), ((ISNULL([ExternalCedePrudenceMarginInReservesUSD],0)*ISNULL([InternalCessionPercent],0)+ISNULL([InternalCedePrudenceMarginInReservesUSD],0))) * [InternalBadDebtProvisionPercent])
FROM	[amlg].[snapPrudenceMarginInReserves] pmir
JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = pmir.[InsertAuditKey]
LEFT JOIN amlg.dimLedgerCode lc ON pmir.LedgerCodeKey = lc.LedgerCodeKey
WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 1

