--view
CREATE   VIEW ebao.vw_all_claim_t_clm_calculate
AS

SELECT 
     [calculate_id]
     ,[case_id]
     ,[object_id]
     ,[status]
     ,[remark]
     ,[times]
     ,[submitter]
     ,[submit_date]
     ,[approver]
     ,[approve_date]
     ,[business_object_id]
     ,[dynamic_fields]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([remark], 4000)) AS [remark_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_calculate]
union all
SELECT 
     [calculate_id]
     ,[case_id]
     ,[object_id]
     ,[status]
     ,[remark]
     ,[times]
     ,[submitter]
     ,[submit_date]
     ,[approver]
     ,[approve_date]
     ,[business_object_id]
     ,[dynamic_fields]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([remark], 4000)) AS [remark_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_calculate]


