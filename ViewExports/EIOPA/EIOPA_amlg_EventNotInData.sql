

CREATE VIEW [amlg].[EventNotInData]
AS

SELECT	[EventNotInDataKey],
		[InsertAuditKey],
		1 [TimeSeriesKey],
		[JurisdictionKey],
		[AccountingDateKey],
		[SolvencyClassKey],
		[EventNotInDataFactorPremiumProvision],
		[EventNotInDataFactorClaimProvision]
FROM	[amlg].[snapEventNotInData] enid
JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = enid.[InsertAuditKey]
WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 1




