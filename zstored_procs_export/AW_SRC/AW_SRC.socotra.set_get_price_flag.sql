-- Database: AW_SRC
-- Schema: socotra
-- Procedure: set_get_price_flag


CREATE PROCEDURE socotra.set_get_price_flag
AS

	SET NOCOUNT ON 

	UPDATE es
	SET get_price = CASE
					WHEN issuedTimestamp IS NULL THEN
						0
					WHEN eventType != 'invoice.issue' THEN
						0
					WHEN issuedTimestamp != '1900-01-01' THEN
						1
					ELSE
						0
				END
	FROM socotra.eventStream es
	LEFT JOIN socotra.modifications m
		ON es.locatorValue = m.policyLocator
	WHERE es.get_price IS NULL


