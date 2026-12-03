
/********************************************/
/*         v33 exchange rate table view	     */
/********************************************/
/* 1.8 */
/*
Exchange Rate Views
Note if the views aleady exist they will be kept.
*/

CREATE VIEW dbo.V_API_EXCHANGE_RATES
AS
SELECT
	exc.transaction_date transaction_date,
	exc.batch_id batch_id,
	exc.transaction_note  transaction_note,	
	exc.transaction_ref transaction_ref,
	exc.inv2 from_currency,
	exc.inv3 to_currency,
	exc.inv4 period_id,
	exc.inv5 calc_method,
	exc.val1 exchange_rate,
	ert.default_name exchange_rate_type,
	period_name.default_name  period_name
FROM
	exchange_ratet AS exc
	JOIN wos_all AS ert
	ON   ert.oid=exc.inv1
	JOIN wos_all AS period_name
	ON   period_name.oid=exc.inv4

