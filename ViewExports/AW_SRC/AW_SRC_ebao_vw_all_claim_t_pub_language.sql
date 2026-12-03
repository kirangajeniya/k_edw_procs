--view
CREATE   VIEW ebao.vw_all_claim_t_pub_language
AS

SELECT 
     [language_id]
     ,[description]
     ,[is_active]
     ,[record_usage]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[used_in_i18n_translation]
     ,[used_in_user_preference]
     ,[used_in_busi_data]
     ,[sms_type]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([description], 4000)) AS [description_trimmed]
from [AW_SRC].[ebao].[claim_t_pub_language]
UNION ALL
SELECT 
     [language_id]
     ,[description]
     ,[is_active]
     ,[record_usage]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[used_in_i18n_translation]
     ,[used_in_user_preference]
     ,[used_in_busi_data]
     ,[sms_type]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([description], 4000)) AS [description_trimmed]
from [AW_SRC].[ebao_na].[claim_t_pub_language]



