--view
CREATE   VIEW ebao.vw_all_pub_t_pub_permission_api
AS

SELECT 
     [id]
     ,[api_id]
     ,[permission_code]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[pub_t_pub_permission_api]
UNION ALL
SELECT 
     [id]
     ,[api_id]
     ,[permission_code]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[pub_t_pub_permission_api]


