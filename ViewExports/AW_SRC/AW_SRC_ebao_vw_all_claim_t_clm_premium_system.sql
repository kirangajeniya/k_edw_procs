--view
CREATE   VIEW ebao.vw_all_claim_t_clm_premium_system
AS

SELECT 
     [id]
     ,[case_id]
     ,[content]
     ,[submitter]
     ,[submit_date]
     ,[approver]
     ,[approve_date]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[task_code]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_premium_system]
union all
SELECT 
     [id]
     ,[case_id]
     ,[content]
     ,[submitter]
     ,[submit_date]
     ,[approver]
     ,[approve_date]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[task_code]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_premium_system]



