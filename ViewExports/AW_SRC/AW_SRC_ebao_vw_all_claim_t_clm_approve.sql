--view
CREATE   VIEW ebao.vw_all_claim_t_clm_approve
AS

SELECT 
     [approve_id]
     ,[seq_no]
     ,[action_name]
     ,[decision_code]
     ,[remark]
     ,[approve_reason]
     ,[process_object_id]
     ,[process_summary]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([remark], 4000)) AS [remark_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([process_summary], 4000)) AS [process_summary_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_approve]
union all
SELECT 
     [approve_id]
     ,[seq_no]
     ,[action_name]
     ,[decision_code]
     ,[remark]
     ,[approve_reason]
     ,[process_object_id]
     ,[process_summary]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([remark], 4000)) AS [remark_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([process_summary], 4000)) AS [process_summary_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_approve]



