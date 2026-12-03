

CREATE VIEW [amlg].[ClaimDiscountFactor]
AS

SELECT	[ClaimDiscountFactorKey],
		[InsertAuditKey],
		1 [TimeSeriesKey],
		[JurisdictionKey],
		[AccountingDateKey],
		[SolvencyClassKey],
		[YearKey],
		[CurrencyKey],
		[DiscountFactorKey],
		[ClaimDiscountFactorPremiumProvision],
		[ClaimDiscountFactorClaimProvision]
FROM	[amlg].[snapClaimDiscountFactor] cdf
JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = cdf.[InsertAuditKey]
WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 1




