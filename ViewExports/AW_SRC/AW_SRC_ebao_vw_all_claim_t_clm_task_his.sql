--view
CREATE   VIEW ebao.vw_all_claim_t_clm_task_his
AS

SELECT 
     [intance_id]
     ,[task_code]
     ,[attach_to]
     ,[assigned_by]
     ,[assigned_date]
     ,[status]
     ,[prority]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[case_id]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([case_id], 4000)) AS [case_id_trimmed]
FROM [AW_SRC].[ebao].[claim_t_clm_task_his]
union all
SELECT 
     [intance_id]
     ,[task_code]
     ,[attach_to]
     ,[assigned_by]
     ,[assigned_date]
     ,[status]
     ,[prority]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[case_id]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([case_id], 4000)) AS [case_id_trimmed]
FROM [AW_SRC].[ebao_na].[claim_t_clm_task_his]



