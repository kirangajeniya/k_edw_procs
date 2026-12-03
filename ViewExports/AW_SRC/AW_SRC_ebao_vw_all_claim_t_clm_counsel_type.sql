--view
CREATE   VIEW ebao.vw_all_claim_t_clm_counsel_type
AS

SELECT [counsel_type_id]
      ,[suit_id]
      ,[counsel_type]
      ,[insert_by]
      ,[insert_time]
      ,[update_by]
      ,[update_time]
	  ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_counsel_type]



