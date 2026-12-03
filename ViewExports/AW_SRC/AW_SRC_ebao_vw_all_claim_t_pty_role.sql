--view
CREATE   VIEW ebao.vw_all_claim_t_pty_role
AS

SELECT 
     [party_role_id]
     ,[party_id]
     ,[role_type]
     ,[ptyr_code]
     ,[create_date]
     ,[inactive_date]
     ,[status]
     ,[remark]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([remark], 4000)) AS [remark_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_pty_role]
UNION ALL
SELECT 
     [party_role_id]
     ,[party_id]
     ,[role_type]
     ,[ptyr_code]
     ,[create_date]
     ,[inactive_date]
     ,[status]
     ,[remark]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([remark], 4000)) AS [remark_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao_na].[claim_t_pty_role]



