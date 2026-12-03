--view
CREATE   VIEW ebao.vw_all_claim_t_dd_busi_index
AS

SELECT 
     [index_id]
     ,[name]
     ,[description]
     ,[model_id]
     ,[schema_name]
     ,[data_provider_bean]
     ,[rebuild_data_provider_bean]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[rebuild_index_job_bean]
     ,[record_usage]
     ,[field_definition_provider_bean]
     ,[module_id]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([description], 4000)) AS [description_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([data_provider_bean], 4000)) AS [data_provider_bean_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([rebuild_data_provider_bean], 4000)) AS [rebuild_data_provider_bean_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([rebuild_index_job_bean], 4000)) AS [rebuild_index_job_bean_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([field_definition_provider_bean], 4000)) AS [field_definition_provider_bean_trimmed]
from [AW_SRC].[ebao].[claim_t_dd_busi_index]
union all
SELECT 
     [index_id]
     ,[name]
     ,[description]
     ,[model_id]
     ,[schema_name]
     ,[data_provider_bean]
     ,[rebuild_data_provider_bean]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[rebuild_index_job_bean]
     ,[record_usage]
     ,[field_definition_provider_bean]
     ,[module_id]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([description], 4000)) AS [description_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([data_provider_bean], 4000)) AS [data_provider_bean_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([rebuild_data_provider_bean], 4000)) AS [rebuild_data_provider_bean_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([rebuild_index_job_bean], 4000)) AS [rebuild_index_job_bean_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([field_definition_provider_bean], 4000)) AS [field_definition_provider_bean_trimmed]
from [AW_SRC].[ebao_na].[claim_t_dd_busi_index]



