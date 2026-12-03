
CREATE VIEW [tpc].[fct_premium_discount_factor]
AS

SELECT [premium_discount_factor_key]
	,[etl_log_id]
	,[insert_datetime]
	,[process_period_key]
	,[year_of_account_key]
	,[incepted_discount_factor]
	,[unincepted_discount_factor]
FROM [tpc].[premium_discount_factor]
WHERE is_current = 1


