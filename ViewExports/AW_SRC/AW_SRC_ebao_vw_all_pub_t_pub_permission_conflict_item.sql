--view
CREATE   VIEW ebao.vw_all_pub_t_pub_permission_conflict_item
AS

SELECT 
     [conflict_id]
     ,[conflict_code]
     ,[permission_code]
     ,[status]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[conflict_item_id]
     ,[permission_desc]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao].[pub_t_pub_permission_conflict_item]
UNION ALL
SELECT 
     [conflict_id]
     ,[conflict_code]
     ,[permission_code]
     ,[status]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[conflict_item_id]
     ,[permission_desc]
     ,[record_usage]
     ,[region_source]
from [AW_SRC].[ebao_na].[pub_t_pub_permission_conflict_item]


