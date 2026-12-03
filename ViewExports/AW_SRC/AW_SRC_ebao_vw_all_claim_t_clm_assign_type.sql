--view
CREATE   VIEW ebao.vw_all_claim_t_clm_assign_type
AS

SELECT 
     [assign_type_code]
     ,[assign_type_name]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_assign_type]
union all
SELECT 
     [assign_type_code]
     ,[assign_type_name]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_assign_type]



