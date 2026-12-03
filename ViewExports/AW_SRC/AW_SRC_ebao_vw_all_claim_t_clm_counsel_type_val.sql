--view
CREATE   VIEW ebao.vw_all_claim_t_clm_counsel_type_val
AS

SELECT [counsel_type_val_id]
      ,[counsel_type_id]
      ,[date_counsel_appointed]
      ,[law_firm_id]
      ,[law_firm_name]
      ,[attorney_id]
      ,[attorney_name]
      ,[insert_by]
      ,[insert_time]
      ,[update_by]
      ,[update_time]
	  ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_counsel_type_val]



