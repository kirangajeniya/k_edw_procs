CREATE   VIEW ebao.vw_all_claim_t_clm_motor_party_driver
AS

SELECT 
     [motor_party_driver_id]
     ,[driver_id]
     ,[case_id]
     ,[driver_name]
     ,[age_at_date_of_loss]
     ,[type_of_driving_license]
     ,[date_of_driving_pass]
     ,[expiry_of_driving_license]
     ,[year_of_deriving_experience]
     ,[valid_driving_license]
     ,[relationship_with_insured]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_motor_party_driver]


