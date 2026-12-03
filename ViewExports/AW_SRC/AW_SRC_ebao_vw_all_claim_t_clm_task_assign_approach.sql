--view
CREATE   VIEW ebao.vw_all_claim_t_clm_task_assign_approach
AS

SELECT 
     [task_code]
     ,[assign_type_code]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_task_assign_approach]
union all
SELECT 
     [task_code]
     ,[assign_type_code]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_task_assign_approach]



