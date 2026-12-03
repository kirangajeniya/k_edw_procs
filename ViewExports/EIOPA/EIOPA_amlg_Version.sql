

CREATE VIEW [amlg].[Version]
AS

SELECT	ver.[InsertAuditKey],
		ver.[AuditKey],
		ver.[AccountingDateKey],
		ver.[JurisdictionKey]
FROM	[amlg].[brdgVersion] ver
JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = ver.[InsertAuditKey]
WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 1




