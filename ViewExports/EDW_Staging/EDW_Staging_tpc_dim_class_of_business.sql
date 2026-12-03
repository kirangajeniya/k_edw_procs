CREATE VIEW [tpc].[dim_class_of_business]
AS
SELECT	cob.class_of_business_key
		,cob.class_of_business_code
		,cob.class_of_business_name
		,cob.t9_property_casualty_split_key
		,cob.business_type_key
FROM tpc.class_of_business cob 
WHERE EXISTS (SELECT class_of_business_key FROM tpc.dim_department_year_of_account sub WHERE sub.class_of_business_key = cob.class_of_business_key)
OR	EXISTS (SELECT class_of_business_key FROM tpc.bulk_ibnr_adjustment sub WHERE sub.class_of_business_key = cob.class_of_business_key)
OR	EXISTS (SELECT class_of_business_key FROM tpc.technical_provisions_variable sub WHERE sub.class_of_business_key = cob.class_of_business_key)

