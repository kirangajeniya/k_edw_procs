--view
CREATE   VIEW ebao.vw_all_claim_t_pty_history
AS

SELECT 
     [history_id]
     ,[party_id]
     ,[history_info]
     ,[history_type]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([history_info], 4000)) AS [history_info_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_pty_history]
union all
SELECT 
     [history_id]
     ,[party_id]
     ,[history_info]
     ,[history_type]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([history_info], 4000)) AS [history_info_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao_na].[claim_t_pty_history]



