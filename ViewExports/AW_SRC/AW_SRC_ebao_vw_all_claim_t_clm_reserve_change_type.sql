--view
CREATE   VIEW ebao.vw_all_claim_t_clm_reserve_change_type
AS

SELECT 
     [change_type]
     ,[change_type_name]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_reserve_change_type]
union all
SELECT 
     [change_type]
     ,[change_type_name]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_reserve_change_type]



