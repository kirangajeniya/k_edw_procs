
CREATE VIEW tpc.dim_solvency_class
AS

SELECT	sc.solvency_class_key
		,sc.solvency_class_name
		,sc.solvency_class_code
		,sc.solvency_line_of_business_key
		,CASE LEFT(sc.solvency_class_name, 6) WHEN 'Direct' THEN 'Direct' ELSE 'RI' END AS solvency_class_group

FROM tpc.solvency_class sc 
WHERE EXISTS (
	SELECT solvency_class_key FROM tpc.dim_solvency_class_mapping sub WHERE sub.solvency_class_key = sc.solvency_class_key
	UNION 
	SELECT solvency_class_key FROM tpc.claim_discount_factor sub WHERE sub.solvency_class_key = sc.solvency_class_key
	UNION 
	SELECT solvency_class_key FROM tpc.binary_factor sub WHERE sub.solvency_class_key = sc.solvency_class_key
	UNION 
	SELECT solvency_class_key FROM tpc.risk_margin sub WHERE sub.solvency_class_key = sc.solvency_class_key
			)


