--view
CREATE   VIEW ebao.vw_all_pub_t_pub_user_auz_org
AS

SELECT 
     [auz_org_id]
     ,[user_id]
     ,[org_id]
     ,[org_type]
     ,[status]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[pub_t_pub_user_auz_org]
UNION ALL
SELECT 
     [auz_org_id]
     ,[user_id]
     ,[org_id]
     ,[org_type]
     ,[status]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[pub_t_pub_user_auz_org]


