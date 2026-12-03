--view
CREATE   VIEW ebao.vw_all_claim_t_clm_subclmtype_dmgtype
AS

SELECT 
     [subclaim_type_code]
     ,[damage_type_code]
     ,[product_line_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[subclmtype_dmgtype_id]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_subclmtype_dmgtype]
union all
SELECT 
     [subclaim_type_code]
     ,[damage_type_code]
     ,[product_line_code]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[subclmtype_dmgtype_id]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_subclmtype_dmgtype]



