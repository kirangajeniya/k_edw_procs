
CREATE VIEW socotra.InvoicesToLoad
AS
SELECT	DISTINCT
		locatorValue
FROM	AW_SRC.socotra.eventStream WITH(NOLOCK)
WHERE	eventType = 'invoice.issue'
		AND is_processed = 0
		AND locatorValue IN (
                              SELECT	locatorValue
                              FROM		AW_SRC.socotra.eventStream
                              WHERE		eventType = 'policy.issue'
										AND locatorType = 'policyLocator'
							);
