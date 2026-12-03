--view
CREATE   VIEW ebao.vw_all_diary_t_pub_diary
AS

SELECT 
     [diary_id]
     ,[diary_type]
     ,[refer_id]
     ,[refer_no]
     ,[attach_to]
     ,[assign_to]
     ,[due_date]
     ,[status]
     ,[priority]
     ,[send_message_to]
     ,[diary_content]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[diary_title]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([diary_content], 4000)) AS [diary_content_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([diary_title], 4000)) AS [diary_title_trimmed]
from [AW_SRC].[ebao].[diary_t_pub_diary]
UNION ALL
SELECT 
     [diary_id]
     ,[diary_type]
     ,[refer_id]
     ,[refer_no]
     ,[attach_to]
     ,[assign_to]
     ,[due_date]
     ,[status]
     ,[priority]
     ,[send_message_to]
     ,[diary_content]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[diary_title]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([diary_content], 4000)) AS [diary_content_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([diary_title], 4000)) AS [diary_title_trimmed]
from [AW_SRC].[ebao_na].[diary_t_pub_diary]


