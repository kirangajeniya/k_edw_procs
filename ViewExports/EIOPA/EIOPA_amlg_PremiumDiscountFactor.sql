

CREATE VIEW [amlg].[PremiumDiscountFactor]
AS

SELECT	[PremiumDiscountFactorKey],
		[InsertAuditKey],
		1 [TimeSeriesKey],
		[JurisdictionKey],
		[AccountingDateKey],
		[YearKey],
		[CurrencyKey],
		[DiscountFactorKey],
		[InceptedPremiumDiscountFactor],
		[UninceptedPremiumDiscountFactor]
FROM	[amlg].[snapPremiumDiscountFactor]



