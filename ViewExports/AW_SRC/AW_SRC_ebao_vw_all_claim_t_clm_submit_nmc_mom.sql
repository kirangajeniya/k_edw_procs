CREATE   VIEW ebao.vw_all_claim_t_clm_submit_nmc_mom
AS

SELECT 
     [submit_nmc_mom_id]
     ,[ins_id]
     ,[ins_claim_ref_no]
     ,[employer_uen]
     ,[employer_name]
     ,[acc_date]
     ,[victim_id_no]
     ,[victim_id_type]
     ,[victim_name1]
     ,[medical_expenses_payment]
     ,[total_outpatient_days]
     ,[total_hospitalisation_days]
     ,[total_light_duty_days]
     ,[total_mc_wages_paid]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[mom_update_status]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
FROM [AW_SRC].[ebao].[claim_t_clm_submit_nmc_mom]

