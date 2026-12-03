--view
CREATE   VIEW ebao.vw_all_claim_t_clm_duplicate_suspicious_payments_his
AS

SELECT 
     [id]
     ,[case_id]
     ,[task_instance_id]
     ,[date_time_of_alert]
     ,[duplicate_payment_reason]
     ,[alert_type]
     ,[action_taken]
     ,[submitted_by]
     ,[date_time_of_action]
     ,[claim_no]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([duplicate_payment_reason], 4000)) AS [duplicate_payment_reason_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_duplicate_suspicious_payments_his]
union all
SELECT 
     [id]
     ,[case_id]
     ,[task_instance_id]
     ,[date_time_of_alert]
     ,[duplicate_payment_reason]
     ,[alert_type]
     ,[action_taken]
     ,[submitted_by]
     ,[date_time_of_action]
     ,[claim_no]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([duplicate_payment_reason], 4000)) AS [duplicate_payment_reason_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_duplicate_suspicious_payments_his]



