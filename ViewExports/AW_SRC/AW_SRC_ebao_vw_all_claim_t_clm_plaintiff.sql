--view
CREATE   VIEW ebao.vw_all_claim_t_clm_plaintiff
AS

SELECT 
		[plaintiff_id]
      ,[suit_id]
      ,[plaintiff_name]
      ,[pro_se]
      ,[plaintiff_law_firm]
      ,[plaintiff_attorney_name]
      ,[insert_by]
      ,[insert_time]
      ,[update_by]
      ,[update_time]
      ,[plaintiff_attorney_id]
      ,[plaintiff_party_id]
      ,[plaintiff_law_firm_id]
	  ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([pro_se], 4000)) AS [pro_se_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([plaintiff_law_firm], 4000)) AS [plaintiff_law_firm_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([plaintiff_attorney_name], 4000)) AS [plaintiff_attorney_name_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_plaintiff]



