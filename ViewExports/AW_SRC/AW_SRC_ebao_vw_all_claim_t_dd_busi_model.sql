--view
CREATE   VIEW ebao.vw_all_claim_t_dd_busi_model
AS

SELECT 
     [model_id]
     ,[name]
     ,[description]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[scope_ids]
     ,[module_id]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([scope_ids], 4000)) AS [scope_ids_trimmed]
from [AW_SRC].[ebao].[claim_t_dd_busi_model]
union all
SELECT 
     [model_id]
     ,[name]
     ,[description]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[scope_ids]
     ,[module_id]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([scope_ids], 4000)) AS [scope_ids_trimmed]
from [AW_SRC].[ebao_na].[claim_t_dd_busi_model]



