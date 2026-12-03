--view
CREATE   VIEW ebao.vw_all_claim_t_clm_case_status
AS

SELECT 
     [status_code]
     ,[status_name]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_case_status]
union all
SELECT 
     [status_code]
     ,[status_name]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_case_status]



