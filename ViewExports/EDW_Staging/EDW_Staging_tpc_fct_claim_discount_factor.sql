
CREATE VIEW [tpc].[fct_claim_discount_factor]
AS

SELECT [claim_discount_factor_key]
	,[etl_log_id]
	,[insert_datetime]
	,[process_period_key]
	,[solvency_class_key]
	,[year_of_account_key]
	,[material_currency_key]
	,[claim_discount_factor]
FROM [tpc].[claim_discount_factor]
WHERE is_current = 1


