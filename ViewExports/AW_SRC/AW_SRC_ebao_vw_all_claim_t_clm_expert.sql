--view
CREATE   VIEW ebao.vw_all_claim_t_clm_expert
AS

SELECT [id]
      ,[suit_id]
      ,[expert_id]
      ,[expert_name]
      ,[expert_type]
      ,[insert_by]
      ,[insert_time]
      ,[update_by]
      ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([expert_name], 4000)) AS [expert_name_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([expert_type], 4000)) AS [expert_type_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_expert]



