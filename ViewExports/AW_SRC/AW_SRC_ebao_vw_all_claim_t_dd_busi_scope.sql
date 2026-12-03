--view
CREATE   VIEW ebao.vw_all_claim_t_dd_busi_scope
AS

SELECT 
     [scope_id]
     ,[name]
     ,[description]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([description], 4000)) AS [description_trimmed]
from [AW_SRC].[ebao].[claim_t_dd_busi_scope]
union all
SELECT 
     [scope_id]
     ,[name]
     ,[description]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([description], 4000)) AS [description_trimmed]
from [AW_SRC].[ebao_na].[claim_t_dd_busi_scope]



