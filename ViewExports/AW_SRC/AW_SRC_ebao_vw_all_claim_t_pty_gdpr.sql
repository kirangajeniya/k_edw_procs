--view
CREATE   VIEW ebao.vw_all_claim_t_pty_gdpr
AS

SELECT 
     [party_id]
     ,[add_notes]
     ,[declaration]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[consent]
     ,[send_email]
     ,[send_sms]
     ,[contact_marketing]
     ,[is_minor]
     ,[privacy_notice_send]
     ,[privacy_notice_received]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[privacy_notice]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([add_notes], 4000)) AS [add_notes_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([declaration], 4000)) AS [declaration_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_pty_gdpr]
union all
SELECT 
     [party_id]
     ,[add_notes]
     ,[declaration]
     ,[dynamic_fields]
     ,[business_object_id]
     ,[consent]
     ,[send_email]
     ,[send_sms]
     ,[contact_marketing]
     ,[is_minor]
     ,[privacy_notice_send]
     ,[privacy_notice_received]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[privacy_notice]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([add_notes], 4000)) AS [add_notes_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([declaration], 4000)) AS [declaration_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao_na].[claim_t_pty_gdpr]



