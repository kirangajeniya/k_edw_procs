--view
CREATE   VIEW ebao.vw_all_pub_t_pub_user_password
AS

SELECT 
     [user_id]
     ,[pass_word]
     ,[up_id]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[pub_t_pub_user_password]
UNION ALL
SELECT 
     [user_id]
     ,[pass_word]
     ,[up_id]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[pub_t_pub_user_password]


