--view
CREATE   VIEW ebao.vw_all_claim_t_clm_case_related
AS

SELECT 
     [case_id]
     ,[related_case_id]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_case_related]
union all
SELECT 
     [case_id]
     ,[related_case_id]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_case_related]



