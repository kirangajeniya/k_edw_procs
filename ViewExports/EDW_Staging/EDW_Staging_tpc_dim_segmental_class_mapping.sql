

CREATE VIEW tpc.dim_segmental_class_mapping
AS
SELECT	scm.segmental_class_mapping_key
		,scm.risk_code_key
		,scm.segmental_class_flag_key
		,scm.segmental_class_key
FROM tpc.segmental_class_mapping scm
WHERE EXISTS (SELECT segmental_class_mapping_key FROM tpc.finance_data_view sub WHERE sub.segmental_class_mapping_key = scm.segmental_class_mapping_key)
OR EXISTS (SELECT segmental_class_mapping_key FROM tpc.event_specific_ibnr_adjustment sub WHERE sub.segmental_class_mapping_key = scm.segmental_class_mapping_key)
OR EXISTS (SELECT segmental_class_mapping_key FROM tpc.settled_reinstatement_premium sub WHERE sub.segmental_class_mapping_key = scm.segmental_class_mapping_key)
OR EXISTS (SELECT segmental_class_mapping_key FROM tpc.technical_provisions sub WHERE sub.segmental_class_mapping_key = scm.segmental_class_mapping_key)

