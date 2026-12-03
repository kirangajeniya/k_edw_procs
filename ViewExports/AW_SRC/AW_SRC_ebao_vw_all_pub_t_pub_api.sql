--view
CREATE   VIEW ebao.vw_all_pub_t_pub_api
AS

SELECT 
     [id]
     ,[api]
     ,[key_api]
     ,[write_api]
     ,[api_type]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[description]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[pub_t_pub_api]
UNION ALL
SELECT 
     [id]
     ,[api]
     ,[key_api]
     ,[write_api]
     ,[api_type]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[description]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[pub_t_pub_api]


