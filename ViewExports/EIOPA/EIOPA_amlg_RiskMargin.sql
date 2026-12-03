

CREATE VIEW [amlg].[RiskMargin]
AS

SELECT	[RiskMarginKey],
		[InsertAuditKey],
		1 [TimeSeriesKey],
		[JurisdictionKey],
		[AccountingDateKey],
		[SolvencyClassKey],
		[LedgerCodeKey],
		[L01],
		[RiskMarginUSD]
FROM	[amlg].[snapRiskMargin] rm
JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = rm.[InsertAuditKey]
WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 1




