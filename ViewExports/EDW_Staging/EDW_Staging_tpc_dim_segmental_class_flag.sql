

CREATE VIEW tpc.dim_segmental_class_flag
AS
SELECT	sc.segmental_class_flag_key
		,sc.segmental_class_flag_name
FROM tpc.segmental_class_flag sc 
WHERE EXISTS (SELECT segmental_class_flag_key FROM tpc.dim_segmental_class_mapping sub WHERE sub.segmental_class_flag_key = sc.segmental_class_flag_key)


