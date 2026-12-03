
CREATE VIEW tpc.dim_solvency_class_mapping
AS
SELECT	scm.solvency_class_mapping_key
		,scm.solvency_class_key
		,scm.risk_code_key
		,scm.method_of_placement_key
FROM tpc.solvency_class_mapping scm
WHERE EXISTS (SELECT solvency_class_mapping_key FROM tpc.finance_data_view sub WHERE sub.solvency_class_mapping_key = scm.solvency_class_mapping_key)
OR EXISTS (SELECT solvency_class_mapping_key FROM tpc.event_specific_ibnr_adjustment sub WHERE sub.solvency_class_mapping_key = scm.solvency_class_mapping_key)
OR EXISTS (SELECT solvency_class_mapping_key FROM tpc.settled_reinstatement_premium sub WHERE sub.solvency_class_mapping_key = scm.solvency_class_mapping_key)
OR EXISTS (SELECT solvency_class_mapping_key FROM tpc.excess_of_loss sub WHERE sub.solvency_class_mapping_key = scm.solvency_class_mapping_key)
OR EXISTS (SELECT solvency_class_mapping_key FROM tpc.technical_provisions sub WHERE sub.solvency_class_mapping_key = scm.solvency_class_mapping_key)

