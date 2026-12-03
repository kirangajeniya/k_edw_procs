
CREATE VIEW tpc.dim_risk_code
AS
SELECT	rcc.risk_code_key
		,rcc.risk_code
		,rcc.risk_code_name
FROM tpc.risk_code rcc 
WHERE EXISTS (
	SELECT DISTINCT risk_code_key FROM tpc.solvency_class_mapping sub WHERE sub.risk_code_key = rcc.risk_code_key
	UNION 
	SELECT DISTINCT risk_code_key FROM tpc.segmental_class_mapping sub WHERE sub.risk_code_key = rcc.risk_code_key
	)

