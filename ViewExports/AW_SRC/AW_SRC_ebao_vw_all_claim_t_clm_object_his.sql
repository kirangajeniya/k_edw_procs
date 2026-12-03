--view
CREATE   VIEW ebao.vw_all_claim_t_clm_object_his
AS

SELECT 
     [his_id]
     ,[object_id]
     ,[old_status]
     ,[new_status]
     ,[claim_type]
     ,[close_type]
     ,[reject_reason]
     ,[reopen_cause]
     ,[remark]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([remark], 4000)) AS [remark_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_object_his]
union all
SELECT 
     [his_id]
     ,[object_id]
     ,[old_status]
     ,[new_status]
     ,[claim_type]
     ,[close_type]
     ,[reject_reason]
     ,[reopen_cause]
     ,[remark]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([remark], 4000)) AS [remark_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_object_his]



