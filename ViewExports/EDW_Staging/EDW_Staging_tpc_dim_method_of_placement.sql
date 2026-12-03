
CREATE VIEW tpc.dim_method_of_placement
AS
SELECT	mop.method_of_placement_key
		,mop.method_of_placement_name
FROM tpc.method_of_placement mop 
WHERE EXISTS (SELECT method_of_placement_key FROM tpc.dim_solvency_class_mapping sub WHERE sub.method_of_placement_key = mop.method_of_placement_key)
