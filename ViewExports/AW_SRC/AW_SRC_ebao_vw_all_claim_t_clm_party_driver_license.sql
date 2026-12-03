---- CLMCBAU-593 Hotfix

CREATE   VIEW ebao.vw_all_claim_t_clm_party_driver_license
AS
SELECT 
		[motor_party_driver_license_id],
		[motor_party_driver_id],
		[type_of_driving_license],
		[date_of_driving_pass],
		[expiry_of_driving_license],
		[year_of_deriving_experience],
		[valid_driving_license],
		[dynamic_fields]
		[business_object_id],
		[insert_by],
		[update_by],
		[insert_time],
		[update_time],
		[region_source],
		CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
FROM [AW_SRC].[ebao].[claim_t_clm_party_driver_license]

