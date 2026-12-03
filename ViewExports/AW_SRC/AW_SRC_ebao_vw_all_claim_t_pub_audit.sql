--view
CREATE   VIEW ebao.vw_all_claim_t_pub_audit
AS

SELECT 
     [audit_id]
     ,[audit_event_type]
     ,[object_id]
     ,[client_ip]
     ,[operator_id]
     ,[org_id]
     ,[insert_time]
     ,[audit_time]
     ,[insert_by]
     ,[update_by]
     ,[update_time]
     ,[transaction_id]
     ,[change_data]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([change_data], 4000)) AS [change_data_trimmed]
from [AW_SRC].[ebao].[claim_t_pub_audit]
UNION ALL
SELECT 
     [audit_id]
     ,[audit_event_type]
     ,[object_id]
     ,[client_ip]
     ,[operator_id]
     ,[org_id]
     ,[insert_time]
     ,[audit_time]
     ,[insert_by]
     ,[update_by]
     ,[update_time]
     ,[transaction_id]
     ,[change_data]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([change_data], 4000)) AS [change_data_trimmed]
from [AW_SRC].[ebao_na].[claim_t_pub_audit]



