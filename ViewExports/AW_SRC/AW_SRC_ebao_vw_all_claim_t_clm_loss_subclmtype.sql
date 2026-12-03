--view
CREATE   VIEW ebao.vw_all_claim_t_clm_loss_subclmtype
AS

SELECT 
     [loss_cause_code]
     ,[subclaim_type_code]
     ,[product_line_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[loss_subclmtype_id]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_loss_subclmtype]
union all
SELECT 
     [loss_cause_code]
     ,[subclaim_type_code]
     ,[product_line_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[loss_subclmtype_id]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_loss_subclmtype]



