
CREATE VIEW dbo.VW_ATT_POLICY_ADDITIONAL_TRAVEL_FIELDS
AS
    SELECT  att_policy_additional_travel_fields_key ,
        be_id ,
        policy_code ,
        trip_type ,
        policy_created_time ,
        policy_holder_title ,
        policy_holder_dob ,
        policy_holder_email_address_1 ,
        policy_holder_email_address_2 ,
        policy_holder_home_phone ,
        policy_holder_office_phone ,
        nric_number ,
        passport_number ,
        method_of_pay ,
		CAST(LEFT(CAST(primary_insured_details AS varchar(max)),8000) AS VARCHAR(8000))primary_insured_details ,
        CAST(LEFT(CAST(additional_insured_details AS VARCHAR(max)),8000) AS VARCHAR(8000)) additional_insured_details ,
        adults_count ,
        children_count ,
        promotion_code ,
        clause_code ,
        booked_date ,
        start_date ,
        end_date ,
        source_key ,
        old_be_id ,
        hash_value ,
        china_medical_pass_cover_count --,
        portal_flag
    FROM EDW_PREPROD.COGNOS.ATT_POLICY_ADDITIONAL_TRAVEL_FIELDS
            
            
            
            
