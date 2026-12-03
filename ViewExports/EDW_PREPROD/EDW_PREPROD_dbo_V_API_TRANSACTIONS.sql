
/* No date filter as original view had no filtering */

CREATE VIEW dbo.V_API_TRANSACTIONS AS
SELECT
	a.*
FROM
	dbo.v_api_transactions_all a

