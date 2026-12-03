--view
CREATE   VIEW ebao.vw_all_claim_t_dd_busi_value_conflict_act
AS

SELECT 
     [value_conflict_action]
     ,[name]
     ,[description]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([description], 4000)) AS [description_trimmed]
from [AW_SRC].[ebao].[claim_t_dd_busi_value_conflict_act]
union all
SELECT 
     [value_conflict_action]
     ,[name]
     ,[description]
     ,[insert_by]
     ,[update_by]
     ,[insert_time]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([description], 4000)) AS [description_trimmed]
from [AW_SRC].[ebao_na].[claim_t_dd_busi_value_conflict_act]



