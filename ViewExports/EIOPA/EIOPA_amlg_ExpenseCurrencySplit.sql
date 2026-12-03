

CREATE VIEW [amlg].[ExpenseCurrencySplit]
AS

SELECT	1 [TimeSeriesKey],
		[JurisdictionKey],
		[CurrencyKey],
		CASE [JurisdictionCode]
		WHEN 'EIOPA'
		THEN
			CASE [CurrencyCode] 
			WHEN 'EUR' THEN 0.2
			WHEN 'USD' THEN 0.3
			WHEN 'GBP' THEN 0.5
			ELSE 0
			END
		WHEN 'Lloyds'
		THEN
			CASE [CurrencyCode] 
			WHEN 'USD' THEN 0.65
			WHEN 'GBP' THEN 0.35
			ELSE 0
			END
        END [ExpenseCurrencySplitPercentULAE],
		CASE [JurisdictionCode]
		WHEN 'EIOPA'
		THEN
			CASE [CurrencyCode] 
			WHEN 'EUR' THEN 0.2
			WHEN 'USD' THEN 0.3
			WHEN 'GBP' THEN 0.5
			ELSE 0
			END
		WHEN 'Lloyds'
		THEN
			CASE [CurrencyCode] 
			WHEN 'USD' THEN 0.25
			WHEN 'GBP' THEN 0.75
			ELSE 0
			END
        END [ExpenseCurrencySplitPercentNonULAE]
FROM	[amlg].[dimCurrency] cur 
CROSS APPLY	[amlg].[dimJurisdiction] jur
WHERE [JurisdictionCode] IN ('EIOPA','Lloyds')



