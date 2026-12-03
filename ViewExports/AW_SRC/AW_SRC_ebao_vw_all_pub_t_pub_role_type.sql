--view
CREATE   VIEW ebao.vw_all_pub_t_pub_role_type
AS

SELECT 
     [id]
     ,[name]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[pub_t_pub_role_type]
UNION ALL
SELECT 
     [id]
     ,[name]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[pub_t_pub_role_type]


