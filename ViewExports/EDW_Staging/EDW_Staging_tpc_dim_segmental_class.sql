
CREATE VIEW tpc.dim_segmental_class
AS
SELECT	sc.segmental_class_key
		,sc.segmental_class_name
FROM tpc.segmental_class sc 
WHERE EXISTS (SELECT segmental_class_key FROM tpc.dim_segmental_class_mapping sub WHERE sub.segmental_class_key = sc.segmental_class_key)


