--view
CREATE   VIEW ebao.vw_all_claim_t_clm_mediation_or_settle_conference
AS

SELECT [med_or_settle_conf_id]
      ,[suit_id]
      ,[is_mediation_engaged]
      ,[date_of_mediation]
      ,[mediation_results]
      ,[id_of_mediator]
      ,[name_of_mediator]
      ,[mediator_firm_id]
      ,[mediator_firm_name]
      ,[insert_by]
      ,[insert_time]
      ,[update_by]
      ,[update_time]
	  ,[region_source]
      ,CONVERT(NVARCHAR(4000), LEFT(name_of_mediator, 4000)) AS [name_of_mediator_trimmed]
      ,CONVERT(NVARCHAR(4000), LEFT(mediator_firm_name, 4000)) AS [mediator_firm_name_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_mediation_or_settle_conference]



