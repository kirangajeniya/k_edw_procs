--view
CREATE   VIEW ebao.vw_all_claim_t_clm_appeal
AS

SELECT [appeal_id]
      ,[suit_id]
      ,[is_appeal]
      ,[date_appeal_filed]
      ,[appellate_state]
      ,[appellate_court]
      ,[appellate_judge_id]
      ,[appellate_judge_name]
      ,[appellate_bond]
      ,[appellate_bond_comp_id]
      ,[appellate_bond_comp_name]
      ,[bond_inception_date]
      ,[bond_expiry_date]
      ,[appeal_decision_date]
      ,[appeal_decision]
      ,[note]
      ,[amount]
      ,[insert_by]
      ,[insert_time]
      ,[update_by]
      ,[update_time]
	  ,[region_source]
      ,CONVERT(NVARCHAR(4000), LEFT(note, 4000)) AS [note_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_appeal]



