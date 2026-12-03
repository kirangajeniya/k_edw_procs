
CREATE VIEW [tpc].[fct_binary_factor]
AS

SELECT [binary_factor_key]
	,[etl_log_id]
	,[insert_datetime]
	,[process_period_key]
	,[solvency_class_key]
	,[binary_factor_premium_provision]
	,[binary_factor_claim_provision]
FROM [tpc].[binary_factor]
WHERE is_current = 1


