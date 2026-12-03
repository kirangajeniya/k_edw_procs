--view
CREATE   VIEW ebao.vw_all_claim_t_clm_duplicate_suspicious_claims_his
AS

SELECT 
     [id]
     ,[policy_no]
     ,[case_id]
     ,[task_code]
     ,[date_time_of_alert]
     ,[duplicate_claim_reason]
     ,[alert_type]
     ,[submitted_by]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([duplicate_claim_reason], 4000)) AS [duplicate_claim_reason_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_duplicate_suspicious_claims_his]
union all
SELECT 
     [id]
     ,[policy_no]
     ,[case_id]
     ,[task_code]
     ,[date_time_of_alert]
     ,[duplicate_claim_reason]
     ,[alert_type]
     ,[submitted_by]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([duplicate_claim_reason], 4000)) AS [duplicate_claim_reason_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_duplicate_suspicious_claims_his]



