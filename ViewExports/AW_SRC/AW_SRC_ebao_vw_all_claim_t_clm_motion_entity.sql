--view
CREATE   VIEW ebao.vw_all_claim_t_clm_motion_entity
AS

SELECT [motion_id]
      ,[defense_counsel_motion_id]
      ,[filled_date]
      ,[hearing_date]
      ,[decision]
      ,[decision_date]
      ,[insert_by]
      ,[insert_time]
      ,[update_by]
      ,[update_time]
	  ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_motion_entity]



