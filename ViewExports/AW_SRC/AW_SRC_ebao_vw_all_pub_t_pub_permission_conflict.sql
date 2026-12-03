--view
CREATE   VIEW ebao.vw_all_pub_t_pub_permission_conflict
AS

SELECT 
     [conflict_id]
     ,[conflict_code]
     ,[description]
     ,[status]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[pub_t_pub_permission_conflict]
UNION ALL
SELECT 
     [conflict_id]
     ,[conflict_code]
     ,[description]
     ,[status]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[pub_t_pub_permission_conflict]


