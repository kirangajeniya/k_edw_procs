--view
CREATE   VIEW ebao.vw_all_pub_t_pub_user_auz_role
AS

SELECT 
     [id]
     ,[user_id]
     ,[role_id]
     ,[status]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[pub_t_pub_user_auz_role]
UNION ALL
SELECT 
     [id]
     ,[user_id]
     ,[role_id]
     ,[status]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[pub_t_pub_user_auz_role]


