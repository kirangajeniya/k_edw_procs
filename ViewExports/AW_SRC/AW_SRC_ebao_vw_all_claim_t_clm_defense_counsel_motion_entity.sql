--view
CREATE   VIEW ebao.vw_all_claim_t_clm_defense_counsel_motion_entity
AS

SELECT [defense_counsel_motion_id]
      ,[suit_id]
      ,[motion_filed_by_defense_counsel]
      ,[insert_by]
      ,[insert_time]
      ,[update_by]
      ,[update_time]
      ,[motion_to_dismiss]
      ,[motion_for_summary_judgment]
      ,[demurrer]
      ,[motion_to_strike]
      ,[jnov]
      ,[directed_verdict]
	  ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_defense_counsel_motion_entity]



