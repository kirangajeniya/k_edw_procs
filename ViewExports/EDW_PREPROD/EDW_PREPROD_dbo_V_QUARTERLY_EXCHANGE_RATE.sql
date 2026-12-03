
/* 1.9  now the quarter exchange rate view */


CREATE VIEW dbo.V_QUARTERLY_EXCHANGE_RATE 
AS
SELECT
	transaction_date transaction_date,
	transaction_note  transaction_note,	
	exchange_ratet.batch_id batch_id,
	transaction_ref transaction_ref,
	inv2 currency_stored,
	inv3 currency_display,
	inv4 quarter_,
	inv5 calc_method,
	inv1 exchange_rate_type,
	val1 exchange_rate
FROM 
	exchange_ratet
WHERE 
	ad_id='$V2_A0352'

