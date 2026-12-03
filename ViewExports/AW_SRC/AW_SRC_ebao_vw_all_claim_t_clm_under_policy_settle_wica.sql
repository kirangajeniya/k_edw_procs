----CCB-12880
CREATE   VIEW ebao.vw_all_claim_t_clm_under_policy_settle_wica
AS

SELECT
		[clm_under_policy_id],
		[settle_item_id],
		[settle_payee_id],
		[clm_under_pol_leave_type],
		[clm_under_pol_from_date],
		[clm_under_pol_to_date],
		[clm_under_pol_no_of_days],
		[payee_index],
		[settle_item_id_index],
		[subclaim_seq_no],
		[clm_under_pol_actual_no_of_work_days],
		[business_object_id],
		[dynamic_fields],
		[insert_by],
		[insert_time],
		[update_by],
		[update_time],
		[clm_under_pol_mc_reference_number],
		[clm_under_pol_hospital_clinic_name],
		[decision],
		[region_source],
		CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
		From [AW_SRC].[ebao].[claim_t_clm_under_policy_settle_wica]


