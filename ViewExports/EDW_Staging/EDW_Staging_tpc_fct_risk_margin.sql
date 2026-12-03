
CREATE VIEW [tpc].[fct_risk_margin]
AS

SELECT [risk_margin_key]
	,[etl_log_id]
	,[insert_datetime]
	,[process_period_key]
	,[solvency_class_key]
	,[risk_margin]
FROM [tpc].[risk_margin]
WHERE is_current = 1


