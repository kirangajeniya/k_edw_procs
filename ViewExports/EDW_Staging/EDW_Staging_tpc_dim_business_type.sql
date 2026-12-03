
CREATE VIEW tpc.dim_business_type
AS
SELECT	bt.business_type_key
		,bt.business_type_name
FROM tpc.business_type bt 
WHERE EXISTS (SELECT business_type_key FROM tpc.dim_class_of_business sub WHERE sub.business_type_key = bt.business_type_key)

