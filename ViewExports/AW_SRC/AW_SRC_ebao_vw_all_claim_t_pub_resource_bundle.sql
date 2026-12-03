--view
CREATE   VIEW ebao.vw_all_claim_t_pub_resource_bundle
AS

SELECT 
     [language_id]
     ,[message_code]
     ,[message_data]
     ,[insert_time]
     ,[update_time]
     ,[insert_by]
     ,[update_by]
     ,[resource_id]
     ,[record_usage]
     ,[namespace]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_pub_resource_bundle]
UNION ALL
SELECT 
     [language_id]
     ,[message_code]
     ,[message_data]
     ,[insert_time]
     ,[update_time]
     ,[insert_by]
     ,[update_by]
     ,[resource_id]
     ,[record_usage]
     ,[namespace]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_pub_resource_bundle]


