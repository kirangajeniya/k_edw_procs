

CREATE VIEW [amlg].[NonULAEProvision]
AS

SELECT	1 [TimeSeriesKey],
		gv.[InsertAuditKey],
		gv.[AccountingDateKey],
		gv.[JurisdictionKey],
		gv.[L01],
		gv.[LedgerCodeKey],
		CONVERT(DECIMAL(18,4), [NonULAEProvision]*[NonULAEProvisionPremiumSplit]) [NonULAEPremiumProvision],
		CONVERT(DECIMAL(18,4), [NonULAEProvision]*[NonULAEProvisionClaimSplit]) [NonULAEClaimProvision]
FROM	[amlg].[snapGlobalVariable] gv
JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = gv.[InsertAuditKey]
JOIN	[amlg].[dimJurisdiction] jur ON gv.JurisdictionKey = jur.JurisdictionKey
WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 1




