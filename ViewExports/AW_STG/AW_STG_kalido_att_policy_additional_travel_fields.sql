
CREATE VIEW [kalido].[att_policy_additional_travel_fields]
AS

SELECT 
	 policy_code
	,trip_type
	,policy_holder_title
	,policy_created_time
	,policy_holder_dob
	,policy_holder_email_address_1
	,policy_holder_email_address_2
	,policy_holder_home_phone
	,policy_holder_office_phone
	,nric_number
	,passport_number
	,method_of_pay
	,primary_insured_details
	,additional_insured_details
	,adults_count
	,children_count
	,promotion_code
	,clause_code
	,booked_date
	,china_medical_pass_cover_count
	,portal_flag
	,source_key

FROM 
	EDW_Staging.FGEN.additional_policy_fields WITH (NOLOCK)


