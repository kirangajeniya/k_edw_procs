--view
CREATE   VIEW ebao.vw_all_claim_t_clm_approve_decision
AS

SELECT 
     [decision_code]
     ,[decision_name]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_clm_approve_decision]
union all
SELECT 
     [decision_code]
     ,[decision_name]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_clm_approve_decision]



