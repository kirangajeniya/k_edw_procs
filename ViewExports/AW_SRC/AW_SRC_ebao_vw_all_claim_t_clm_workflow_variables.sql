CREATE   VIEW ebao.vw_all_claim_t_clm_workflow_variables
AS

SELECT 
     [instance_id]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
FROM [AW_SRC].[ebao].[claim_t_clm_workflow_variables]

