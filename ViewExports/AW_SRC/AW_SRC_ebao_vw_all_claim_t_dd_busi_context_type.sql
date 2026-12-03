--view
CREATE   VIEW ebao.vw_all_claim_t_dd_busi_context_type
AS

SELECT 
     [context_type]
     ,[name]
     ,[description]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[context_fields]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([description], 4000)) AS [description_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([context_fields], 4000)) AS [context_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_dd_busi_context_type]
union all
SELECT 
     [context_type]
     ,[name]
     ,[description]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[context_fields]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([description], 4000)) AS [description_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([context_fields], 4000)) AS [context_fields_trimmed]
from [AW_SRC].[ebao_na].[claim_t_dd_busi_context_type]



