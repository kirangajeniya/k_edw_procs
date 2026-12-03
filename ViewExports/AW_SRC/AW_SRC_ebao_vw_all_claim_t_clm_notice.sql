--view CLMCBAU-594 Hotfix redeployment
CREATE   VIEW ebao.vw_all_claim_t_clm_notice
AS

SELECT 
		[id],
		[notice_no],
		[policy_no],
		[policy_branch],
		[claim_branch],
		[contact_person],
		[contact_telephone],
		[accident_location],
		[accident_district],
		[accident_description],
		[accident_time],
		[notice_status],
		[product_type_code],
		[product_line_code],
		[policy_holder_name],
		[policy_no2],
		[road_id],
		[fnol_type],
		[reject_reason],
		[reject_remark],
		[dynamic_fields],
		[insert_by],
		[insert_time],
		[update_by],
		[update_time],
		[version],
		[notice_time],
		[accident_country_code],
		[accident_region_id],
		[accident_address],
		[claims_made],
		[date_reported_insured],
		[insurance_type],
		[reported_by],
		[reporter_telephone],
		[reporter_email],
		[contact_email],
		[insured_name],
		[insured_type],
		[insured_id],
		[policy_type_code],
		[business_object_id],
		[product_code],
		[accident_street],
		[accident_town],
		[accident_city],
		[postal_code],
		[contact_type],
		[contact_person_email],
		[ceding_company_reference],
		[maintenance_period_date],
		[notice_computation_issued_date],
		[new_regime],
		[is_doa_correct],
		[eff_time],
		[is_autocreated_claim],
		[mom_claim_ref_number],
		[mom_staging_id],
		[is_doa_outside_policy],
		[mom_ireport_ref_no],
		[ir_route_date],
		[is_create_by_modified_dol],
		CONVERT(datetime2(6), NULL) AS [claim_made_date],
		CONVERT(datetime2(6), NULL) AS [date_in_box],
		CONVERT(nvarchar(20), NULL) AS [coverage_basis],
		CONVERT(datetime2(6), NULL) AS [date_claim_asserted],
		CONVERT(datetime2(6), NULL) AS [insurer_reported],
		CONVERT(nvarchar(100), NULL) AS [lead_claim_type],
		[mom_policy_no],
		[is_date_of_loss_modified],
		[is_dol_outside_policy],
		[is_merged_claim],
		[ssic_code],
		[applicable_policy_branch],
		region_source,
		CONVERT(NVARCHAR(4000), LEFT([contact_person], 4000)) AS [contact_person_trimmed],
		CONVERT(NVARCHAR(4000), LEFT([accident_location], 4000)) AS [accident_location_trimmed],
		CONVERT(NVARCHAR(4000), LEFT([accident_description], 4000)) AS [accident_description_trimmed],
		CONVERT(NVARCHAR(4000), LEFT([policy_holder_name], 4000)) AS [policy_holder_name_trimmed],
		CONVERT(NVARCHAR(4000), LEFT([reject_remark], 4000)) AS [reject_remark_trimmed],
		CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed],
		CONVERT(NVARCHAR(4000), LEFT([accident_address], 4000)) AS [accident_address_trimmed]
FROM [AW_SRC].[ebao].[claim_t_clm_notice]
UNION ALL
SELECT 	
	[id]
	,[notice_no]
	,[policy_no]
	,[policy_branch]
	,[claim_branch]
	,[contact_person]
	,[contact_telephone]
	,[accident_location]
	,[accident_district]
	,[accident_description]
	,[accident_time]
	,[notice_status]
	,[product_type_code]
	,[product_line_code]
	,[policy_holder_name]
	,[policy_no2]
	,[road_id]
	,[fnol_type]
	,[reject_reason]
	,[reject_remark]
	,[dynamic_fields]
	,[insert_by]
	,[insert_time]
	,[update_by]
	,[update_time]
	,[version]
	,[notice_time]
	,[accident_country_code]
	,[accident_region_id]
	,[accident_address]
	,[claims_made]
	,[date_reported_insured]
	,[insurance_type]
	,[reported_by]
	,[reporter_telephone]
	,[reporter_email]
	,[contact_email]
	,[insured_name]
	,[insured_type]
	,[insured_id]
	,[policy_type_code]
	,[business_object_id]
	,[product_code]
	,[accident_street]
	,[accident_town]
	,[accident_city]
	,[postal_code]
	,[contact_type]
	,[contact_person_email]
	,[ceding_company_reference]
	,[maintenance_period_date]
	,[notice_computation_issued_date]
	,[new_regime]
	,[is_doa_correct]
	,[eff_time]
	,[is_autocreated_claim]
	,[mom_claim_ref_number]
	,[mom_staging_id]
	,[is_doa_outside_policy]
	,[mom_ireport_ref_no]
	,[ir_route_date]
	,[is_create_by_modified_dol]
	,[claim_made_date]
	,[date_in_box]
	,[coverage_basis]
	,[date_claim_asserted]
	,[insurer_reported]
	,[lead_claim_type]
	,[mom_policy_no]
	,[is_date_of_loss_modified],
	 CONVERT(NVARCHAR(10), NULL) AS [is_dol_outside_policy],
	 CONVERT(NVARCHAR(1), NULL) AS [is_merged_claim],
		CONVERT(NVARCHAR(50), NULL) AS [ssic_code],
		CONVERT(NVARCHAR(100), NULL) AS [applicable_policy_branch],
		region_source,
		CONVERT(NVARCHAR(4000), LEFT([contact_person], 4000)) AS [contact_person_trimmed],
		CONVERT(NVARCHAR(4000), LEFT([accident_location], 4000)) AS [accident_location_trimmed],
		CONVERT(NVARCHAR(4000), LEFT([accident_description], 4000)) AS [accident_description_trimmed],
		CONVERT(NVARCHAR(4000), LEFT([policy_holder_name], 4000)) AS [policy_holder_name_trimmed],
		CONVERT(NVARCHAR(4000), LEFT([reject_remark], 4000)) AS [reject_remark_trimmed],
		CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed],
		CONVERT(NVARCHAR(4000), LEFT([accident_address], 4000)) AS [accident_address_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_notice]


