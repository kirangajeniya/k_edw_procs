--view
CREATE   VIEW ebao.vw_all_claim_t_clm_damage_type
AS

SELECT 
     [damage_type_code]
     ,[damage_type_desc]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_damage_type]
union all
SELECT 
     [damage_type_code]
     ,[damage_type_desc]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_damage_type]


