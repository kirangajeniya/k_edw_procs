
CREATE VIEW socotra.policiestoload
AS 
SELECT	TOP 2000
		locatorValue
FROM	socotra.eventStream WITH(NOLOCK)
WHERE	is_processed = 0
		AND eventType != 'invoice.issue'
		AND locatorType = 'policylocator'
GROUP BY 
		locatorValue
ORDER BY 1;
