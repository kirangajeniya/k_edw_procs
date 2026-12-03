
CREATE VIEW [cognos].[stage_att_policy_additional_travel_fields]
AS

SELECT 
	 be_id
	,policy_code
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
	,hash_value
	,old_be_id	

FROM
	(
		SELECT
			 be_id 
			,policy_code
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
			,s.booked_date
			,s.china_medical_pass_cover_count
			,s.portal_flag
			,s.source_key			
			,p.old_be_id			
			,LOWER(CONVERT(VARCHAR(32),HASHBYTES('SHA1', 
								(								
								  CAST(ISNULL(s.trip_type, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.policy_holder_title, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.policy_created_time, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.policy_holder_dob, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.policy_holder_email_address_1, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.policy_holder_email_address_2, 0) AS VARCHAR(255))								
								+ CAST(ISNULL(s.policy_holder_home_phone, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.policy_holder_office_phone, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.nric_number, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.passport_number, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.method_of_pay, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.primary_insured_details, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.additional_insured_details, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.adults_count, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.children_count, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.promotion_code, 0) AS VARCHAR(255))								
								+ CAST(ISNULL(s.clause_code, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.booked_date, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.china_medical_pass_cover_count, 0) AS VARCHAR(255))
								+ CAST(ISNULL(s.portal_flag, 0) AS VARCHAR(255))
							      )), 2)) AS hash_value

		FROM 
			[AW_STG].[kalido].[att_policy_additional_travel_fields] s WITH (NOLOCK) INNER JOIN
			[EDW_PREPROD].[cognos].[att_plcy] AS p WITH (NOLOCK) ON s.policy_code = p.plcy_cd AND s.source_key = p.source_key AND p.end_date = '9999-12-31' 

	) source_data  
		

